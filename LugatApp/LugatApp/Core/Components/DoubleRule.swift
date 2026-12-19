import SwiftUI

/// The double rule under a running head: two hairlines one point apart,
/// like the CSS `3px double` border on the design boards.
struct DoubleRule: View {
    var color: Color = .ink

    var body: some View {
        VStack(spacing: 1) {
            Rectangle().fill(color).frame(height: 1)
            Rectangle().fill(color).frame(height: 1)
        }
        .accessibilityHidden(true)
    }
}
