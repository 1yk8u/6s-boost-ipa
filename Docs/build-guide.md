# 编译 · 签名 · 打包完整指南（macOS）

> ⚠️ 你是 Windows 环境，本章所有步骤**必须在 macOS 上完成**（iOS 编译与代码签名依赖 Xcode）。
> 没有 Mac 的话：MacinCloud / 腾讯云 Mac 云主机 / GitHub Actions 的 `macos-latest` runner 都可以。

## 零、环境准备

```bash
# 1. Xcode（App Store 或 developer.apple.com）+ 命令行工具
xcode-select -p   # 确认已装

# 2. Theos（编译 tweak）
git clone --recurse-submodules https://github.com/theos/theos.git ~/theos
export THEOS=~/theos

# 3. 注入与签名工具
brew install ldid                       # ad-hoc 假签名
# insert_dylib: 从 github.com/tyilo/insert_dylib 编译，或 brew install
```

## 一、编译 IPA 主体 App

SwiftUI 源码在 `App/Sources/`。用 Xcode 新建 iOS App 工程，把源码拖进去：

1. 新建 **iOS App** 项目，Bundle ID 填 `com.6sboost.app`，语言 Swift，界面 SwiftUI。
2. 把 `App/Sources/*.swift` 全部加入工程 Target。
3. 在 `Info.plist` 加 URL Scheme 白名单（越狱检测用）：
   ```xml
   <key>LSApplicationQueriesSchemes</key>
   <array>
     <string>cydia</string><string>sileo</string><string>zbra</string><string>filza</string>
   </array>
   ```
4. Deployment Target 设为 **iOS 15.0**。
5. 选 **Any iOS Device** → Product → Archive → Distribute → Save as IPA，导出到 `App/BoostApp.ipa`。

## 二、编译越狱 tweak

```bash
cd Tweaks/6SBoostTweak
make package
# 产物：
#   .theos/obj/6SBoostTweak.dylib       ← 注入用
#   packages/com.6sboost.tweak_1.0.0*.deb ← Sileo 安装用
```

若报 `SpringBoard.h not found`：Theos 需要 iOS SDK 私有头文件。
```bash
# 用 theos 的 headers（若已带则跳过）
git clone https://github.com/nicolaswigley/iOS-SDK.git $THEOS/sdks  # 或相应 SDK
```

## 三、注入 + 签名

### 方案 A：越狱设备（推荐，用 ldid 假签名）
```bash
cd iPhone6S-Optimizer
bash Scripts/inject_and_sign.sh
# 输出: 6SBoost-jailbroken.ipa
```

### 方案 B：正式开发者签名
```bash
bash Scripts/inject_and_sign.sh \
  App/BoostApp.ipa \
  Tweaks/6SBoostTweak/.theos/obj/6SBoostTweak.dylib \
  6SBoost-jailbroken.ipa \
  "Apple Development: 你的名字 (TEAMID)"
# 记得把 Scripts/entitlements.plist 里的 TEAMID 换成自己的
```
正式签名后可用 AltStore / Sideloadly 侧载，7 天重签一次（免费证书）。

## 四、安装到设备

| 安装包 | 安装方式 | 特点 |
|--------|---------|------|
| `com.6sboost.tweak_*.deb` | Sileo 添加本地源 | 开机常驻，效果彻底 |
| `6SBoost-jailbroken.ipa` | TrollStore / AltStore / Sileo | 免越狱重启，随 App 生效 |

## 五、验证优化生效

1. 打开 App，顶部应显示「已越狱」。
2. 进「流畅度」页，把动画速度调到 2.0x，返回桌面观察转场动画是否明显变快。
3. 若无效：Sileo 中确认 tweak 启用，重启 SpringBoard（`killall SpringBoard`）或重启设备。

## 六、常见编译错误

- `ld: symbol(s) not found`：检查 `6SBoostTweak_FRAMEWORKS` 是否包含所需框架。
- `insert_dylib: command not found`：先安装 insert_dylib。
- `codesign: CSSMERR_TP_NOT_TRUSTED`：证书链问题，钥匙串里信任开发者证书。
- rootless 路径错误：Makefile 里 `THEOS_PACKAGE_SCHEME = rootless` 保持正确。
