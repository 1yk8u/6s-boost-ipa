import SwiftUI

struct ContentView: View {
    @EnvironmentObject var prefs: Preferences
    @ObservedObject var info = SystemInfo.shared
    @State private var showJailbreakGuide = false

    var body: some View {
        NavigationView {
            List {
                // 顶部状态卡
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "bolt.fill").foregroundColor(.yellow)
                            Text("6S Boost").font(.title2).fontWeight(.bold)
                            Spacer()
                            Text(info.deviceModel).font(.caption).foregroundColor(.secondary)
                        }
                        HStack(spacing: 6) {
                            Image(systemName: JailbreakDetect.isJailbroken ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundColor(JailbreakDetect.isJailbroken ? .green : .orange)
                            Text(JailbreakDetect.isJailbroken
                                 ? (JailbreakDetect.isRootless ? "已越狱 · rootless (palera1n)" : "已越狱")
                                 : "未检测到越狱 · 系统级优化不可用")
                            .font(.caption)
                        }
                        if !JailbreakDetect.isJailbroken {
                            Button("查看越狱引导") { showJailbreakGuide = true }
                                .font(.caption)
                        }
                    }
                    .padding(.vertical, 4)
                }

                // 四大模块
                Section("优化模块") {
                    NavigationLink(destination: PerformanceView()) {
                        ModuleRow(icon: "gauge.with.dots.needle.33percent", color: .orange,
                                  title: "流畅度 / 抗卡顿", subtitle: "帧率 · 动画加速 · 后台抑制")
                    }
                    NavigationLink(destination: BatteryView()) {
                        ModuleRow(icon: "battery.100.bolt", color: .green,
                                  title: "省电续航", subtitle: "电量 · 电池守护")
                    }
                    NavigationLink(destination: StorageView()) {
                        ModuleRow(icon: "internaldrive", color: .blue,
                                  title: "存储清理", subtitle: "容量 · 缓存清理")
                    }
                    NavigationLink(destination: AppearanceView()) {
                        ModuleRow(icon: "paintbrush.fill", color: .purple,
                                  title: "UI美化 / 功能增强", subtitle: "状态栏 · 系统微调")
                    }
                }

                Section {
                    Text("iPhone 6S（A9）专属优化 · iOS 15.x · 仅供个人学习研究")
                        .font(.caption2).foregroundColor(.secondary)
                }
            }
            .navigationTitle("6S Boost")
            .sheet(isPresented: $showJailbreakGuide) { JailbreakGuideView() }
        }
        .onAppear { info.refreshAll() }
    }
}

struct ModuleRow: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3).foregroundColor(.white)
                .frame(width: 38, height: 38)
                .background(RoundedRectangle(cornerRadius: 9).fill(color))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body)
                Text(subtitle).font(.caption).foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct JailbreakGuideView: View {
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("为什么需要越狱？").font(.headline)
                    Text("""
                    iOS 的应用沙盒禁止普通 App 修改系统动画、后台进程和状态栏。
                    这些优化必须由越狱插件（tweak）在系统进程内完成。
                    """)
                    Text("iPhone 6S / iOS 15.x 越狱步骤概览").font(.headline)
                    Text("""
                    1. 确认系统为 iOS 15.0 - 15.7.x（设置 → 通用 → 关于本机）
                    2. iPhone 6S 是 A9 芯片，使用 palera1n（rootless）越狱
                    3. 越狱需要一台电脑，通过 USB 引导
                    4. 越狱后安装 Sileo 包管理器
                    5. 安装本项目的 tweak，或注入版 IPA
                    """)
                    Text("详细步骤见项目 Docs/jailbreak-guide.md")
                        .font(.caption).foregroundColor(.secondary)
                }
                .padding()
            }
            .navigationTitle("越狱引导")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
