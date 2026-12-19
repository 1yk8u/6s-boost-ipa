import Foundation
import UIKit

/// 越狱环境检测。仅用于给出引导提示，不作为安全校验。
enum JailbreakDetect {

    static var isJailbroken: Bool {
        return checkSandbox() || checkPaths() || checkSchemes()
    }

    /// 越狱进程通常能访问沙盒外的路径
    private static func checkSandbox() -> Bool {
        let paths = [
            "/Applications/Cydia.app",
            "/Applications/Sileo.app",
            "/Library/MobileSubstrate/MobileSubstrate.dylib",
            "/var/lib/dpkg/status",
            "/bin/bash",
            "/usr/sbin/sshd"
        ]
        return paths.contains { FileManager.default.fileExists(atPath: $0) }
    }

    /// 尝试写入沙盒外目录，越狱环境会成功
    private static func checkPaths() -> Bool {
        let test = "/private/6sboost_jb_test_\(UUID().uuidString)"
        do {
            try "test".write(toFile: test, atomically: true, encoding: .utf8)
            try FileManager.default.removeItem(atPath: test)
            return true
        } catch {
            return false
        }
    }

    /// 常见越狱工具 URL Scheme
    private static func checkSchemes() -> Bool {
        let schemes = ["cydia://", "sileo://", "zbra://", "filza://"]
        return schemes.contains { s in
            guard let u = URL(string: s) else { return false }
            return UIApplication.shared.canOpenURL(u)
        }
    }

    /// palera1n rootless 环境的额外标识
    static var isRootless: Bool {
        FileManager.default.fileExists(atPath: "/var/jb")
    }
}
