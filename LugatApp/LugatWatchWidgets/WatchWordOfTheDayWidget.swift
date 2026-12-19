import SwiftUI
import WidgetKit

/// "Günün Kelimesi" as watch complications (circular, corner, rectangular,
/// inline) and in the Smart Stack, which shows the rectangular one.
struct WatchWordOfTheDayWidget: Widget {
    static let kind = "WatchWordOfTheDay"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: WordOfTheDayProvider()) { entry in
            WatchComplicationView(entry: entry)
        }
        .configurationDisplayName("Günün Kelimesi")
        .description("Her gün yeni bir kelime ve anlamı.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryCorner, .accessoryInline])
    }
}

#Preview(as: .accessoryRectangular) {
    WatchWordOfTheDayWidget()
} timeline: {
    WordEntry(date: .now, word: .sample)
}

#Preview(as: .accessoryCircular) {
    WatchWordOfTheDayWidget()
} timeline: {
    WordEntry(date: .now, word: .sample)
}
