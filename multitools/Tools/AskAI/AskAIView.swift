import SwiftUI

struct ChatMessageItem: Identifiable, Equatable {
    let id = UUID()
    let isUser: Bool
    var text: String
}

private enum AskAIDesign {
    static let messageSpacing: CGFloat = 14
    static let bubbleCornerRadius: CGFloat = 14
    static let bubbleHorizontalPadding: CGFloat = 13
    static let bubbleVerticalPadding: CGFloat = 9
    static let bubbleInset: CGFloat = 36

    static let badgeSize: CGFloat = 24
    static let badgeIconSize: CGFloat = 11

    static let userBubbleGradient = LinearGradient(
        colors: [Color.accentColor, Color.accentColor.opacity(0.84)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let bottomAnchor = "conversation-bottom"

    static let messageTransition: AnyTransition = .asymmetric(
        insertion: .opacity.combined(with: .move(edge: .bottom)),
        removal: .opacity
    )
}

struct AskAIView: View {
    let explain: (String) -> AsyncThrowingStream<String, Error>

    @State private var messages: [ChatMessageItem] = [
        ChatMessageItem(
            isUser: false,
            text: "Hi! I'm your built-in AI assistant. Ask anything — explain code or draft some text."
        )
    ]
    @State private var inputText = ""
    @State private var isAwaitingFirstToken = false
    @State private var request = StreamTaskController()

    private var hasConversation: Bool {
        messages.count > 1
    }

    var body: some View {
        VStack(spacing: 0) {
            conversation

            Divider()
                .opacity(0.55)

            VStack(spacing: 8) {
                if hasConversation {
                    HStack {
                        Spacer(minLength: 0)

                        Button {
                            clearConversation()
                        } label: {
                            Label("Clear chat", systemImage: "trash")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(PanelTokens.hoverFill))
                        }
                        .buttonStyle(InteractiveButtonStyle(hoverScale: 1.03, pressedScale: 0.94))
                        .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    }
                }

                TextInputSection(
                    text: $inputText,
                    placeholder: "Ask anything...",
                    isLoading: request.isRunning,
                    submitHelp: "Send (Enter)",
                    onCancel: { request.cancel() },
                    onSubmit: { sendMessage() }
                )
            }
            .padding(.horizontal, PanelTokens.contentPadding)
            .padding(.vertical, PanelTokens.sectionSpacing)
        }
        .frame(minWidth: PanelTokens.minWidth, maxWidth: .infinity, maxHeight: .infinity)
        .background(WindowBackdrop().ignoresSafeArea())
        .animation(FeedbackTokens.resultAnimation, value: messages.count)
        .animation(FeedbackTokens.resultAnimation, value: isAwaitingFirstToken)
        .onDisappear {
            request.cancel()
        }
    }

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: AskAIDesign.messageSpacing) {
                    ForEach(messages) { message in
                        messageRow(message)
                            .id(message.id)
                            .transition(AskAIDesign.messageTransition)
                    }

                    if isAwaitingFirstToken {
                        typingIndicator
                    }

                    Color.clear
                        .frame(height: 1)
                        .id(AskAIDesign.bottomAnchor)
                }
                .padding(.horizontal, PanelTokens.contentPadding)
                .padding(.vertical, AskAIDesign.messageSpacing)
            }
            .onChange(of: messages.count) { scrollToBottom(proxy) }
            .onChange(of: messages.last?.text) { scrollToBottom(proxy, animated: false) }
            .onChange(of: isAwaitingFirstToken) { scrollToBottom(proxy) }
            .onAppear { scrollToBottom(proxy, animated: false) }
        }
    }

    private func messageRow(_ message: ChatMessageItem) -> some View {
        HStack(alignment: .top, spacing: 10) {
            if message.isUser {
                Spacer(minLength: AskAIDesign.bubbleInset)

                Text(message.text)
                    .font(.system(size: PanelTokens.bodyFontSize))
                    .lineSpacing(2)
                    .foregroundStyle(.white)
                    .padding(.horizontal, AskAIDesign.bubbleHorizontalPadding)
                    .padding(.vertical, AskAIDesign.bubbleVerticalPadding)
                    .background(
                        AskAIDesign.userBubbleGradient,
                        in: RoundedRectangle(cornerRadius: AskAIDesign.bubbleCornerRadius, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: AskAIDesign.bubbleCornerRadius, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.75)
                    }
                    .shadow(color: Color.accentColor.opacity(0.20), radius: 6, y: 2)
                    .textSelection(.enabled)
            } else {
                Image(systemName: "sparkles")
                    .font(.system(size: AskAIDesign.badgeIconSize, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: AskAIDesign.badgeSize, height: AskAIDesign.badgeSize)
                    .background(
                        Circle()
                            .fill(Color.accentColor.opacity(0.14))
                    )
                    .padding(.top, 2)

                Text(message.text)
                    .font(.system(size: PanelTokens.bodyFontSize))
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)

                CopyButton(text: message.text, help: "Copy message")

                Spacer(minLength: AskAIDesign.bubbleInset * 0.4)
            }
        }
    }

    private var typingIndicator: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)

            Text("Thinking…")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
        .padding(.leading, AskAIDesign.badgeSize + 10)
        .transition(.opacity)
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy, animated: Bool = true) {
        guard animated else {
            proxy.scrollTo(AskAIDesign.bottomAnchor, anchor: .bottom)
            return
        }

        withAnimation(FeedbackTokens.resultAnimation) {
            proxy.scrollTo(AskAIDesign.bottomAnchor, anchor: .bottom)
        }
    }

    private func clearConversation() {
        request.cancel()
        isAwaitingFirstToken = false
        withAnimation(FeedbackTokens.resultAnimation) {
            messages.removeLast(messages.count - 1)
        }
    }

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !request.isRunning else { return }

        messages.append(ChatMessageItem(isUser: true, text: text))
        inputText = ""
        isAwaitingFirstToken = true

        request.run {
            defer { isAwaitingFirstToken = false }

            var assistantIndex: Int?
            do {
                for try await chunk in explain(text) {
                    if let index = assistantIndex {
                        messages[index].text += chunk
                    } else {
                        isAwaitingFirstToken = false
                        messages.append(ChatMessageItem(isUser: false, text: chunk))
                        assistantIndex = messages.count - 1
                    }
                }
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                isAwaitingFirstToken = false
                messages.append(ChatMessageItem(isUser: false, text: "Error: \(error.localizedDescription)"))
            }
        }
    }
}
