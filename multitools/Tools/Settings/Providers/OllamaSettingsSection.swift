import SwiftUI

struct OllamaSettingsSection: View {
    @Binding var baseURL: String
    @Binding var model: String
    @Binding var contextSize: Int
    @Binding var keepAlive: AISettings.KeepAlive

    let connectionState: ProviderConnectionState
    let memoryActionStatus: String?

    let onBaseURLChange: (String) -> Void
    let onModelChange: (String) -> Void
    let onContextSizeChange: (Int) -> Void
    let onKeepAliveChange: (AISettings.KeepAlive) -> Void
    let onRefresh: () -> Void
    let onWarmUp: () -> Void
    let onUnload: () -> Void

    var body: some View {
        Section("Ollama server & model") {
            HStack(spacing: 8) {
                ConnectionStatusBadge(
                    checkingLabel: "Checking Ollama…",
                    state: connectionState
                )
                Spacer()
                Button(action: onRefresh) {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .disabled(connectionState == .checking)
            }

            TextField("Server URL", text: $baseURL, prompt: Text(AISettings.defaultBaseURL))
                .onChange(of: baseURL) { onBaseURLChange(baseURL) }
                .onSubmit(onRefresh)

            if case .connected(let models) = connectionState, !models.isEmpty {
                Picker("Installed models", selection: Binding(
                    get: { models.contains(model) ? model : "" },
                    set: { selected in
                        guard !selected.isEmpty else { return }
                        model = selected
                        onModelChange(selected)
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
                .onChange(of: model) { onModelChange(model) }
        }

        Section("Memory & lifecycle") {
            Stepper(
                "Context window: \(contextSize) tokens",
                value: $contextSize,
                in: AISettings.contextSizeRange,
                step: 512
            )
            .onChange(of: contextSize) { onContextSizeChange(contextSize) }

            Picker("Free memory", selection: $keepAlive) {
                ForEach(AISettings.KeepAlive.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .onChange(of: keepAlive) { onKeepAliveChange(keepAlive) }

            HStack(spacing: 8) {
                Button("Warm Up Model", action: onWarmUp)
                Button("Unload from RAM", action: onUnload)

                if let memoryActionStatus {
                    Spacer()
                    Text(memoryActionStatus)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
