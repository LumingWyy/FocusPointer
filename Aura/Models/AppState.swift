import Foundation
import SwiftUI
import AppKit
import Combine

/// 应用全局状态管理
/// 遵循 MVVM 架构模式，集中管理设置、高亮引擎、权限状态与全局快捷键
@MainActor
final class AppState: ObservableObject {
    /// 单例实例
    static let shared = AppState()

    /// 设置管理器
    @Published var settingsManager: SettingsManager

    /// 高亮管理器
    @Published var highlightManager: HighlightManager

    /// 高亮开启状态镜像（驱动菜单栏图标状态刷新）
    @Published private(set) var highlightOn: Bool = false

    /// 辅助功能权限实时授权状态
    @Published private(set) var isAccessibilityTrusted: Bool = AXIsProcessTrusted()

    // MARK: - Private Collaborators

    private let mouseMonitor: MouseEventMonitoring
    private let keyboardMonitor: KeyboardShortcutMonitoring
    private var settingsWindowController: SettingsWindowController?
    private var cancellables = Set<AnyCancellable>()

    private static let firstLaunchKey = "com.aura.hasCompletedFirstLaunch"

    // MARK: - Initialization

    private init(
        settingsManager: SettingsManager = SettingsManager(),
        mouseMonitor: MouseEventMonitoring = MouseEventMonitor(),
        keyboardMonitor: KeyboardShortcutMonitoring = KeyboardShortcutMonitor()
    ) {
        self.settingsManager = settingsManager
        self.mouseMonitor = mouseMonitor
        self.highlightManager = HighlightManager(
            settingsManager: settingsManager,
            mouseMonitor: mouseMonitor
        )
        self.keyboardMonitor = keyboardMonitor
        self.settingsWindowController = SettingsWindowController(
            settingsManager: settingsManager,
            appState: self
        )

        bindStreams()

        // 默认启用高亮引擎
        self.highlightManager.isEnabled = true

        // 首次启动或用户勾选“启动时显示设置”时自动展示设置面板（单元测试宿主环境除外）
        let isRunningUnitTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        let hasLaunchedBefore = UserDefaults.standard.bool(forKey: Self.firstLaunchKey)
        if !isRunningUnitTests && (!hasLaunchedBefore || settingsManager.settings.showSettingsOnLaunch) {
            UserDefaults.standard.set(true, forKey: Self.firstLaunchKey)
            self.settingsWindowController?.show()
        }

        keyboardMonitor.startMonitoring()
    }

    // MARK: - Reactive Bindings

    private func bindStreams() {
        highlightManager.$isEnabled
            .sink { [weak self] enabled in
                self?.highlightOn = enabled
            }
            .store(in: &cancellables)

        mouseMonitor.accessibilityTrustedPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] trusted in
                self?.isAccessibilityTrusted = trusted
            }
            .store(in: &cancellables)

        keyboardMonitor.toggleRequested
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in
                self?.toggleHighlight()
            }
            .store(in: &cancellables)

        keyboardMonitor.flashRequested
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in
                self?.flashCursorSpotlight()
            }
            .store(in: &cancellables)

        keyboardMonitor.settingsRequested
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in
                self?.showSettings()
            }
            .store(in: &cancellables)
    }

    // MARK: - Application Actions

    /// 退出应用程序
    func quitApplication() {
        NSApplication.shared.terminate(nil)
    }

    /// 打开或置前设置窗口
    func showSettings() {
        settingsWindowController?.show()
    }

    /// 切换高亮总开关
    func toggleHighlight() {
        highlightManager.toggle()
    }

    /// 请求并跳转至系统辅助功能授权页面
    func requestAccessibilityPermission() {
        mouseMonitor.requestAccessibilityPermission(prompt: true)
    }

    /// 在当前鼠标位置闪现一次聚光光环
    func flashCursorSpotlight() {
        highlightManager.flashSpotlightOnce()
    }

    /// 兼容旧版调试触发方法
    func debugFlashHighlightOnce() {
        flashCursorSpotlight()
    }
}
