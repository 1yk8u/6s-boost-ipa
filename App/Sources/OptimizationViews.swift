import SwiftUI

// MARK: - 通用小组件

struct StatusPill: View {
    let title: String
    let value: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 20, weight: .semibold, design: .rounded))
            Text(title).font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
    }
}

struct ToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    var requiresJailbreak: Bool = false
    var isJailbroken: Bool = true

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title).font(.body)
                    if requiresJailbreak {
                        Text(isJailbroken ? "已解锁" : "需越狱")
                            .font(.caption2).fontWeight(.semibold)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Capsule().fill(isJailbroken ? Color.green.opacity(0.18) : Color.orange.opacity(0.18)))
                            .foregroundColor(isJailbroken ? .green : .orange)
                    }
                }
                Text(subtitle).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden()
        }
        .padding(.vertical, 6)
    }
}

// MARK: - ① 流畅度 / 抗卡顿

struct PerformanceView: View {
    @EnvironmentObject var prefs: Preferences
    @ObservedObject var info = SystemInfo.shared

    var body: some View {
        List {
            Section("实时状态") {
                HStack(spacing: 12) {
                    StatusPill(title: "帧率 FPS", value: "\(info.fps)")
                    StatusPill(title: "内存占用", value: String(format: "%.0f MB", info.usedMemoryMB))
                }
                HStack(spacing: 12) {
                    StatusPill(title: "温度状态", value: info.thermalDescription)
                    StatusPill(title: "剩余存储", value: String(format: "%.1f GB", info.freeGB))
                }
            }
            Section("系统级优化（tweak 生效）") {
                ToggleRow(title: "动画加速", subtitle: "缩短 SpringBoard 转场与窗口动画时长",
                          isOn: $prefs.animationBoost, requiresJailbreak: true, isJailbroken: JailbreakDetect.isJailbroken)
                VStack(alignment: .leading) {
                    Text("动画速度倍率：\(String(format: "%.1f", prefs.animationSpeed))x")
                        .font(.caption)
                    Slider(value: $prefs.animationSpeed, in: 0.5...3.0, step: 0.1)
                }
                ToggleRow(title: "后台进程抑制", subtitle: "冻结非必要后台 App，减少 CPU 抢占",
                          isOn: $prefs.backgroundFreeze, requiresJailbreak: true, isJailbroken: JailbreakDetect.isJailbroken)
            }
            Section("诊断") {
                Button("生成流畅度诊断报告") {
                    // 诊断逻辑：综合 FPS / 内存 / 温度给出建议
                    info.refreshAll()
                }
                Text(diagnosisText)
                    .font(.caption).foregroundColor(.secondary)
            }
        }
        .navigationTitle("流畅度 / 抗卡顿")
        .onAppear { info.startFPSMonitoring() }
        .onDisappear { info.stopFPSMonitoring() }
    }

    private var diagnosisText: String {
        if info.fps < 45 { return "建议：开启动画加速与后台抑制，可明显改善掉帧。" }
        if info.thermalState == .serious || info.thermalState == .critical { return "建议：设备发热降频中，暂停重度任务并开启省电。" }
        if info.usedMemoryMB > 200 { return "建议：内存占用偏高，清理后台可回收部分资源。" }
        return "当前状态良好，无需额外优化。"
    }
}

// MARK: - ② 省电续航

struct BatteryView: View {
    @EnvironmentObject var prefs: Preferences
    @ObservedObject var info = SystemInfo.shared

    var body: some View {
        List {
            Section("电池状态") {
                HStack(spacing: 12) {
                    StatusPill(title: "电量", value: String(format: "%.0f%%", info.batteryLevel * 100))
                    StatusPill(title: "低电量模式", value: info.isLowPowerMode ? "开" : "关")
                }
                Button("刷新") { info.refreshBattery() }
            }
            Section("省电优化（tweak 生效）") {
                ToggleRow(title: "电池守护", subtitle: "限制后台定位与后台刷新，降低待机耗电",
                          isOn: $prefs.batterySaver, requiresJailbreak: true, isJailbroken: JailbreakDetect.isJailbroken)
            }
            Section("建议") {
                Text("""
                · 关闭「后台 App 刷新」可显著延长续航
                · 将定位权限改为「使用期间」
                · 降低屏幕自动锁定时间
                · 开启电池守护后 tweak 会自动冻结非必要后台任务
                """)
                .font(.caption).foregroundColor(.secondary)
            }
        }
        .navigationTitle("省电续航")
        .onAppear { info.refreshBattery() }
    }
}

// MARK: - ③ 存储清理

struct StorageView: View {
    @EnvironmentObject var prefs: Preferences
    @ObservedObject var info = SystemInfo.shared
    @State private var junkMB: Double = 0

    var body: some View {
        List {
            Section("存储概览") {
                HStack(spacing: 12) {
                    StatusPill(title: "已用", value: String(format: "%.1f GB", info.usedGB))
                    StatusPill(title: "可用", value: String(format: "%.1f GB", info.freeGB))
                }
                ProgressView(value: info.totalGB > 0 ? info.usedGB / info.totalGB : 0)
            }
            Section("清理") {
                Button("扫描缓存与临时文件") {
                    junkMB = scanJunk()
                    info.refreshStorage()
                }
                if junkMB > 0 {
                    Text("发现约 \(String(format: "%.1f", junkMB)) MB 可清理内容")
                        .font(.caption).foregroundColor(.orange)
                    Button("一键清理（App 自身缓存）") {
                        clearOwnCaches()
                        junkMB = 0
                        info.refreshStorage()
                    }
                }
                ToggleRow(title: "自动清理系统缓存", subtitle: "由 tweak 定期清理日志与临时文件",
                          isOn: $prefs.cacheAutoClean, requiresJailbreak: true, isJailbroken: JailbreakDetect.isJailbroken)
            }
        }
        .navigationTitle("存储清理")
        .onAppear { info.refreshStorage() }
    }

    /// 仅统计 App 自身容器的缓存目录，沙盒内安全
    private func scanJunk() -> Double {
        let fm = FileManager.default
        let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask).first
        let tmp = fm.temporaryDirectory
        var total: Int64 = 0
        for dir in [caches, tmp].compactMap({ $0 }) {
            total += directorySize(dir)
        }
        return Double(total) / 1_048_576
    }

    private func clearOwnCaches() {
        let fm = FileManager.default
        let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask).first
        if let dir = caches { try? fm.removeItem(at: dir); try? fm.createDirectory(at: dir, withIntermediateDirectories: true) }
    }

    private func directorySize(_ url: URL) -> Int64 {
        let fm = FileManager.default
        var size: Int64 = 0
        if let enumerator = fm.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) {
            for case let file as URL in enumerator {
                let v = try? file.resourceValues(forKeys: [.fileSizeKey])
                size += Int64(v?.fileSize ?? 0)
            }
        }
        return size
    }
}

// MARK: - ④ UI美化 / 功能增强

struct AppearanceView: View {
    @EnvironmentObject var prefs: Preferences

    var body: some View {
        List {
            Section("系统 UI 增强（tweak 生效）") {
                ToggleRow(title: "状态栏增强", subtitle: "显示精确电量百分比与网速",
                          isOn: $prefs.statusBarEnhance, requiresJailbreak: true, isJailbroken: JailbreakDetect.isJailbroken)
            }
            Section("说明") {
                Text("""
                UI 美化类改动大多需要注入的 tweak 在 SpringBoard 进程内生效。
                App 内提供开关，实际渲染由 tweak hook 系统组件完成。
                """)
                .font(.caption).foregroundColor(.secondary)
            }
        }
        .navigationTitle("UI美化 / 功能增强")
    }
}
