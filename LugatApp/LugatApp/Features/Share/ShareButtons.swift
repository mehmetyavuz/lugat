import SwiftUI

/// The page foot's share pair: "KARTI PAYLAŞ" shares the card image,
/// "METNİ PAYLAŞ" the plain text. They're shared apart on purpose: with
/// both in one payload, image-only targets (Stories) may not be offered.
struct ShareButtons: View {
    let card: ShareCard?
    let text: String

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            if let card {
                ShareButton(items: { ShareCardRenderer.items(for: card) }) {
                    Text("KARTI PAYLAŞ")
                }
                .buttonStyle(.ink)
                .accessibilityHint("Kelimeyi sözlük kartı görseli olarak paylaşır.")
            }
            ShareButton(text: text) {
                Text("METNİ PAYLAŞ")
            }
            .buttonStyle(.outline)
        }
        .frame(maxWidth: .infinity)
    }
}
