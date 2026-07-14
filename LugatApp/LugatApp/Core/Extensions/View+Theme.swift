import SwiftUI

extension View {
    /// Wraps content in a raised card: padding, card background, continuous
    /// rounded corners, and a soft shadow.
    func cardSurface(padding: CGFloat = DesignTokens.Spacing.xl) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color.cardBackground,
                in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card, style: .continuous)
            )
            .shadow(color: .black.opacity(0.06), radius: 10, x: 0, y: 4)
    }

    /// Fills the screen behind content with the paper canvas.
    func screenCanvas() -> some View {
        background(Color.canvas.ignoresSafeArea())
    }
}
