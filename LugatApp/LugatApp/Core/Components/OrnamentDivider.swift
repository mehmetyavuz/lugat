import SwiftUI

/// A section break: rule — dot, cherry diamond, dot — rule.
struct OrnamentDivider: View {
    var body: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            HairlineRule()
            ornament
            HairlineRule()
        }
        .accessibilityHidden(true)
    }

    private var ornament: some View {
        HStack(spacing: 7) {
            Circle().fill(Color.ink).frame(width: 4, height: 4)
            Rectangle()
                .fill(Color.cherry)
                .frame(width: 7, height: 7)
                .rotationEffect(.degrees(45))
                .frame(width: 10, height: 10)
            Circle().fill(Color.ink).frame(width: 4, height: 4)
        }
    }
}

#Preview {
    OrnamentDivider().padding().screenCanvas()
}
