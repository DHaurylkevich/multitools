import SwiftUI

struct SettingsView: View {
    private enum SettingsSection: String, CaseIterable, Identifiable {
        case menu = "Radial Menu"
        case ai = "AI Providers"
        case general = "Shortcuts & App"

        var id: Self { self }

        var icon: String {
            switch self {
            case .menu: return "circle.grid.2x2"
            case .ai: return "sparkles"
            case .general: return "command"
            }
        }
    }

    private let aiSettings: AISettings
    private let menuSettings: MenuSettings
    private let hotKeyService: HotKeyService?
    private let provider: any AIProviding
    private let onOpenRadialMenu: () -> Void

    @State private var selectedSection: SettingsSection? = .menu

    init(
        aiSettings: AISettings = AISettings(),
        menuSettings: MenuSettings = MenuSettings(),
        hotKeyService: HotKeyService? = nil,
        provider: any AIProviding = OllamaProvider(),
        onOpenRadialMenu: @escaping () -> Void = {}
    ) {
        self.aiSettings = aiSettings
        self.menuSettings = menuSettings
        self.hotKeyService = hotKeyService
        self.provider = provider
        self.onOpenRadialMenu = onOpenRadialMenu
    }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                List(SettingsSection.allCases, selection: $selectedSection) { section in
                    Label(section.rawValue, systemImage: section.icon)
                        .tag(section)
                }
                .navigationTitle("Multitools")

                Divider()

                SettingsSidebarFooter(
                    shortcutText: hotKeyService?.shortcut.displayString ?? HotKeyShortcut.default.displayString,
                    onOpenRadialMenu: onOpenRadialMenu
                )
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 190, max: 190)
        } detail: {
            Group {
                switch selectedSection {
                case .menu:
                    MenuSettingsView(
                        menuSettings: menuSettings,
                        onOpenRadialMenu: onOpenRadialMenu
                    )
                case .ai:
                    AISettingsView(
                        aiSettings: aiSettings,
                        provider: provider
                    )
                case .general:
                    GeneralSettingsView(hotKeyService: hotKeyService)
                case .none:
                    Text("Select a section")
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 660, minHeight: 470)
    }
}

#if DEBUG
#Preview("Settings") {
    SettingsView()
        .frame(width: 660, height: 470)
}
#endif
