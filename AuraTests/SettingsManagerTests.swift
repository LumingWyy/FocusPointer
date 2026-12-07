import XCTest
import AppKit
import Carbon.HIToolbox
@testable import Aura

final class SettingsManagerTests: XCTestCase {
    func testPersistenceAcrossInstances() throws {
        let suiteName = "com.aura.tests.settings.\(UUID().uuidString)"
        guard let ud = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create UserDefaults suite")
            return
        }

        let manager1 = SettingsManager(userDefaults: ud)

        let customToggle = HighlightSettings.KeyboardShortcut(
            keyCode: UInt16(kVK_F6),
            modifiers: 0,
            isEnabled: true
        )

        manager1.settings.borderThickness = .large
        manager1.settings.colorTheme = .sunset
        manager1.settings.highlightMode = .halo
        manager1.settings.haloScale = .spacious
        manager1.settings.fadeSpeed = .snappy
        manager1.settings.highlightRightClick = true
        manager1.settings.toggleShortcut = customToggle

        let manager2 = SettingsManager(userDefaults: ud)

        XCTAssertEqual(manager2.settings.borderThickness, .large)
        XCTAssertEqual(manager2.settings.colorTheme, .sunset)
        XCTAssertEqual(manager2.settings.highlightMode, .halo)
        XCTAssertEqual(manager2.settings.haloScale, .spacious)
        XCTAssertEqual(manager2.settings.fadeSpeed, .snappy)
        XCTAssertTrue(manager2.settings.highlightRightClick)
        XCTAssertEqual(manager2.settings.toggleShortcut, customToggle)
        XCTAssertEqual(manager2.settings.toggleShortcut.displayString, "F6")
    }

    func testBackwardCompatibilityWithLegacyJSON() throws {
        let suiteName = "com.aura.tests.settings.legacy.\(UUID().uuidString)"
        guard let ud = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create UserDefaults suite")
            return
        }

        let legacyJSON = #"{"borderThickness":"大","colorTheme":"蓝色主题"}"#.data(using: .utf8)!
        ud.set(legacyJSON, forKey: "com.aura.highlightSettings")

        let manager = SettingsManager(userDefaults: ud)
        XCTAssertEqual(manager.settings.borderThickness, .large)
        XCTAssertEqual(manager.settings.colorTheme, .blue)
        XCTAssertEqual(manager.settings.highlightMode, .smart)
        XCTAssertEqual(manager.settings.haloScale, .regular)
        XCTAssertEqual(manager.settings.fadeSpeed, .balanced)
        XCTAssertEqual(manager.settings.toggleShortcut, .defaultToggle)
        XCTAssertEqual(manager.settings.flashShortcut, .defaultFlash)
        XCTAssertEqual(manager.settings.settingsShortcut, .defaultSettings)
    }

    func testShortcutRecordingValidationAndFormatting() {
        typealias Shortcut = HighlightSettings.KeyboardShortcut

        // 1. Bare alphanumeric key without primary modifiers is ignored so typing isn't hijacked
        let bareLetter = Shortcut.record(keyCode: UInt16(kVK_ANSI_H), modifierFlags: [])
        XCTAssertEqual(bareLetter, .ignored)

        // 2. Shift-only letter is ignored
        let shiftOnlyLetter = Shortcut.record(keyCode: UInt16(kVK_ANSI_H), modifierFlags: [.shift])
        XCTAssertEqual(shiftOnlyLetter, .ignored)

        // 3. Standalone Function key (F6) is allowed for single-key quick toggle
        let f6Outcome = Shortcut.record(keyCode: UInt16(kVK_F6), modifierFlags: [])
        XCTAssertEqual(
            f6Outcome,
            .recorded(Shortcut(keyCode: UInt16(kVK_F6), modifiers: 0, isEnabled: true))
        )

        // 4. Command + Shift + X records and formats in Apple HIG symbol order
        let cmdShiftX = Shortcut.record(
            keyCode: UInt16(kVK_ANSI_X),
            modifierFlags: [.command, .shift]
        )
        if case .recorded(let recorded) = cmdShiftX {
            XCTAssertEqual(recorded.keyTokens, ["⇧", "⌘", "X"])
            XCTAssertEqual(recorded.displayString, "⇧⌘X")
        } else {
            XCTFail("Expected ⇧⌘X to be recorded")
        }

        // 5. Escape cancels and Delete clears
        XCTAssertEqual(
            Shortcut.record(keyCode: UInt16(kVK_Escape), modifierFlags: []),
            .cancelled
        )
        XCTAssertEqual(
            Shortcut.record(keyCode: UInt16(kVK_Delete), modifierFlags: []),
            .cleared
        )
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
        manager.settings.toggleShortcut = HighlightSettings.KeyboardShortcut(
            keyCode: UInt16(kVK_F5),
            modifiers: 0
        )
        manager.resetToDefault()

        XCTAssertEqual(manager.settings, .default)
    }
}
