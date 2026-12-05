import AppKit
import HotKey
import Observation

struct HotKeyShortcut: Equatable {
    let key: Key
    let modifiers: NSEvent.ModifierFlags

    static let `default` = HotKeyShortcut(key: .k, modifiers: .option)

    var displayString: String {
        var result = ""
        if modifiers.contains(.control) { result += "⌃" }
        if modifiers.contains(.option) { result += "⌥" }
        if modifiers.contains(.shift) { result += "⇧" }
        if modifiers.contains(.command) { result += "⌘" }
        result += key.description.uppercased()
        return result
    }

    static let supportedModifiers: NSEvent.ModifierFlags = [.control, .option, .shift, .command]
}

@MainActor
@Observable
final class HotKeyService {
    private enum StorageKey {
        static let carbonKeyCode = "hotkey.carbonKeyCode"
        static let modifiersRaw = "hotkey.modifiersRaw"
    }

    private let defaults: UserDefaults
    private let onHotKey: () -> Void
    private var hotKey: HotKey?
    private var isPaused = false

    private(set) var shortcut: HotKeyShortcut

    init(
        defaults: UserDefaults = .standard,
        onHotKey: @escaping () -> Void
    ) {
        self.defaults = defaults
        self.onHotKey = onHotKey
        self.shortcut = Self.loadShortcut(from: defaults)
        registerHotKey()
    }

    func update(shortcut: HotKeyShortcut) {
        self.shortcut = shortcut
        save(shortcut)
        if !isPaused {
            registerHotKey()
        }
    }

    func resetToDefault() {
        update(shortcut: .default)
    }

    func setPaused(_ paused: Bool) {
        guard isPaused != paused else { return }
        isPaused = paused
        if paused {
            hotKey = nil
        } else {
            registerHotKey()
        }
    }

    private func registerHotKey() {
        hotKey = HotKey(
            key: shortcut.key,
            modifiers: shortcut.modifiers,
            keyDownHandler: onHotKey
        )
    }

    private func save(_ shortcut: HotKeyShortcut) {
        defaults.set(Int(shortcut.key.carbonKeyCode), forKey: StorageKey.carbonKeyCode)
        defaults.set(Int(shortcut.modifiers.rawValue), forKey: StorageKey.modifiersRaw)
    }

    private static func loadShortcut(from defaults: UserDefaults) -> HotKeyShortcut {
        guard defaults.object(forKey: StorageKey.carbonKeyCode) != nil,
              defaults.object(forKey: StorageKey.modifiersRaw) != nil else {
            return .default
        }

        let keyCode = UInt32(defaults.integer(forKey: StorageKey.carbonKeyCode))
        let modifiers = NSEvent.ModifierFlags(
            rawValue: UInt(defaults.integer(forKey: StorageKey.modifiersRaw))
        ).intersection(HotKeyShortcut.supportedModifiers)

        guard let key = Key(carbonKeyCode: keyCode), !modifiers.isEmpty else {
            return .default
        }

        return HotKeyShortcut(key: key, modifiers: modifiers)
    }
}
