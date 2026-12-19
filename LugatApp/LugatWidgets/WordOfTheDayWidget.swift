import SwiftUI
import WidgetKit

/// "Günün Kelimesi" on the Home Screen, the Lock Screen, StandBy and the
/// CarPlay dashboard (iOS 26 shows small iPhone widgets there).
struct WordOfTheDayWidget: Widget {
    static let kind = "WordOfTheDay"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: WordOfTheDayProvider()) { entry in
            WordOfTheDayWidgetView(entry: entry)
        }
        .configurationDisplayName("Günün Kelimesi")
        .description("Her gün yeni bir kelime, anlamı ve örneğiyle.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

#Preview(as: .systemSmall) {
    WordOfTheDayWidget()
} timeline: {
    WordEntry(date: .now, word: .sample)
}

#Preview(as: .systemMedium) {
    WordOfTheDayWidget()
} timeline: {
    WordEntry(date: .now, word: .sample)
}

#Preview(as: .accessoryRectangular) {
    WordOfTheDayWidget()
} timeline: {
    WordEntry(date: .now, word: .sample)
}
