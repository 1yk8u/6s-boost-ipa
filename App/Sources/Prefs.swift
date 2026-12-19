import Foundation
import SwiftUI

/// App 与越狱 tweak 之间的共享配置。
/// 双方读写同一路径的 plist，tweak 通过 NotificationCenter / CFNotification 监听变化实时生效。
final class Preferences: ObservableObject {

    static let shared = Preferences()

    /// 与 tweak 约定的共享 plist 路径（tweak 侧硬编码同一路径）
    static let sharedPlistURL = URL(
        fileURLWithPath: "/var/mobile/Library/Preferences/com.6sboost.prefs.plist"
    )

    @Published var animationBoost: Bool {
        didSet { setBool(animationBoost, forKey: Keys.animationBoost) }
    }
    @Published var backgroundFreeze: Bool {
        didSet { setBool(backgroundFreeze, forKey: Keys.backgroundFreeze) }
    }
    @Published var batterySaver: Bool {
        didSet { setBool(batterySaver, forKey: Keys.batterySaver) }
    }
    @Published var cacheAutoClean: Bool {
        didSet { setBool(cacheAutoClean, forKey: Keys.cacheAutoClean) }
    }
    @Published var statusBarEnhance: Bool {
        didSet { setBool(statusBarEnhance, forKey: Keys.statusBarEnhance) }
    }
    @Published var animationSpeed: Float {
        didSet { setFloat(animationSpeed, forKey: Keys.animationSpeed) }
    }

    private enum Keys {
        static let animationBoost   = "animationBoost"
        static let backgroundFreeze = "backgroundFreeze"
        static let batterySaver     = "batterySaver"
        static let cacheAutoClean   = "cacheAutoClean"
        static let statusBarEnhance = "statusBarEnhance"
        static let animationSpeed   = "animationSpeed"
    }

    private init() {
        let d = Self.readDict()
        self.animationBoost   = d[Keys.animationBoost] as? Bool ?? true
        self.backgroundFreeze = d[Keys.backgroundFreeze] as? Bool ?? true
        self.batterySaver     = d[Keys.batterySaver] as? Bool ?? false
        self.cacheAutoClean   = d[Keys.cacheAutoClean] as? Bool ?? true
        self.statusBarEnhance = d[Keys.statusBarEnhance] as? Bool ?? false
        self.animationSpeed   = d[Keys.animationSpeed] as? Float ?? 1.6
    }

    /// 建立默认配置，确保 tweak 首次读取就有值
    func ensureDefaults() {
        let d = Self.readDict()
        if d[Keys.animationBoost] == nil { setBool(true, forKey: Keys.animationBoost) }
        if d[Keys.backgroundFreeze] == nil { setBool(true, forKey: Keys.backgroundFreeze) }
        if d[Keys.batterySaver] == nil { setBool(false, forKey: Keys.batterySaver) }
        if d[Keys.cacheAutoClean] == nil { setBool(true, forKey: Keys.cacheAutoClean) }
        if d[Keys.statusBarEnhance] == nil { setBool(false, forKey: Keys.statusBarEnhance) }
        if d[Keys.animationSpeed] == nil { setFloat(1.6, forKey: Keys.animationSpeed) }
    }

    private func setBool(_ value: Bool, forKey key: String) {
        var d = Self.readDict()
        d[key] = value
        Self.writeDict(d)
        notifyTweak()
    }

    private func setFloat(_ value: Float, forKey key: String) {
        var d = Self.readDict()
        d[key] = value
        Self.writeDict(d)
        notifyTweak()
    }

    /// 通知 tweak 配置已变化（CFNotificationCenter 跨进程，Darwin 通知）
    private func notifyTweak() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(
            center,
            CFNotificationName("com.6sboost.prefs.changed" as CFString),
            nil, nil, true
        )
    }

    private static func readDict() -> [String: Any] {
        (NSDictionary(contentsOf: sharedPlistURL) as? [String: Any]) ?? [:]
    }

    private static func writeDict(_ dict: [String: Any]) {
        let ns = NSDictionary(dictionary: dict)
        // 沙盒 App 通常写不到 /var/mobile/...，注入并提权后由 tweak 兜底；
        // 未越狱时降级写容器内，界面仍可用。
        if !ns.write(to: sharedPlistURL, atomically: true) {
            let fallback = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("com.6sboost.prefs.plist")
            ns.write(to: fallback, atomically: true)
        }
    }
}
