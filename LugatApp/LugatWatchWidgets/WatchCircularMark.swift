import SwiftUI
import WidgetKit

/// Circular: the mark over today's short date ("CMT 19").
struct WatchCircularMark: View {
    let date: Date

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                WatchLetterMark(size: 21)
                Text(DayStamp.short(date))
                    .font(.system(size: 9, weight: .semibold))
                    .opacity(0.6)
            }
        }
    }
}
