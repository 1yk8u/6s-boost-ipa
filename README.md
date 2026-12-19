# 6S Boost — iPhone 6S 越狱优化工具

针对 **iPhone 6S（A9 芯片）/ iOS 15.x** 的深度优化工具。以「独立 IPA + 注入越狱 tweak」的方式打包，装上去是一个普通 App，但内置系统级优化能力。

---

## 一、先读懂架构（很重要）

iOS 的应用沙盒决定了 **普通 IPA 改不了系统行为**。所以本项目分三层：

```
┌─────────────────────────────────────────────┐
│  ① IPA 主体 App（SwiftUI）                    │
│     - 四大优化模块界面 + 诊断 + 一键操作        │
│     - 检测越狱状态，未越狱时给出引导            │
├─────────────────────────────────────────────┤
│  ② 越狱 tweak（Theos / Logos → .dylib）        │
│     - 动画加速、后台抑制、缓存清理等系统级优化   │
│     - 由 App 内的开关通过 shared plist 控制     │
├─────────────────────────────────────────────┤
│  ③ 注入 + 重签名（Scripts/）                   │
│     - 把 ② 的 dylib 注入 ① 的 IPA              │
│     - 用你的证书重签名 → 得到最终安装包          │
└─────────────────────────────────────────────┘
```

- **①② 的通信**：App 把开关写进 `~/Library/Preferences/com.6sboost.prefs.plist`，tweak 读同一个文件实时生效。这是沙盒 App 越权控制 tweak 的标准做法。
- **为什么不全塞进 tweak**：注入的 dylib 会随 App 进程加载，只能在 App 生命周期内 hook；要让优化「开机常驻」，tweak 需要单独装成 `.deb`（本项目两种交付都给了，见 `Tweaks/` 的 Makefile）。

---

## 二、目录结构

```
iPhone6S-Optimizer/
├── README.md                     本文件
├── App/Sources/                  IPA 主体 SwiftUI 源码
│   ├── ContentView.swift         主界面 + 四大模块路由
│   ├── SystemInfo.swift          设备信息 / 电池 / 存储读取
│   ├── JailbreakDetect.swift     越狱环境检测
│   ├── Prefs.swift               与 tweak 共享的偏好开关
│   ├── OptimizationViews.swift   四大优化模块界面
│   └── AppDelegate.swift         入口
├── Tweaks/6SBoostTweak/          越狱 tweak（Theos/Logos）
│   ├── Tweak.xm                  hook 实现
│   ├── Makefile                  Theos 编译配置（ARCHS=arm64）
│   ├── control                   deb 包元信息
│   └── 6SBoostTweak.plist        MobileLoader 注入过滤器（deb 打包必需）
├── App/Info.plist                显式 Info.plist（越狱检测 URL Scheme 白名单）
├── project.yml                   xcodegen 工程描述
├── Scripts/                      打包脚本
│   ├── ci_build.sh               CI 一键构建（App→tweak→注入→IPA + deb）
│   ├── inject_and_sign.sh        dylib 注入 IPA + 重签名（手动路径）
│   └── build_all.sh              一键串联编译+注入+签名（手动路径）
├── .github/workflows/build-ipa.yml   GitHub Actions 自动打包
└── Docs/
    ├── jailbreak-guide.md        palera1n 越狱步骤（iOS 15.x / A9）
    └── build-guide.md            Mac 上编译、签名、安装完整步骤
```

---

## 三、两种产物，都要装

GitHub Actions 每次构建产出两个 artifact，二者作用不同、互补：

| 产物 | 装到哪 | 作用 |
|------|--------|------|
| **6SBoost-jailbroken.ipa** | 越狱设备（Sileo / Filza） | App 界面、四大优化开关、诊断；内含注入的 dylib，但只在 **App 自身进程**生效 |
| **6SBoostTweak.deb** | Sileo 添加本地源 | tweak 常驻 **SpringBoard 与所有 UIKit 应用**，桌面动画加速、后台抑制、状态栏增强等系统级优化靠它 |

> 💡 **只装 IPA 不够**：注入的 dylib 随 App 进程加载，改不了桌面和系统。想让"很多优化"真正全系统生效，务必把 deb 也装上。两者通过共享 plist（`com.6sboost.prefs.plist`）+ Darwin 通知联动，App 里拨开关，系统层实时响应。

### 自动打包（推荐）

仓库已配好 `.github/workflows/build-ipa.yml`，push 到 main 或在 Actions 页点 **Run workflow** 即自动构建，产物在 run 页面的 Artifacts 区下载。

- runner 必须是 `macos-15`（`macos-14` 在该账号下报 `not supported`）
- 自动安装 xcodegen / ldid / Theos / insert_dylib，无需任何证书
- tweak 编译失败会自动降级，不阻断 IPA 产出

### 手动构建（本地 Mac）

1. **越狱**：iPhone 6S 停在 iOS 15.x，用 **palera1n**（rootless）越狱。详见 [`Docs/jailbreak-guide.md`](Docs/jailbreak-guide.md)。
2. 在 Mac 上装 xcodegen、Theos、ldid，执行 `bash Scripts/ci_build.sh`。
3. 产物在 `output/`。详见 [`Docs/build-guide.md`](Docs/build-guide.md)。

> ⚠️ 你是 Windows 环境，本地编译**必须在 macOS 上完成**（依赖 Xcode）；不想折腾就用上面的 GitHub Actions 自动打包。

---

## 四、能优化什么（四大模块）

| 模块 | 沙盒 App 能做 | 越狱 tweak 解锁后 |
|------|--------------|------------------|
| 流畅度/抗卡顿 | 实时 FPS 监测、内存占用、卡顿诊断报告 | SpringBoard 动画加速、禁用无用动效、后台进程抑制 |
| 省电续航 | 电池健康/温度读取、耗电行为分析 | 限制后台定位/刷新、冻结非必要后台任务 |
| 存储清理 | App 自身缓存清理、存储分析、垃圾文件定位 | 系统级缓存清理辅助、日志清理 |
| UI美化/功能增强 | 主题色、图标布局、小组件 | 状态栏增强、控制中心快捷开关、系统 UI 微调 |

---

## 五、免责声明

- 本项目仅供**个人学习与技术研究**，用于你**自己拥有**的设备。
- 越狱会使设备失去保修、降低安全性，并可能违反 Apple 服务条款。操作前请自行评估风险、备份数据。
- 请遵守所在地区的法律法规。作者不对使用本工具造成的任何损失负责。
