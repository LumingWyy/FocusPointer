import Cocoa
import Combine
import os

/// 键盘快捷键监听协议
protocol KeyboardShortcutMonitoring: AnyObject {
    var toggleRequested: AnyPublisher<Void, Never> { get }
    var flashRequested: AnyPublisher<Void, Never> { get }
    var settingsRequested: AnyPublisher<Void, Never> { get }
    func startMonitoring()
    func stopMonitoring()
}

extension KeyboardShortcutMonitoring {
    var flashRequested: AnyPublisher<Void, Never> { Empty().eraseToAnyPublisher() }
    var settingsRequested: AnyPublisher<Void, Never> { Empty().eraseToAnyPublisher() }
}

/// 全局与本地键盘快捷键监听器
/// - ⌃⌥⌘H: 切换高亮开关
/// - ⌃⌥⌘F: 闪现定位当前鼠标位置
/// - ⌃⌥⌘,: 打开设置面板
final class KeyboardShortcutMonitor: KeyboardShortcutMonitoring {
    // MARK: - Public Publishers

    private let toggleSubject = PassthroughSubject<Void, Never>()
    private let flashSubject = PassthroughSubject<Void, Never>()
    private let settingsSubject = PassthroughSubject<Void, Never>()

    var toggleRequested: AnyPublisher<Void, Never> { toggleSubject.eraseToAnyPublisher() }
    var flashRequested: AnyPublisher<Void, Never> { flashSubject.eraseToAnyPublisher() }
    var settingsRequested: AnyPublisher<Void, Never> { settingsSubject.eraseToAnyPublisher() }

    // MARK: - Private State

    private let logger = Logger(subsystem: "com.aura.Aura", category: "KeyboardShortcutMonitor")
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var isMonitoring = false

    // Virtual key codes (ANSI/JIS layout independent)
    private let keycodeF: UInt16 = 3      // 'F'
    private let keycodeH: UInt16 = 4      // 'H'
    private let keycodeComma: UInt16 = 43 // ','

    deinit {
        stopMonitoring()
    }

    // MARK: - Monitoring

    func startMonitoring() {
        guard !isMonitoring else { return }

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            _ = self?.handleKeyDown(event)
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            guard let self = self else { return event }
            return self.handleKeyDown(event) ? nil : event
        }

        isMonitoring = true
        logger.debug("Keyboard shortcuts active (⌃⌥⌘H toggle, ⌃⌥⌘F flash, ⌃⌥⌘, settings)")
    }

    func stopMonitoring() {
        guard isMonitoring else { return }
        if let gm = globalMonitor { NSEvent.removeMonitor(gm) }
        if let lm = localMonitor { NSEvent.removeMonitor(lm) }
        globalMonitor = nil
        localMonitor = nil
        isMonitoring = false
    }

    // MARK: - Key Matching

    /// 返回是否命中并消费了快捷键
    @discardableResult
    private func handleKeyDown(_ event: NSEvent) -> Bool {
        guard !event.isARepeat else { return false }

        let relevantModifiers = event.modifierFlags.intersection([.control, .option, .command, .shift])
        let hyperChord: NSEvent.ModifierFlags = [.control, .option, .command]

        guard relevantModifiers == hyperChord else { return false }

        switch event.keyCode {
        case keycodeH:
            toggleSubject.send(())
            return true
        case keycodeF:
            flashSubject.send(())
            return true
        case keycodeComma:
            settingsSubject.send(())
            return true
        default:
            return false
        }
    }
}
