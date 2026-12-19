import SwiftUI

extension View {
    /// Fills the screen behind content with the paper canvas.
    func screenCanvas() -> some View {
        background(Color.canvas.ignoresSafeArea())
    }

    /// A dotted leader along the bottom edge, as between rows of a printed index.
    func leaderBelow() -> some View {
        overlay(alignment: .bottom) {
            DottedRule()
                .frame(height: 1)
                .accessibilityHidden(true)
        }
    }
}

extension Text {
    /// The tracked, uppercase small label used for section names
    /// ("GÜNÜN KELİMESİ", "FAVORİLER"). Pass the text already in Turkish
    /// uppercase (see `TurkishText.upper`), because `textCase` would use the
    /// app locale and turn "i" into a dotless "I".
    func smallCapsLabel(_ color: Color = .lead) -> some View {
        font(.label)
            .tracking(1.8)
            .foregroundStyle(color)
    }
}
