import SwiftUI

/// StandBy and CarPlay: no paper. System type and colors so it reads at a
/// glance from a distance; only the label keeps the brand accent.
struct WordOfTheDayPlainView: View {
    let word: DailyWord

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Günün Kelimesi")
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(Color.cherry)
            Text(word.word)
                .font(.system(.largeTitle, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if let meaning = word.meaning {
                Text(meaning)
                    .font(.system(.body))
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
