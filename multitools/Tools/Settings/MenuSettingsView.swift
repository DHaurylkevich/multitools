import SwiftUI

struct MenuSettingsView: View {
    @Bindable var menuSettings: MenuSettings
    let onOpenRadialMenu: () -> Void

    var body: some View {
        Form {
            Section("Layout") {
                Toggle("Group Translate actions into submenu", isOn: $menuSettings.groupTranslateSubmenu)

                HStack {
                    Text("Active root segments")
                    Spacer()
                    Text("\(menuSettings.rootItems.count)")
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                Text("Hide tools you don't use or disable submenu grouping to trigger Screenshot and Translate in a single click.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Menu items & order") {
                List {
                    ForEach(Array(menuSettings.items.enumerated()), id: \.element.id) { index, item in
                        if let action = item.action {
                            MenuItemRow(
                                item: item,
                                action: action,
                                index: index,
                                menuSettings: menuSettings
                            )
                        }
                    }
                    .onMove { source, destination in
                        menuSettings.move(from: source, to: destination)
                    }
                }
                .frame(minHeight: 190)
            }

            Section {
                HStack {
                    Text("Changes apply the next time you open the radial menu.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Button("Test Menu", action: onOpenRadialMenu)

                    Button("Reset Menu") {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                            menuSettings.resetToDefaults()
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct MenuItemRow: View {
    let item: MenuActionItemConfig
    let action: AppAction
    let index: Int
    let menuSettings: MenuSettings

    private var isInSubmenu: Bool {
        menuSettings.groupTranslateSubmenu
            && action.group == .translate
            && menuSettings.items.filter({ $0.isEnabled && $0.action?.group == .translate }).count > 1
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: action.icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(item.isEnabled ? Color.accentColor : .secondary)
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(item.isEnabled ? Color.accentColor.opacity(0.12) : PanelTokens.hoverFill)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(action.menuTitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(item.isEnabled ? .primary : .secondary)

                Text(item.isEnabled ? (isInSubmenu ? "Inside Translate submenu" : "Main ring") : "Hidden")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 2) {
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        menuSettings.moveUp(id: item.id)
                    }
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.borderless)
                .disabled(index == 0)

                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        menuSettings.moveDown(id: item.id)
                    }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.borderless)
                .disabled(index == menuSettings.items.count - 1)
            }

            Toggle("", isOn: Binding(
                get: { item.isEnabled },
                set: { menuSettings.setEnabled($0, for: item.id) }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
            .disabled(!menuSettings.canDisable(item))
            .help(menuSettings.canDisable(item) ? "Show or hide in radial menu" : "At least one tool must remain enabled")
        }
        .padding(.vertical, 2)
    }
}
