import SwiftUI

/// A solid hairline rule.
struct HairlineRule: View {
    var color: Color = .ink
    var weight: CGFloat = 1

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: weight)
            .accessibilityHidden(true)
    }
}
