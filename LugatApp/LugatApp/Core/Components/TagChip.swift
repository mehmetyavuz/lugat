import SwiftUI

/// A grammatical tag ("isim", "mecaz"): italic, boxed with a hairline, nearly
/// square corners. Figurative-sense tags are drawn in the accent color.
struct TagChip: View {
    let text: String
    var accessibilityText: String?
    var emphasized = false

    init(_ text: String, accessibilityText: String? = nil, emphasized: Bool = false) {
        self.text = text
        self.accessibilityText = accessibilityText
        self.emphasized = emphasized
    }

    var body: some View {
        let color: Color = emphasized ? .cherry : .ink
        Text(text)
            .font(.lugat(.textItalic, 14, relativeTo: .footnote))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 1)
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.chip)
                    .strokeBorder(color, lineWidth: 1)
            )
            .accessibilityLabel(accessibilityText ?? text)
    }
}

#Preview {
    HStack {
        TagChip("isim")
        TagChip("mecaz", emphasized: true)
    }
    .padding()
    .screenCanvas()
}
