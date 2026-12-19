import SwiftUI

/// A section head: a tracked uppercase label over a hairline, with an optional
/// trailing control (e.g. "Temizle").
struct SectionHead<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(TurkishText.upper(title))
                .smallCapsLabel(.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: DesignTokens.Spacing.sm)
            trailing
        }
        .frame(minHeight: 32)
        .overlay(alignment: .bottom) { HairlineRule() }
    }
}

extension SectionHead where Trailing == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}
