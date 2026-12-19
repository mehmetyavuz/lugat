import SwiftUI

/// One numbered meaning: a cherry Playfair numeral in the margin, grammatical
/// tags, the definition, and its examples with their authors.
struct MeaningView: View {
    let number: Int
    let meaning: MeaningDetail

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text("\(number)")
                .font(.meaningNumber)
                .foregroundStyle(Color.cherry)
                .frame(minWidth: 30, alignment: .leading)
                .accessibilityLabel("\(number).")

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                if !meaning.properties.isEmpty {
                    FlowLayout(spacing: 6) {
                        ForEach(meaning.properties) { property in
                            TagChip(
                                property.fullName,
                                emphasized: Self.isFigurative(property)
                            )
                        }
                    }
                }

                Text(meaning.meaning.text)
                    .font(.definition)
                    .foregroundStyle(Color.ink)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(meaning.examples) { example in
                    if let text = example.example.text, !text.isEmpty {
                        ExampleQuote(text: text, author: example.author?.fullName)
                            .padding(.top, 2)
                            .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    /// Figurative and similar sense labels get the accent, as in print.
    private static func isFigurative(_ property: Property) -> Bool {
        ["mecaz", "argo", "şaka yollu", "alay yollu"].contains(property.fullName)
    }
}

// Meaning/Example already carry stable ids from the database; expose them to
// ForEach without per-call closures.
extension Property: Identifiable {}
extension ExampleDetail: Identifiable {
    var id: Int64 { example.id }
}
