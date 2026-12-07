import Cocoa
import Combine
import Carbon.HIToolbox
import os

/// 键盘快捷键监听协议
protocol KeyboardShortcutMonitoring: AnyObject {
    var toggleRequested: AnyPublisher<Void, Never> { get }
    var flashRequested: AnyPublisher<Void, Never> { get }
    var settingsRequested: AnyPublisher<Void, Never> { get }
    func startMonitoring()
    func stopMonitoring()
    func updateShortcuts(
        toggle: HighlightSettings.KeyboardShortcut,
        flash: HighlightSettings.KeyboardShortcut,
        settings: HighlightSettings.KeyboardShortcut
    )
    func setSuspended(_ suspended: Bool)
}

extension KeyboardShortcutMonitoring {
    var flashRequested: AnyPublisher<Void, Never> { Empty().eraseToAnyPublisher() }
    var settingsRequested: AnyPublisher<Void, Never> { Empty().eraseToAnyPublisher() }
    func updateShortcuts(
        toggle: HighlightSettings.KeyboardShortcut,
        flash: HighlightSettings.KeyboardShortcut,
        settings: HighlightSettings.KeyboardShortcut
    ) {}
    func setSuspended(_ suspended: Bool) {}
}

/// 基于 macOS 原生 Carbon EventHotKey 的全局快捷键引擎
/// - 无需辅助功能 (Accessibility) 权限即可全局响应，更新版本后永不触发系统权限弹窗
/// - 支持运行时动态重绑、独立功能键 (F1-F20) 及录制期间临时挂起
final class KeyboardShortcutMonitor: KeyboardShortcutMonitoring {
    // MARK: - Public Publishers

    private let toggleSubject = PassthroughSubject<Void, Never>()
    private let flashSubject = PassthroughSubject<Void, Never>()
    private let settingsSubject = PassthroughSubject<Void, Never>()

    var toggleRequested: AnyPublisher<Void, Never> { toggleSubject.eraseToAnyPublisher() }
    var flashRequested: AnyPublisher<Void, Never> { flashSubject.eraseToAnyPublisher() }
    var settingsRequested: AnyPublisher<Void, Never> { settingsSubject.eraseToAnyPublisher() }

    // MARK: - Hotkey Identifiers

    private enum ActionID: UInt32 {
        case toggle = 1
        case flash = 2
        case settings = 3
    }

    /// FourCharCode 签名 'AURA'
    private static let hotKeySignature: OSType = 0x4155_5241

    // MARK: - Private State

    private let logger = Logger(subsystem: "com.aura.Aura", category: "KeyboardShortcutMonitor")
    private var eventHandlerRef: EventHandlerRef?
    private var registeredHotKeys: [ActionID: EventHotKeyRef] = [:]

    private var toggleShortcut: HighlightSettings.KeyboardShortcut = .defaultToggle
    private var flashShortcut: HighlightSettings.KeyboardShortcut = .defaultFlash
    private var settingsShortcut: HighlightSettings.KeyboardShortcut = .defaultSettings

    private var isMonitoring = false
    private var isSuspended = false

    deinit {
        stopMonitoring()
    }

    // MARK: - Monitoring Lifecycle

    func startMonitoring() {
        guard !isMonitoring else { return }
        installCarbonEventHandlerIfNeeded()
        isMonitoring = true
        if !isSuspended {
            registerAllActiveHotKeys()
        }
    }

    func stopMonitoring() {
        guard isMonitoring else { return }
        unregisterAllHotKeys()
        if let handler = eventHandlerRef {
            RemoveEventHandler(handler)
            eventHandlerRef = nil
        }
        isMonitoring = false
    }

    func updateShortcuts(
        toggle: HighlightSettings.KeyboardShortcut,
        flash: HighlightSettings.KeyboardShortcut,
        settings: HighlightSettings.KeyboardShortcut
    ) {
        guard toggle != toggleShortcut || flash != flashShortcut || settings != settingsShortcut else {
            return
        }
        toggleShortcut = toggle
        flashShortcut = flash
        settingsShortcut = settings

        if isMonitoring && !isSuspended {
            registerAllActiveHotKeys()
        }
    }

    func setSuspended(_ suspended: Bool) {
        guard isSuspended != suspended else { return }
        isSuspended = suspended
        if !isMonitoring { return }

        if suspended {
            unregisterAllHotKeys()
        } else {
            registerAllActiveHotKeys()
        }
    }

    // MARK: - Carbon EventHotKey Registration

    private func installCarbonEventHandlerIfNeeded() {
        guard eventHandlerRef == nil else { return }

        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let callback: EventHandlerUPP = { _, eventRef, userData -> OSStatus in
            guard let eventRef = eventRef, let userData = userData else {
                return OSStatus(eventNotHandledErr)
            }
            let monitor = Unmanaged<KeyboardShortcutMonitor>.fromOpaque(userData).takeUnretainedValue()
            return monitor.handleHotKeyEvent(eventRef)
        }

        var handler: EventHandlerRef?
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventSpec,
            selfPtr,
            &handler
        )

        if status == noErr {
            eventHandlerRef = handler
        } else {
            logger.error("Failed to install Carbon HotKey handler: \(status, privacy: .public)")
        }
    }

    private func registerAllActiveHotKeys() {
        unregisterAllHotKeys()
        registerSingleHotKey(toggleShortcut, id: .toggle)
        registerSingleHotKey(flashShortcut, id: .flash)
        registerSingleHotKey(settingsShortcut, id: .settings)
    }

    private func registerSingleHotKey(_ shortcut: HighlightSettings.KeyboardShortcut, id: ActionID) {
        guard shortcut.isEnabled else { return }

        let hotKeyID = EventHotKeyID(signature: Self.hotKeySignature, id: id.rawValue)
        var hotKeyRef: EventHotKeyRef?

        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode),
            shortcut.carbonModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if status == noErr, let ref = hotKeyRef {
            registeredHotKeys[id] = ref
            logger.debug("Registered hotkey [\(id.rawValue, privacy: .public)]: \(shortcut.displayString, privacy: .public)")
        } else {
            logger.error("Failed to register hotkey \(shortcut.displayString, privacy: .public) (status: \(status, privacy: .public))")
        }
    }

    private func unregisterAllHotKeys() {
        for (_, ref) in registeredHotKeys {
            UnregisterEventHotKey(ref)
        }
        registeredHotKeys.removeAll()
    }

    private func handleHotKeyEvent(_ eventRef: EventRef) -> OSStatus {
        guard !isSuspended else { return noErr }

        var hotKeyID = EventHotKeyID()
        let status = GetEventParameter(
            eventRef,
            EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotKeyID
        )

        guard status == noErr, hotKeyID.signature == Self.hotKeySignature else {
            return OSStatus(eventNotHandledErr)
        }

        switch ActionID(rawValue: hotKeyID.id) {
        case .toggle:
            toggleSubject.send(())
            return noErr
        case .flash:
            flashSubject.send(())
            return noErr
        case .settings:
            settingsSubject.send(())
            return noErr
        case .none:
            return OSStatus(eventNotHandledErr)
        }
    }
}
