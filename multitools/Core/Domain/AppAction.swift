
enum AppAction: String, CaseIterable, Identifiable {
    case translateText
    case translateScreenshot
    case askAI
    case grammar
    
    
    var windowTitle: String {
        switch self {
        case .translateText, .translateScreenshot: return "Translate"
        case .askAI: return "Ask AI"
        case .grammar: return "Grammar & Style Check"
        }
    }

    var menuTitle: String {
        switch self {
        case .translateText: return "Translate Text"
        case .translateScreenshot: return "Screenshot"
        case .askAI: return "Ask AI"
        case .grammar: return "Grammar"
        }
    }

    var icon: String {
            switch self {
            case .translateText: return "text.alignleft"
            case .translateScreenshot: return "camera"
            case .askAI: return "sparkles"
            case .grammar: return "pencil.and.outline"
            }
        }

    var id: String { rawValue }

    var group: AppActionGroup? {
        switch self {
        case .translateText, .translateScreenshot:
            return .translate
        case .askAI, .grammar:
            return nil
        }
    }
}

enum AppActionGroup: String, Identifiable {
    case translate

    var title: String {
        switch self {
        case .translate: return "Translate"
        }
    }

    var icon: String { "character.bubble" }

    var id: String { rawValue }

    var actions: [AppAction] {
        AppAction.allCases.filter { $0.group == self }
    }
}
