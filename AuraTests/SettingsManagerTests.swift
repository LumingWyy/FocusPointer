import XCTest
@testable import Aura

final class SettingsManagerTests: XCTestCase {
    func testPersistenceAcrossInstances() throws {
        // Arrange: use isolated UserDefaults suite
        let suiteName = "com.aura.tests.settings.\(UUID().uuidString)"
        guard let ud = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create UserDefaults suite")
            return
        }

        let manager1 = SettingsManager(userDefaults: ud)

        // Act: change and persist settings
        manager1.settings.borderThickness = .large
        manager1.settings.colorTheme = .sunset
        manager1.settings.highlightMode = .halo
        manager1.settings.haloScale = .spacious
        manager1.settings.fadeSpeed = .snappy
        manager1.settings.highlightRightClick = true

        // Create a second manager reading from the same store
        let manager2 = SettingsManager(userDefaults: ud)

        // Assert: values are persisted
        XCTAssertEqual(manager2.settings.borderThickness, .large)
        XCTAssertEqual(manager2.settings.colorTheme, .sunset)
        XCTAssertEqual(manager2.settings.highlightMode, .halo)
        XCTAssertEqual(manager2.settings.haloScale, .spacious)
        XCTAssertEqual(manager2.settings.fadeSpeed, .snappy)
        XCTAssertTrue(manager2.settings.highlightRightClick)
    }

    func testBackwardCompatibilityWithLegacyJSON() throws {
        let suiteName = "com.aura.tests.settings.legacy.\(UUID().uuidString)"
        guard let ud = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create UserDefaults suite")
            return
        }

        // Simulate v1.0 saved JSON with only borderThickness and colorTheme
        let legacyJSON = #"{"borderThickness":"大","colorTheme":"蓝色主题"}"#.data(using: .utf8)!
        ud.set(legacyJSON, forKey: "com.aura.highlightSettings")

        let manager = SettingsManager(userDefaults: ud)
        XCTAssertEqual(manager.settings.borderThickness, .large)
        XCTAssertEqual(manager.settings.colorTheme, .blue)
        XCTAssertEqual(manager.settings.highlightMode, .smart)
        XCTAssertEqual(manager.settings.haloScale, .regular)
        XCTAssertEqual(manager.settings.fadeSpeed, .balanced)
    }

    func testAllColorThemesHaveSeamlessClosedLoopStops() {
        for theme in HighlightSettings.ColorTheme.allCases {
            XCTAssertGreaterThanOrEqual(theme.colors.count, 5, "\(theme.displayName) should have rich stops")
            XCTAssertEqual(theme.colors.first, theme.colors.last, "\(theme.displayName) stops must close seamlessly")
            XCTAssertEqual(theme.cgColors.count, theme.colors.count)
        }
    }

    func testOpticalParametersClampToSafeBounds() {
        let settings = HighlightSettings(glowIntensity: 4.0, fillOpacity: -0.5)
        XCTAssertEqual(settings.glowIntensity, 1.0)
        XCTAssertEqual(settings.fillOpacity, 0.0)
    }

    func testResetToDefaultRestoresDefaultValues() throws {
        let suiteName = "com.aura.tests.settings.reset.\(UUID().uuidString)"
        let ud = UserDefaults(suiteName: suiteName)!
        let manager = SettingsManager(userDefaults: ud)

        manager.settings.colorTheme = .gold
        manager.settings.borderThickness = .small
        manager.settings.highlightMode = .frame
        manager.resetToDefault()

        XCTAssertEqual(manager.settings, .default)
    }
}
