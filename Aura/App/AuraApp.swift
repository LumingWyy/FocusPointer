import SwiftUI

/// Aura 主应用入口
/// 常驻 macOS 菜单栏，提供低延迟演示聚光与框选高亮
@main
struct AuraApp: App {
    @StateObject private var appState = AppState.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(appState: appState, highlightManager: appState.highlightManager)
        } label: {
            Image(systemName: appState.highlightOn ? "target" : "circle.dashed")
                .symbolRenderingMode(.hierarchical)
                .accessibilityLabel(appState.highlightOn ? "Aura Active" : "Aura Paused")
        }
        .menuBarExtraStyle(.window)
    }
}
