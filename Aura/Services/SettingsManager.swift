import Foundation
import Combine
import os

/// 设置持久化管理服务
/// 复用编码器实例并过滤无变化写入，降低高频控件调节时的磁盘序列化开销
final class SettingsManager: ObservableObject {
    // MARK: - Published Properties

    @Published var settings: HighlightSettings {
        didSet {
            guard settings != oldValue else { return }
            saveSettings()
        }
    }

    // MARK: - Private Properties

    private static let settingsKey = "com.aura.highlightSettings"
    private static let sharedEncoder = JSONEncoder()
    private static let sharedDecoder = JSONDecoder()

    private let logger = Logger(subsystem: "com.aura.Aura", category: "SettingsManager")
    private let userDefaults: UserDefaults

    // MARK: - Initialization

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        self.settings = Self.loadSettings(from: userDefaults) ?? .default
    }

    // MARK: - Public Methods

    /// 重置为默认设置
    func resetToDefault() {
        settings = .default
    }

    // MARK: - Private Methods

    private func saveSettings() {
        do {
            let data = try Self.sharedEncoder.encode(settings)
            userDefaults.set(data, forKey: Self.settingsKey)
        } catch {
            logger.error("Failed to save settings: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static func loadSettings(from userDefaults: UserDefaults) -> HighlightSettings? {
        guard let data = userDefaults.data(forKey: settingsKey) else {
            return nil
        }

        do {
            return try sharedDecoder.decode(HighlightSettings.self, from: data)
        } catch {
            return nil
        }
    }
}
