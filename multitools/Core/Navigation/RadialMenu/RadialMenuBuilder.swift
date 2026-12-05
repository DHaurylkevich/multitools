import Foundation

enum RadialMenuBuilder {
    static var rootItems: [RadialMenuItem] {
        buildRootItems(from: AppAction.allCases, groupTranslateSubmenu: true)
    }

    static func buildRootItems(
        from actions: [AppAction],
        groupTranslateSubmenu: Bool
    ) -> [RadialMenuItem] {
        let translateActions = actions.filter { $0.group == .translate }

        guard groupTranslateSubmenu, translateActions.count > 1 else {
            return actions.map(RadialMenuItem.init(action:))
        }

        var items: [RadialMenuItem] = []
        var placedGroups: Set<AppActionGroup> = []

        for action in actions {
            guard let group = action.group else {
                items.append(RadialMenuItem(action: action))
                continue
            }

            if placedGroups.insert(group).inserted {
                let groupActions = actions.filter { $0.group == group }
                items.append(RadialMenuItem(group: group, actions: groupActions))
            }
        }

        return items
    }
}
