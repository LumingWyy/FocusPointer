import Cocoa
import Combine
import os

/// 鼠标事件监听协议，便于注入和测试
protocol MouseEventMonitoring: AnyObject {
    var isMouseDown: Bool { get }
    var mouseLocation: CGPoint { get }
    var isMouseDownPublisher: AnyPublisher<Bool, Never> { get }
    var mouseLocationPublisher: AnyPublisher<CGPoint, Never> { get }

    func startMonitoring()
    func stopMonitoring()
    func setPaused(_ paused: Bool)
    func updateConfiguration(highlightRightClick: Bool)
}

// MARK: - Default Protocol Implementations (Backward Compatibility for Mocks)

extension MouseEventMonitoring {
    func setPaused(_ paused: Bool) {}
    func updateConfiguration(highlightRightClick: Bool) {}
}

/// 高性能全局鼠标事件监听服务
/// - 静默监听全局鼠标点击与拖拽，绝不主动弹窗索要权限或跳转系统设置
/// - 暂停态在事件回调入口零分配短路返回，确保禁用时 0% CPU 开销
/// - 拖拽事件内置亚像素合并去重，消除高回报率鼠标的主线程洪泛
final class MouseEventMonitor: ObservableObject, MouseEventMonitoring {
    // MARK: - Published Properties

    @Published private(set) var isMouseDown = false
    @Published private(set) var mouseLocation: CGPoint = .zero

    var isMouseDownPublisher: AnyPublisher<Bool, Never> { $isMouseDown.eraseToAnyPublisher() }
    var mouseLocationPublisher: AnyPublisher<CGPoint, Never> { $mouseLocation.eraseToAnyPublisher() }

    // MARK: - Private Properties

    private let logger = Logger(subsystem: "com.aura.Aura", category: "MouseEventMonitor")
    private var eventMonitor: Any?
    private var isMonitoring = false
    private var isPaused = false
    private var highlightRightClick = false

    /// 位掩码追踪左键(bit 0)与右键(bit 1)按下状态
    private var pressedButtonsMask: Int = 0
    private var lastDispatchedLocation: CGPoint = .zero

    /// 拖拽最小位移阈值（避免亚像素重复渲染）
    private let minimumDragDelta: CGFloat = 0.5

    // MARK: - Lifecycle

    deinit {
        stopMonitoring()
    }

    // MARK: - Public Methods

    func startMonitoring() {
        isPaused = false
        guard !isMonitoring else { return }

        let mask: NSEvent.EventTypeMask = [
            .leftMouseDown,
            .leftMouseUp,
            .leftMouseDragged,
            .rightMouseDown,
            .rightMouseUp,
            .rightMouseDragged
        ]

        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handleGlobalMouseEvent(event)
        }

        isMonitoring = true
        logger.debug("Global mouse monitor installed")
    }

    func stopMonitoring() {
        guard isMonitoring else { return }

        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }

        isMonitoring = false
        pressedButtonsMask = 0
        isMouseDown = false
    }

    func setPaused(_ paused: Bool) {
        guard isPaused != paused else { return }
        isPaused = paused
        if paused {
            pressedButtonsMask = 0
            if isMouseDown {
                if Thread.isMainThread {
                    isMouseDown = false
                } else {
                    DispatchQueue.main.async { [weak self] in
                        self?.isMouseDown = false
                    }
                }
            }
        }
    }

    func updateConfiguration(highlightRightClick: Bool) {
        self.highlightRightClick = highlightRightClick
        if !highlightRightClick && (pressedButtonsMask & 0b10) != 0 {
            pressedButtonsMask &= ~0b10
            if pressedButtonsMask == 0 && isMouseDown {
                DispatchQueue.main.async { [weak self] in
                    self?.isMouseDown = false
                }
            }
        }
    }

    // MARK: - Event Handling

    private func handleGlobalMouseEvent(_ event: NSEvent) {
        guard !isPaused else { return }

        let type = event.type
        let isRightEvent = (type == .rightMouseDown || type == .rightMouseUp || type == .rightMouseDragged)
        if isRightEvent && !highlightRightClick {
            return
        }

        let currentLoc = NSEvent.mouseLocation

        switch type {
        case .leftMouseDown, .rightMouseDown:
            let bit = (type == .leftMouseDown) ? 0b01 : 0b10
            let wasDown = pressedButtonsMask != 0
            pressedButtonsMask |= bit
            lastDispatchedLocation = currentLoc

            DispatchQueue.main.async { [weak self] in
                guard let self = self, !self.isPaused else { return }
                self.mouseLocation = currentLoc
                if !wasDown {
                    self.isMouseDown = true
                }
            }

        case .leftMouseUp, .rightMouseUp:
            let bit = (type == .leftMouseUp) ? 0b01 : 0b10
            pressedButtonsMask &= ~bit
            let stillDown = pressedButtonsMask != 0

            if !stillDown {
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    self.isMouseDown = false
                }
            }

        case .leftMouseDragged, .rightMouseDragged:
            guard pressedButtonsMask != 0 else { return }
            let dx = currentLoc.x - lastDispatchedLocation.x
            let dy = currentLoc.y - lastDispatchedLocation.y
            guard hypot(dx, dy) >= minimumDragDelta else { return }
            lastDispatchedLocation = currentLoc

            DispatchQueue.main.async { [weak self] in
                guard let self = self, !self.isPaused else { return }
                self.mouseLocation = currentLoc
            }

        default:
            break
        }
    }
}
