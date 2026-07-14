import SwiftUI

/// The "word of the day" card shown under the search bar on the idle screen.
struct WordOfTheDayCard: View {
    let word: DailyWord

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Label("GÜNÜN KELİMESİ", systemImage: "sparkles")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tint)

            Text(word.word)
                .font(.headword(.title))
                .foregroundStyle(.primary)

            if let meaning = word.meaning, !meaning.isEmpty {
                Text(meaning)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignTokens.Spacing.xl)
        .background(
            .tint.opacity(0.10),
            in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.card, style: .continuous)
                .strokeBorder(.tint.opacity(0.25), lineWidth: 1)
        )
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    WordOfTheDayCard(word: .placeholder)
        .padding()
}
