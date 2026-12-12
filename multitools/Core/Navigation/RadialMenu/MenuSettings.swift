import Foundation
import Observation
import SwiftUI

struct MenuActionItemConfig: Codable, Identifiable, Equatable {
    let id: String
    var isEnabled: Bool

    var action: AppAction? {
        AppAction(rawValue: id)
    }
}

@Observable
final class MenuSettings {
    private enum Key {
        static let items = "menu.items"
        static let groupTranslateSubmenu = "menu.groupTranslateSubmenu"
    }

    private let defaults: UserDefaults

    var items: [MenuActionItemConfig] {
        didSet { saveItems() }
    }

    var groupTranslateSubmenu: Bool {
        didSet { defaults.set(groupTranslateSubmenu, forKey: Key.groupTranslateSubmenu) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.groupTranslateSubmenu = defaults.object(forKey: Key.groupTranslateSubmenu) as? Bool ?? true
        self.items = Self.loadItems(from: defaults)
    }

    var rootItems: [RadialMenuItem] {
        RadialMenuBuilder.buildRootItems(
            from: items.compactMap { $0.isEnabled ? $0.action : nil },
            groupTranslateSubmenu: groupTranslateSubmenu
        )
    }

    var enabledCount: Int {
        items.filter(\.isEnabled).count
    }

    func canDisable(_ item: MenuActionItemConfig) -> Bool {
        !item.isEnabled || enabledCount > 1
    }

    func setEnabled(_ enabled: Bool, for id: String) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        if !enabled, enabledCount <= 1 { return }
        items[index].isEnabled = enabled
    }

    func move(from source: IndexSet, to destination: Int) {
        items.move(fromOffsets: source, toOffset: destination)
    }

    func moveUp(id: String) {
        guard let index = items.firstIndex(where: { $0.id == id }), index > 0 else { return }
        items.swapAt(index, index - 1)
    }

    func moveDown(id: String) {
        guard let index = items.firstIndex(where: { $0.id == id }), index < items.count - 1 else { return }
        items.swapAt(index, index + 1)
    }

    func resetToDefaults() {
        groupTranslateSubmenu = true
        items = Self.defaultItems
    }

    private func saveItems() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        defaults.set(data, forKey: Key.items)
    }

    private static var defaultItems: [MenuActionItemConfig] {
        AppAction.allCases.map { MenuActionItemConfig(id: $0.rawValue, isEnabled: true) }
    }

    private static func loadItems(from defaults: UserDefaults) -> [MenuActionItemConfig] {
        guard let data = defaults.data(forKey: Key.items),
              let saved = try? JSONDecoder().decode([MenuActionItemConfig].self, from: data) else {
            return defaultItems
        }

        let validIDs = Set(AppAction.allCases.map(\.rawValue))
        var reconciled = saved.filter { validIDs.contains($0.id) }
        let existingIDs = Set(reconciled.map(\.id))

        for action in AppAction.allCases where !existingIDs.contains(action.rawValue) {
            reconciled.append(MenuActionItemConfig(id: action.rawValue, isEnabled: true))
        }

        if reconciled.allSatisfy({ !$0.isEnabled }), !reconciled.isEmpty {
            reconciled[0].isEnabled = true
        }

        return reconciled
    }
}
