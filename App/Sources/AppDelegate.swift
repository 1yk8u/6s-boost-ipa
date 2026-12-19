import SwiftUI

// App 入口。iOS 15 兼容写法。
@main
struct BoostApp: App {
    @StateObject private var prefs = Preferences.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(prefs)
                .onAppear {
                    // 首次启动建立默认配置，供注入的 tweak 读取
                    Preferences.shared.ensureDefaults()
                }
        }
    }
}
