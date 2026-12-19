import SwiftUI
import WidgetKit

/// The app's mark at complication size: a serif L with the cherry
/// thumb-index notch (a half disc) beside it, as on the app icon.
struct WatchLetterMark: View {
    var size: CGFloat = 22

    var body: some View {
        HStack(alignment: .center, spacing: 1) {
            Text("L")
                .font(.watchSerif(size, weight: .textSemibold, relativeTo: .title3))
            Circle()
                .trim(from: 0.25, to: 0.75)
                .fill(WatchPalette.cherry)
                .frame(width: size * 0.36, height: size * 0.36)
                .offset(x: size * 0.18)
                .widgetAccentable()
        }
        .accessibilityLabel("Lügat")
    }
}
