import SwiftUI

/// A quiet full-page message (not found, error) set like a printed note.
struct PageMessage: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            Text(title)
                .font(.lugat(.displayBold, 28, relativeTo: .title))
                .foregroundStyle(Color.ink)
            Text(message)
                .font(.lugat(.text, 17))
                .foregroundStyle(Color.lead)
            OrnamentDivider().padding(.top, DesignTokens.Spacing.sm)
        }
        .padding(DesignTokens.Spacing.page)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
