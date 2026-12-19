import SwiftUI

/// "GÜNÜN KELİMESİ" in cherry over a double rule, as on the app's card.
struct WidgetLabel: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("GÜNÜN KELİMESİ")
                .font(.lugat(.textSemibold, 10, relativeTo: .caption2))
                .tracking(1.6)
                .foregroundStyle(Color.cherry)
                .lineLimit(1)
            DoubleRule()
        }
    }
}
