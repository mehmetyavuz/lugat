import SwiftUI

/// The search line: a magnifier, a serif field and a microphone over an ink
/// underline that turns cherry while editing or listening. No inner clear (x)
/// button: the "Vazgeç" button beside the field already clears the query.
/// While listening, a ruler-like level meter runs under the underline.
struct SearchField: View {
    @Binding var text: String
    var focus: FocusState<Bool>.Binding
    var voicePhase: VoiceSearchModel.Phase = .idle
    var voiceLevel: Float = 0
    var onMicrophone: () -> Void = {}

    private var isListening: Bool { voicePhase == .listening || voicePhase == .preparing }
    private var isVoiceActive: Bool { voicePhase != .idle }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            fieldRow
            if voicePhase == .listening || voicePhase == .finishing {
                VoiceLevelMeter(level: voicePhase == .listening ? voiceLevel : 0)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: voicePhase == .listening || voicePhase == .finishing)
    }

    private var fieldRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.ink)
                .accessibilityHidden(true)

            TextField(
                "Kelime ara",
                text: $text,
                prompt: Text(isListening ? "Dinliyorum…" : "Kelime ara…")
                    .font(.lugat(.textItalic, 20, relativeTo: .title3))
                    .foregroundStyle(Color.lead)
            )
            // A field keeps the font it started editing with, so the typed text
            // has one fixed upright face; the italic lives only in the prompt.
            .font(.lugat(.textSemibold, 21, relativeTo: .title3))
            .foregroundStyle(Color.ink)
            .tint(.cherry)
            .focused(focus)
            .submitLabel(.search)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .accessibilityIdentifier("searchField")

            microphone
        }
        .padding(.leading, 2)
        .frame(minHeight: DesignTokens.minTapHeight)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(focus.wrappedValue || !text.isEmpty || isVoiceActive ? Color.cherry : Color.ink)
                .frame(height: 2)
                .accessibilityHidden(true)
        }
    }

    private var microphone: some View {
        Button(action: onMicrophone) {
            Image(systemName: isVoiceActive ? "mic.fill" : "mic")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(voiceColor)
                .frame(width: DesignTokens.minTapHeight, height: DesignTokens.minTapHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(voicePhase == .finishing)
        .accessibilityLabel(isListening ? "Dinlemeyi bitir" : "Sesli arama")
        .accessibilityValue(isListening ? "Dinliyor" : "")
        .accessibilityHint(isListening ? "" : "Bir kelime söylemek için çift dokunun.")
        .accessibilityIdentifier("voiceSearchButton")
    }

    private var voiceColor: Color {
        switch voicePhase {
        case .idle: .ink
        case .preparing, .listening: .cherry
        case .finishing: .lead
        }
    }
}
