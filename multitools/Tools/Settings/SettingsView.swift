import AppKit
import SwiftUI

struct SettingsView: View {
    private enum SettingsSection: String, CaseIterable, Identifiable {
        case menu = "Radial Menu"
        case ai = "AI & Ollama"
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

    private enum ConnectionState: Equatable {
        case idle
        case checking
        case connected([String])
        case failed(String)
    }

    private let aiSettings: AISettings
    @Bindable private var menuSettings: MenuSettings
    private let hotKeyService: HotKeyService?
    private let provider: any AIProviding
    private let onOpenRadialMenu: () -> Void

    @State private var selectedSection: SettingsSection? = .menu

    @State private var providerKind: AIProviderKind
    @State private var baseURL: String
    @State private var model: String
    @State private var contextSize: Int
    @State private var maxTokens: Int
    @State private var temperature: Double
    @State private var keepAlive: AISettings.KeepAlive
    @State private var defaultLanguage: TranslationLanguage

    @State private var connectionState: ConnectionState = .idle
    @State private var memoryActionStatus: String?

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

        self._providerKind = State(initialValue: aiSettings.selectedProvider)
        self._baseURL = State(initialValue: aiSettings.baseURL)
        self._model = State(initialValue: aiSettings.model)
        self._contextSize = State(initialValue: aiSettings.contextSize)
        self._maxTokens = State(initialValue: aiSettings.maxTokens)
        self._temperature = State(initialValue: aiSettings.temperature)
        self._keepAlive = State(initialValue: aiSettings.keepAlive)
        self._defaultLanguage = State(initialValue: aiSettings.defaultTranslationLanguage)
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

                sidebarFooter
            }
        } detail: {
            Group {
                switch selectedSection {
                case .menu:
                    menuSettingsView
                case .ai:
                    aiSettingsView
                case .general:
                    generalSettingsView
                case .none:
                    Text("Select a section")
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 660, minHeight: 470)
        .task {
            await refreshConnection()
        }
    }

    private var sidebarFooter: some View {
        VStack(spacing: 6) {
            Button {
                onOpenRadialMenu()
            } label: {
                HStack {
                    Label("Open Menu", systemImage: "cursorarrow.click.2")
                    Spacer()
                    Text(hotKeyService?.shortcut.displayString ?? HotKeyShortcut.default.displayString)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(PanelTokens.hoverFill)
                )
            }
            .buttonStyle(InteractiveButtonStyle(hoverScale: 1.01, pressedScale: 0.97))

            Button(role: .destructive) {
                NSApp.terminate(nil)
            } label: {
                HStack {
                    Label("Quit Multitools", systemImage: "power")
                    Spacer()
                }
                .foregroundStyle(.red)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
            }
            .buttonStyle(InteractiveButtonStyle(hoverScale: 1.01, pressedScale: 0.97))
        }
        .font(.system(size: 12, weight: .medium))
        .padding(10)
    }

    // MARK: - Radial Menu Editor

    private var menuSettingsView: some View {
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
                            menuItemRow(item: item, action: action, index: index)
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

                    Button("Test Menu") {
                        onOpenRadialMenu()
                    }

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

    private func menuItemRow(
        item: MenuActionItemConfig,
        action: AppAction,
        index: Int
    ) -> some View {
        let isInSubmenu = menuSettings.groupTranslateSubmenu
            && action.group == .translate
            && menuSettings.items.filter({ $0.isEnabled && $0.action?.group == .translate }).count > 1

        return HStack(spacing: 10) {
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

    // MARK: - AI & Ollama Settings

    private var aiSettingsView: some View {
        Form {
            Section("Provider") {
                Picker("AI provider", selection: $providerKind) {
                    ForEach(AIProviderKind.allCases) { kind in
                        VStack(alignment: .leading, spacing: 2) {
                            Label(kind.title, systemImage: kind.icon)
                            Text(kind.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .tag(kind)
                    }
                }
                .pickerStyle(.radioGroup)
                .onChange(of: providerKind) {
                    aiSettings.selectedProvider = providerKind
                    memoryActionStatus = nil
                    Task { await refreshConnection() }
                }

                Text("The selected provider is used for the next request, including already open tools.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if providerKind == .ollama {
                Section("Ollama server & model") {
                    HStack(spacing: 8) {
                        connectionBadge
                        Spacer()
                        Button {
                            Task { await refreshConnection() }
                        } label: {
                            Label("Refresh", systemImage: "arrow.clockwise")
                        }
                        .disabled(connectionState == .checking)
                    }

                    TextField("Server URL", text: $baseURL, prompt: Text(AISettings.defaultBaseURL))
                        .onChange(of: baseURL) {
                            aiSettings.baseURL = baseURL
                        }
                        .onSubmit {
                            Task { await refreshConnection() }
                        }

                    if case .connected(let models) = connectionState, !models.isEmpty {
                        Picker("Installed models", selection: Binding(
                            get: { models.contains(model) ? model : "" },
                            set: { selected in
                                guard !selected.isEmpty else { return }
                                model = selected
                                aiSettings.model = selected
                            }
                        )) {
                            if !models.contains(model) {
                                Text("Custom (\(model))").tag("")
                            }
                            ForEach(models, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                    }

                    TextField("Model name", text: $model, prompt: Text(AISettings.defaultModel))
                        .onChange(of: model) {
                            aiSettings.model = model
                        }
                }

                Section("Memory & lifecycle") {
                    Stepper(
                        "Context window: \(contextSize) tokens",
                        value: $contextSize,
                        in: AISettings.contextSizeRange,
                        step: 512
                    )
                    .onChange(of: contextSize) {
                        aiSettings.contextSize = contextSize
                    }

                    Picker("Free memory", selection: $keepAlive) {
                        ForEach(AISettings.KeepAlive.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .onChange(of: keepAlive) {
                        aiSettings.keepAlive = keepAlive
                    }

                    HStack(spacing: 8) {
                        Button("Warm Up Model") {
                            Task {
                                memoryActionStatus = "Loading…"
                                await provider.preload()
                                memoryActionStatus = "Model warmed up"
                            }
                        }

                        Button("Unload from RAM") {
                            Task {
                                memoryActionStatus = "Unloading…"
                                await provider.unload()
                                memoryActionStatus = "Unloaded"
                            }
                        }

                        if let memoryActionStatus {
                            Spacer()
                            Text(memoryActionStatus)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                }

            Section("Generation & defaults") {
                Stepper(
                    "Max response length: \(maxTokens) tokens",
                    value: $maxTokens,
                    in: AISettings.maxTokensRange,
                    step: 64
                )
                .onChange(of: maxTokens) {
                    aiSettings.maxTokens = maxTokens
                }

                HStack {
                    Text("Temperature: \(temperature.formatted(.number.precision(.fractionLength(1))))")
                    Slider(value: $temperature, in: AISettings.temperatureRange, step: 0.1)
                }
                .onChange(of: temperature) {
                    aiSettings.temperature = temperature
                }

                Picker("Default translate language", selection: $defaultLanguage) {
                    ForEach(TranslationLanguage.allCases) { lang in
                        Text(lang.title).tag(lang)
                    }
                }
                .onChange(of: defaultLanguage) {
                    aiSettings.defaultTranslationLanguage = defaultLanguage
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Reset AI Defaults") {
                        resetAIDefaults()
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder
    private var connectionBadge: some View {
        switch connectionState {
        case .idle, .checking:
            HStack(spacing: 6) {
                ProgressView()
                    .controlSize(.small)
                Text("Checking Ollama…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .connected(let models):
            HStack(spacing: 6) {
                Circle()
                    .fill(.green)
                    .frame(width: 8, height: 8)
                Text("Connected • \(models.count) model\(models.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .failed(let message):
            HStack(spacing: 6) {
                Circle()
                    .fill(.red)
                    .frame(width: 8, height: 8)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(1)
            }
        }
    }

    // MARK: - Shortcuts & App

    private var generalSettingsView: some View {
        Form {
            Section("Global shortcut") {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Toggle Radial Menu")
                        Text("Press anywhere on macOS to open the menu under your cursor.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    ShortcutRecorder(hotKeyService: hotKeyService)
                }

                if let hotKeyService, hotKeyService.shortcut != .default {
                    HStack {
                        Spacer()
                        Button("Reset to \(HotKeyShortcut.default.displayString)") {
                            hotKeyService.resetToDefault()
                        }
                    }
                }
            }

            Section("Tips") {
                Label("Press Esc while the radial menu or screenshot overlay is open to cancel.", systemImage: "escape")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Label("Hold Shift + Enter inside any input box to insert a new line.", systemImage: "return")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func refreshConnection() async {
        guard providerKind == .ollama else {
            connectionState = .idle
            return
        }

        connectionState = .checking
        do {
            let models = try await provider.fetchAvailableModels()
            connectionState = .connected(models)
        } catch {
            connectionState = .failed("Ollama unreachable")
        }
    }

    private func resetAIDefaults() {
        aiSettings.resetDefaults()
        baseURL = aiSettings.baseURL
        model = aiSettings.model
        contextSize = aiSettings.contextSize
        maxTokens = aiSettings.maxTokens
        temperature = aiSettings.temperature
        keepAlive = aiSettings.keepAlive
        providerKind = aiSettings.selectedProvider
        defaultLanguage = aiSettings.defaultTranslationLanguage
        memoryActionStatus = nil
        Task { await refreshConnection() }
    }
}

#if DEBUG
#Preview("Settings") {
    SettingsView()
        .frame(width: 660, height: 470)
}
#endif
