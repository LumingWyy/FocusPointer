import Foundation
import SwiftUI
import AppKit
import Combine

/// 应用全局状态管理
/// 遵循 MVVM 架构模式，集中管理设置、高亮引擎与自定义全局快捷键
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

        let initial = settingsManager.settings
        keyboardMonitor.updateShortcuts(
            toggle: initial.toggleShortcut,
            flash: initial.flashShortcut,
            settings: initial.settingsShortcut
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

        settingsManager.$settings
            .sink { [weak self] settings in
                self?.keyboardMonitor.updateShortcuts(
                    toggle: settings.toggleShortcut,
                    flash: settings.flashShortcut,
                    settings: settings.settingsShortcut
                )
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
        setShortcutRecording(false)
        settingsWindowController?.show()
    }

    /// 切换高亮总开关
    func toggleHighlight() {
        highlightManager.toggle()
    }

    /// 录制快捷键期间临时挂起全局热键触发，防止按键冲突
    func setShortcutRecording(_ recording: Bool) {
        keyboardMonitor.setSuspended(recording)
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
