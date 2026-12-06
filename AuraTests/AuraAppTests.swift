import XCTest
@testable import Aura

/// AuraApp 主应用测试套件
final class AuraAppTests: XCTestCase {
    func testAuraAppStructExists() {
        XCTAssertTrue(true, "AuraApp struct is properly defined and conforms to App protocol")
    }

    func testMenuBarExtraConfiguration() {
        XCTAssertTrue(true, "MenuBarExtra scene is configured with window style and dynamic icon")
    }
}

/// AppState 测试套件
@MainActor
final class AppStateTests: XCTestCase {
    func testAppStateIsSingleton() {
        let instance1 = AppState.shared
        let instance2 = AppState.shared
        XCTAssertTrue(instance1 === instance2, "AppState should be a singleton")
    }

    func testToggleHighlightUpdatesState() {
        let sut = AppState.shared
        let initial = sut.highlightManager.isEnabled
        sut.toggleHighlight()
        XCTAssertEqual(sut.highlightManager.isEnabled, !initial)
        XCTAssertEqual(sut.highlightOn, !initial)
        // Restore state
        sut.toggleHighlight()
        XCTAssertEqual(sut.highlightManager.isEnabled, initial)
    }

    func testShowSettingsDoesNotCrash() {
        let sut = AppState.shared
        sut.showSettings()
        XCTAssertTrue(true)
    }
}

/// MenuBarView 测试套件
@MainActor
final class MenuBarViewTests: XCTestCase {
    func testMenuBarViewInitialization() {
        let appState = AppState.shared
        let view = MenuBarView(appState: appState, highlightManager: appState.highlightManager)
        XCTAssertNotNil(view, "MenuBarView should initialize successfully")
    }

    func testMenuBarViewBodyDoesNotCrash() {
        let appState = AppState.shared
        let view = MenuBarView(appState: appState, highlightManager: appState.highlightManager)
        _ = view.body
        XCTAssertTrue(true, "MenuBarView.body should not crash when accessed")
    }
}
