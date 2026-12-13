import SwiftUI

struct GeminiSettingsView: View {
    private enum Action { case connect, test }

    @Environment(GeminiSettings.self) private var gemini
    @Environment(\.dismiss) private var dismiss
    @State private var key = ""
    @State private var error: String?
    @State private var connected = false
    @State private var action: Action?
    @FocusState private var enteringKey: Bool

    var body: some View {
        Sheet {
            PageHeading(title: "Gemini", detail: "Connect a Google AI Studio API key for general fitness questions.")
            Card {
                Text("General questions are sent to Google. Google may use free-tier prompts to improve its products. Keep personal and medical details out of Gemini questions.")
                    .font(.subheadline).foregroundStyle(muted)
                Link("Get a Google AI Studio key", destination: URL(string: "https://aistudio.google.com/apikey")!)
                    .font(.subheadline.weight(.semibold))
                SecureField(gemini.isConfigured ? "Replace API key" : "API key", text: $key)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($enteringKey)
                    .disabled(action != nil)
                    .padding(13)
                    .background(.white.opacity(0.06), in: .rect(cornerRadius: 12))
                Text("Testing sends a short sample request to Google.")
                    .font(.footnote).foregroundStyle(muted)
                if let error { Text(error).font(.footnote).foregroundStyle(lavender) }
                if connected {
                    Label("Gemini connection verified", systemImage: "checkmark.circle")
                        .font(.footnote.weight(.semibold)).foregroundStyle(lavender)
                }
            }
            Button {
                start(.connect)
            } label: {
                if action == .connect { ProgressView().tint(.black).accessibilityLabel("Testing API key") }
                else { Text(gemini.isConfigured ? "Test and update key" : "Test and connect") }
            }
            .buttonStyle(PrimaryButton())
            .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || action != nil)
            .opacity(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
            if gemini.isConfigured {
                Button {
                    start(.test)
                } label: {
                    if action == .test { ProgressView("Testing saved key…") }
                    else { Text("Test saved connection") }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .disabled(action != nil)
                Button("Remove API key", role: .destructive) {
                    do { try gemini.removeKey(); dismiss() }
                    catch { self.error = error.localizedDescription }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .disabled(action != nil)
            }
        }
        .onChange(of: key) {
            error = nil
            connected = false
        }
        .task(id: action) {
            guard let action else { return }
            defer { self.action = nil }

            do {
                switch action {
                case .connect:
                    try await gemini.connect(key)
                    dismiss()
                case .test:
                    try await gemini.testConnection()
                    try Task.checkCancellation()
                    connected = true
                }
            } catch is CancellationError {
                return
            } catch {
                self.error = (error as? GeminiError ?? .unavailable).localizedDescription
            }
        }
    }

    private func start(_ action: Action) {
        enteringKey = false
        error = nil
        connected = false
        self.action = action
    }
}
