struct RadialMenuItem: Identifiable {
    let id: String
    let title: String
    let icon: String
    let destination: Destination

    enum Destination {
        case action(AppAction)
        case submenu([RadialMenuItem])
    }

    init(action: AppAction) {
        self.id = action.id
        self.title = action.menuTitle
        self.icon = action.icon
        self.destination = .action(action)
    }

    init(group: AppActionGroup, actions: [AppAction]? = nil) {
        let subActions = actions ?? group.actions
        self.id = group.id
        self.title = group.title
        self.icon = group.icon
        self.destination = .submenu(subActions.map(RadialMenuItem.init(action:)))
    }
}
