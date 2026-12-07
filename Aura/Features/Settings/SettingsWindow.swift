import SwiftUI
import AppKit

/// 设置窗口生命周期控制器
/// 采用原生透明标题栏融合设计，确保单实例复用、可靠关闭以及快捷键录制状态安全复位
@MainActor
final class SettingsWindowController: NSObject {
    // MARK: - Properties

    private var window: NSWindow?
    private let settingsManager: SettingsManager
    private weak var appState: AppState?

    // MARK: - Initialization

    init(settingsManager: SettingsManager, appState: AppState? = nil) {
        self.settingsManager = settingsManager
        self.appState = appState
    }

    // MARK: - Public Methods

    /// 显示或置前设置窗口
    func show() {
        if let existingWindow = window {
            existingWindow.orderFrontRegardless()
            existingWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView(
            settingsManager: settingsManager,
            appState: appState,
            onClose: { [weak self] in
                self?.close()
            }
        )
        let hostingView = NSHostingView(rootView: settingsView)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 580, height: 740),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        window.minSize = NSSize(width: 540, height: 640)
        window.maxSize = NSSize(width: 720, height: 940)
        window.title = "Aura Settings"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = false
        window.contentView = hostingView
        window.isReleasedWhenClosed = false
        window.center()
        window.delegate = self

        self.window = window

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    /// 关闭设置窗口
    func close() {
        appState?.setShortcutRecording(false)
        window?.close()
    }
}

// MARK: - NSWindowDelegate

extension SettingsWindowController: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        appState?.setShortcutRecording(false)
    }

    func windowDidResignKey(_ notification: Notification) {
        appState?.setShortcutRecording(false)
    }
}
