import Cocoa
import Combine

/// 高亮效果协调管理器
/// 负责衔接鼠标事件流、配置变更与 GPU 高亮窗口生命周期
final class HighlightManager: ObservableObject {
    // MARK: - Published Properties

    /// 高亮功能是否启用
    @Published var isEnabled = false {
        didSet {
            guard isEnabled != oldValue else { return }
            if isEnabled {
                startHighlighting()
            } else {
                stopHighlighting()
            }
        }
    }

    // MARK: - Private Properties

    private let mouseMonitor: MouseEventMonitoring
    private var highlightWindow: HighlightWindow?
    private let settingsManager: SettingsManager
    private var cancellables = Set<AnyCancellable>()
    private var flashDismissWorkItem: DispatchWorkItem?

    // MARK: - Initialization

    init(settingsManager: SettingsManager, mouseMonitor: MouseEventMonitoring = MouseEventMonitor()) {
        self.settingsManager = settingsManager
        self.mouseMonitor = mouseMonitor
        self.mouseMonitor.updateConfiguration(
            highlightRightClick: settingsManager.settings.highlightRightClick
        )
        setupObservers()
        observeSettings()
    }

    // MARK: - Setup

    private func setupObservers() {
        mouseMonitor.isMouseDownPublisher
            .removeDuplicates()
            .sink { [weak self] isDown in
                guard let self = self, self.isEnabled else { return }
                if isDown {
                    self.showHighlight()
                } else {
                    self.hideHighlight()
                }
            }
            .store(in: &cancellables)

        mouseMonitor.mouseLocationPublisher
            .sink { [weak self] location in
                guard let self = self,
                      self.isEnabled,
                      self.mouseMonitor.isMouseDown else { return }
                self.updateHighlightPosition(location)
            }
            .store(in: &cancellables)
    }

    private func observeSettings() {
        settingsManager.$settings
            .removeDuplicates()
            .sink { [weak self] settings in
                guard let self = self else { return }
                self.mouseMonitor.updateConfiguration(
                    highlightRightClick: settings.highlightRightClick
                )
                self.highlightWindow?.updateSettings(settings)
            }
            .store(in: &cancellables)
    }

    // MARK: - Private Lifecycle

    private func startHighlighting() {
        mouseMonitor.startMonitoring()
        mouseMonitor.setPaused(false)
    }

    private func stopHighlighting() {
        // 保持系统监听器注册以避免重复触发辅助功能授权提示，但立即进入零开销暂停态
        mouseMonitor.setPaused(true)
        hideHighlight()
    }

    private func ensureWindow() -> HighlightWindow {
        if let existing = highlightWindow {
            return existing
        }
        let created = HighlightWindow(settings: settingsManager.settings)
        highlightWindow = created
        return created
    }

    private func showHighlight() {
        flashDismissWorkItem?.cancel()
        flashDismissWorkItem = nil

        let window = ensureWindow()
        window.beginDrag(at: mouseMonitor.mouseLocation)
    }

    private func hideHighlight() {
        highlightWindow?.hide()
    }

    private func updateHighlightPosition(_ location: CGPoint) {
        highlightWindow?.updateDrag(to: location)
    }

    // MARK: - Public Methods

    /// 切换高亮启用状态
    func toggle() {
        isEnabled.toggle()
    }

    /// 在当前鼠标指针处主动触发一次聚光定位闪现
    func flashSpotlightOnce(at location: CGPoint = NSEvent.mouseLocation) {
        flashDismissWorkItem?.cancel()
        let window = ensureWindow()
        window.show(at: location)

        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self, !self.mouseMonitor.isMouseDown else { return }
            self.highlightWindow?.hide()
        }
        flashDismissWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85, execute: workItem)
    }
}
