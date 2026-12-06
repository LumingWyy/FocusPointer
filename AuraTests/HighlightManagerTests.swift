import XCTest
import Combine
import CoreGraphics
@testable import Aura

// Mock monitor implementing protocol for deterministic testing
final class MockMouseEventMonitor: MouseEventMonitoring {
    var isMouseDown: Bool = false
    var mouseLocation: CGPoint = .zero

    private let isMouseDownSubject = PassthroughSubject<Bool, Never>()
    private let mouseLocationSubject = PassthroughSubject<CGPoint, Never>()

    var isMouseDownPublisher: AnyPublisher<Bool, Never> { isMouseDownSubject.eraseToAnyPublisher() }
    var mouseLocationPublisher: AnyPublisher<CGPoint, Never> { mouseLocationSubject.eraseToAnyPublisher() }

    private(set) var startCount = 0
    private(set) var stopCount = 0
    private(set) var lastPausedState: Bool? = nil
    private(set) var rightClickEnabledHistory: [Bool] = []

    func startMonitoring() { startCount += 1 }
    func stopMonitoring() { stopCount += 1 }
    func setPaused(_ paused: Bool) { lastPausedState = paused }
    func updateConfiguration(highlightRightClick: Bool) {
        rightClickEnabledHistory.append(highlightRightClick)
    }

    // helpers
    func sendMouseDown(_ down: Bool) {
        isMouseDown = down
        isMouseDownSubject.send(down)
    }

    func sendLocation(_ point: CGPoint) {
        mouseLocation = point
        mouseLocationSubject.send(point)
    }
}

@MainActor
final class HighlightManagerTests: XCTestCase {
    func testToggleStartsAndStopsMonitoring() {
        // Arrange
        let ud = UserDefaults(suiteName: "com.aura.tests.highlight.\(UUID().uuidString)")!
        let settings = SettingsManager(userDefaults: ud)
        let mock = MockMouseEventMonitor()
        let manager = HighlightManager(settingsManager: settings, mouseMonitor: mock)

        // Act & Assert
        manager.toggle() // enable
        XCTAssertEqual(mock.startCount, 1, "Should start monitoring when enabled")
        XCTAssertEqual(mock.lastPausedState, false, "Monitor should unpause when enabled")
        XCTAssertTrue(manager.isEnabled)

        manager.toggle() // disable
        // 监听器保持注册以避免重复权限请求，同时进入暂停态确保零 CPU 开销
        XCTAssertEqual(mock.stopCount, 0, "Monitor should remain registered to avoid permission re-prompts")
        XCTAssertEqual(mock.lastPausedState, true, "Monitor should pause event processing when disabled")
        XCTAssertFalse(manager.isEnabled)
    }

    func testReceivesMouseEventsWhenEnabled() {
        // Arrange
        let ud = UserDefaults(suiteName: "com.aura.tests.highlight.events.\(UUID().uuidString)")!
        let settings = SettingsManager(userDefaults: ud)
        let mock = MockMouseEventMonitor()
        let manager = HighlightManager(settingsManager: settings, mouseMonitor: mock)

        // Act: enable and simulate click + drag + release
        manager.toggle()
        mock.sendMouseDown(true)
        mock.sendLocation(CGPoint(x: 100, y: 200))
        mock.sendLocation(CGPoint(x: 180, y: 260))
        mock.sendMouseDown(false)

        // Assert: sanity (no crash path)
        XCTAssertTrue(manager.isEnabled)
    }

    func testRightClickConfigurationSyncsWithSettings() {
        let ud = UserDefaults(suiteName: "com.aura.tests.highlight.rightclick.\(UUID().uuidString)")!
        let settings = SettingsManager(userDefaults: ud)
        let mock = MockMouseEventMonitor()
        let manager = HighlightManager(settingsManager: settings, mouseMonitor: mock)

        settings.settings.highlightRightClick = true
        XCTAssertEqual(mock.rightClickEnabledHistory.last, true)

        settings.settings.highlightRightClick = false
        XCTAssertEqual(mock.rightClickEnabledHistory.last, false)
        _ = manager
    }

    func testFlashSpotlightOnceDoesNotCrash() {
        let ud = UserDefaults(suiteName: "com.aura.tests.highlight.flash.\(UUID().uuidString)")!
        let settings = SettingsManager(userDefaults: ud)
        let mock = MockMouseEventMonitor()
        let manager = HighlightManager(settingsManager: settings, mouseMonitor: mock)

        manager.flashSpotlightOnce(at: CGPoint(x: 240, y: 240))
        XCTAssertFalse(manager.isEnabled)
    }
}
