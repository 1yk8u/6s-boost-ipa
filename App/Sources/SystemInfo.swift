import Foundation
import SwiftUI
import UIKit
import Darwin

/// 设备与系统信息采集。沙盒内可读的部分在这里，越狱增强的部分由 tweak 补充。
final class SystemInfo: ObservableObject {

    static let shared = SystemInfo()

    @Published var fps: Int = 60
    @Published var batteryLevel: Float = 0
    @Published var batteryState: UIDevice.BatteryState = .unknown
    @Published var isLowPowerMode: Bool = false
    @Published var thermalState: ProcessInfo.ThermalState = .nominal
    @Published var usedGB: Double = 0
    @Published var totalGB: Double = 0
    @Published var freeGB: Double = 0
    @Published var usedMemoryMB: Double = 0
    @Published var deviceModel: String = ""
    @Published var iosVersion: String = ""

    private var displayLink: CADisplayLink?
    private var frameCount = 0
    private var lastTimestamp: CFTimeInterval = 0

    private init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        refreshStatic()
        refreshBattery()
        refreshStorage()
    }

    // MARK: - FPS 监测

    func startFPSMonitoring() {
        guard displayLink == nil else { return }
        displayLink = CADisplayLink(target: self, selector: #selector(tick(_:)))
        displayLink?.add(to: .main, forMode: .common)
    }

    func stopFPSMonitoring() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func tick(_ link: CADisplayLink) {
        if lastTimestamp == 0 { lastTimestamp = link.timestamp; return }
        frameCount += 1
        let delta = link.timestamp - lastTimestamp
        if delta >= 1.0 {
            fps = Int(round(Double(frameCount) / delta))
            frameCount = 0
            lastTimestamp = link.timestamp
        }
    }

    // MARK: - 刷新

    func refreshAll() {
        refreshBattery()
        refreshStorage()
        refreshMemory()
        refreshThermal()
        refreshStatic()
    }

    private func refreshStatic() {
        deviceModel = Self.modelIdentifier()
        iosVersion = UIDevice.current.systemVersion
    }

    func refreshBattery() {
        let dev = UIDevice.current
        batteryLevel = dev.batteryLevel >= 0 ? dev.batteryLevel : 0
        batteryState = dev.batteryState
        isLowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    func refreshStorage() {
        guard let attrs = try? FileManager.default.attributesOfFileSystem(
            forPath: NSHomeDirectory()
        ) else { return }
        let total = (attrs[.systemSize] as? NSNumber)?.doubleValue ?? 0
        let free = (attrs[.systemFreeSize] as? NSNumber)?.doubleValue ?? 0
        totalGB = total / 1_073_741_824
        freeGB = free / 1_073_741_824
        usedGB = totalGB - freeGB
    }

    func refreshMemory() {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        let result = withUnsafeMutablePointer(to: &info) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: 1) { p in
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), p, &count)
            }
        }
        if result == KERN_SUCCESS {
            usedMemoryMB = Double(info.resident_size) / 1_048_576
        }
    }

    func refreshThermal() {
        thermalState = ProcessInfo.processInfo.thermalState
    }

    // MARK: - 型号识别

    private static func modelIdentifier() -> String {
        var size = 0
        sysctlbyname("hw.machine", nil, &size, nil, 0)
        var machine = [CChar](repeating: 0, count: size)
        sysctlbyname("hw.machine", &machine, &size, nil, 0)
        return String(cString: machine)
    }

    /// 是否是我们支持的 iPhone 6S（iPhone8,1 / iPhone8,2）
    var isSupportedDevice: Bool {
        deviceModel.hasPrefix("iPhone8,")
    }

    var thermalDescription: String {
        switch thermalState {
        case .nominal: return "正常"
        case .fair: return "轻微发热"
        case .serious: return "明显发热"
        case .critical: return "过热降频"
        @unknown default: return "未知"
        }
    }
}
