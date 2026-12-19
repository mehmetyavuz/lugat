import SwiftUI

/// The running head of the home screen: "Lügat" and "TÜRKÇE SÖZLÜK" over a
/// double rule.
struct AppTitleHeader: View {
    var body: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text("Lügat")
                    .font(.appTitle)
                    .foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("TÜRKÇE SÖZLÜK")
                    .smallCapsLabel()
            }
            DoubleRule()
        }
    }
}

#Preview {
    AppTitleHeader().padding().screenCanvas()
}
