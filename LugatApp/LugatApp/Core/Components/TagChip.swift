import SwiftUI

/// A small capsule label used for grammatical property tags.
struct TagChip: View {
    let text: String
    var accessibilityText: String?

    init(_ text: String, accessibilityText: String? = nil) {
        self.text = text
        self.accessibilityText = accessibilityText
    }

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(.tint.opacity(0.12), in: Capsule())
            .accessibilityLabel(accessibilityText ?? text)
    }
}

#Preview {
    HStack {
        TagChip("a.", accessibilityText: "isim")
        TagChip("huk.", accessibilityText: "hukuk")
    }
    .padding()
}
