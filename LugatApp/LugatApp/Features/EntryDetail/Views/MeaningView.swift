import SwiftUI

/// One numbered meaning: property chips, the definition, and its examples in
/// italics with the author's name.
struct MeaningView: View {
    let number: Int
    let meaning: MeaningDetail

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.tint)
                .frame(minWidth: 24, minHeight: 24)
                .background(.tint.opacity(0.12), in: Circle())
                .accessibilityLabel("\(number).")

            VStack(alignment: .leading, spacing: 6) {
                if !meaning.properties.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(meaning.properties) { property in
                            TagChip(property.shortName, accessibilityText: property.fullName)
                        }
                    }
                }

                Text(meaning.meaning.text)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(meaning.examples) { example in
                    exampleView(example)
                }
            }
        }
    }

    @ViewBuilder
    private func exampleView(_ example: ExampleDetail) -> some View {
        if let text = example.example.text, !text.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                Text("“\(text)”")
                    .font(.callout)
                    .italic()
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let author = example.author {
                    Text("— \(author.fullName)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.leading, 10)
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(.tint.opacity(0.35))
                    .frame(width: 2)
                    .accessibilityHidden(true)
            }
            .padding(.top, 2)
            .accessibilityElement(children: .combine)
        }
    }
}

// Meaning/Example already carry stable ids from the database; expose them to
// ForEach without per-call closures.
extension Property: Identifiable {}
extension ExampleDetail: Identifiable {
    var id: Int64 { example.id }
}
