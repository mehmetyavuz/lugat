import SwiftUI

/// The search line: a magnifier and a serif field over an ink underline that
/// turns cherry while editing, with a clear button once there is text.
struct SearchField: View {
    @Binding var text: String
    var focus: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.ink)
                .accessibilityHidden(true)

            TextField(
                "Kelime ara",
                text: $text,
                prompt: Text("Kelime ara…")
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

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.ink)
                        .frame(width: 36, height: 36)
                        .contentShape(.rect)
                }
                .accessibilityLabel("Aramayı temizle")
            }
        }
        .padding(.horizontal, 2)
        .frame(minHeight: DesignTokens.minTapHeight)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(focus.wrappedValue || !text.isEmpty ? Color.cherry : Color.ink)
                .frame(height: 2)
                .accessibilityHidden(true)
        }
    }
}
