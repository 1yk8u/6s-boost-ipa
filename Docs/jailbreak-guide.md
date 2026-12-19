# iPhone 6S / iOS 15.x 越狱指南（palera1n · rootless）

> 越狱会使设备失去保修、降低安全性。操作前请**完整备份**（iCloud 或 iTunes/Finder）。

## 一、确认前提

1. **机型**：iPhone 6S（A9 芯片，型号 iPhone8,1 / iPhone8,2）。✅ 本方案适用。
2. **系统**：设置 → 通用 → 关于本机 → iOS 版本。需在 **iOS 15.0 – 15.7.x**。
   - A9 芯片用 **checkra1n / palera1n**（基于 checkm8 硬件漏洞），不受 SEP 限制。
   - 若是 iOS 16 及以上，palera1n 仍支持 A11 及以下，但需确认具体版本兼容性。
3. **关闭**：设置 → 面容 ID 与密码 → 关闭「锁屏后需要密码」（越狱引导期间需要）。
4. **电脑**：一台 Mac 或 Linux（palera1n 官方支持 macOS / Linux；Windows 需用 WSL 或虚拟机）。

## 二、palera1n 越狱步骤（rootless）

1. 下载 palera1n：
   - 官网 `palera1n.github.io` 或 GitHub `palera1n/palera1n` 的 Release。
2. 给予执行权限：`chmod +x palera1n`
3. 手机进入 **DFU 模式**（palera1n 会引导，或手动：关机 → 按音量下+电源 → 松开电源继续按住音量下 5 秒）。
4. 连接电脑，运行：
   ```bash
   sudo ./palera1n -c -f   # -c 检查设备, -f 进入恢复模式引导
   ```
   后续按提示执行 `sudo ./palera1n -f`（首次）与 `sudo ./palera1n`（引导越狱环境）。
5. 出现 palera1n Loader 后，选择 **Install Sileo**（rootless 下装到 `/var/jb`）。
6. 完成后桌面出现 Sileo，越狱成功。

## 三、验证越狱

- 桌面出现 Sileo / palera1n Loader。
- 用 Filza（rootless 版）能看到 `/var/jb`。
- 打开 6S Boost App，顶部状态卡显示「已越狱 · rootless」。

## 四、安装本项目

两种方式任选其一：

- **方式 A（推荐，常驻）**：在 Sileo 添加本地源，安装 `6SBoostTweak.deb`。开机常驻，效果最彻底。
- **方式 B（随 App）**：安装注入版 `6SBoost-jailbroken.ipa`，用 TrollStore 或 Sileo 安装。

## 五、常见问题

- **卡在恢复模式**：重新进 DFU，重跑 `sudo ./palera1n -f`。
- **Sileo 打不开**：检查是否为 rootless 版本，rootful 包不能混装。
- **tweak 不生效**：确认已安装 MobileSubstrate（Sileo 里搜 `PreferenceLoader` / `CydiaSubstrate`），并在 Sileo 里启用 6S Boost Tweak。
- **动画加速过度**：在 App 里把速度倍率调低（如 1.2x），或关闭动画加速开关。
