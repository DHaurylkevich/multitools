import SwiftUI

struct APIProviderSettingsSection: View {
    let providerKind: AIProviderKind

    @Binding var apiBaseURL: String
    @Binding var apiModel: String
    @Binding var apiKey: String

    let connectionState: ProviderConnectionState

    let onBaseURLChange: (String) -> Void
    let onModelChange: (String) -> Void
    let onAPIKeyChange: (String) -> Void
    let onTestConnection: () -> Void

    var body: some View {
        Section("\(providerKind.title) endpoint & model") {
            HStack(spacing: 8) {
                ConnectionStatusBadge(
                    checkingLabel: "Checking \(providerKind.title)…",
                    state: connectionState
                )
                Spacer()
                Button(action: onTestConnection) {
                    Label("Test Connection", systemImage: "arrow.clockwise")
                }
                .disabled(connectionState == .checking)
            }

            TextField(
                "Base URL",
                text: $apiBaseURL,
                prompt: Text(AISettings.defaultAPIBaseURL(for: providerKind))
            )
            .onChange(of: apiBaseURL) { onBaseURLChange(apiBaseURL) }
            .onSubmit(onTestConnection)

            SecureField(
                "API key",
                text: $apiKey,
                prompt: Text("Your \(providerKind.title) API key")
            )
            .onChange(of: apiKey) { onAPIKeyChange(apiKey) }

            if case .connected(let models) = connectionState, !models.isEmpty {
                Picker("Available models", selection: Binding(
                    get: { models.contains(apiModel) ? apiModel : "" },
                    set: { selected in
                        guard !selected.isEmpty else { return }
                        apiModel = selected
                        onModelChange(selected)
                    }
                )) {
                    if !models.contains(apiModel) {
                        Text("Custom (\(apiModel))").tag("")
                    }
                    ForEach(models, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
            }

            TextField(
                "Model name",
                text: $apiModel,
                prompt: Text(AISettings.defaultAPIModel(for: providerKind))
            )
            .onChange(of: apiModel) { onModelChange(apiModel) }

            Text("The API key is stored in the macOS Keychain.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
