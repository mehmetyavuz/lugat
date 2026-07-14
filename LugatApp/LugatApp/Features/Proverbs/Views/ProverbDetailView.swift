import SwiftUI

/// Detail for a single proverb or idiom: its text, meaning(s) with examples and
/// authors (reusing `MeaningView`), and a prominent share button.
struct ProverbDetailView: View {
    let proverb: Proverb

    @Environment(\.dictionaryRepository) private var repository
    @State private var model = ProverbViewModel()

    var body: some View {
        content
            .navigationTitle(proverb.text)
            .navigationBarTitleDisplayMode(.inline)
            .task(id: proverb.id) {
                await model.load(id: proverb.id, repository: repository)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let entry):
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                            Text("Atasözü ve deyim".uppercased())
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tint)
                            Text(proverb.text)
                                .font(.headword(.title))
                                .accessibilityAddTraits(.isHeader)
                        }

                        if entry.meanings.isEmpty {
                            Text("Bu atasözü için anlam bulunmuyor.")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        } else {
                            VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                                ForEach(Array(entry.meanings.enumerated()), id: \.element.meaning.id) { index, meaning in
                                    MeaningView(number: index + 1, meaning: meaning)
                                }
                            }
                        }
                    }
                    .cardSurface()

                    ShareLink(item: model.shareText(for: proverb)) {
                        Label("Paylaş", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(
                                LinearGradient(
                                    colors: [.accentColor, .accentColor.opacity(0.82)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: RoundedRectangle(cornerRadius: DesignTokens.Radius.button, style: .continuous)
                            )
                            .foregroundStyle(.white)
                    }
                }
                .padding(DesignTokens.Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .screenCanvas()
            .scrollContentBackground(.hidden)
        case .notFound:
            ContentUnavailableView(
                "Kayıt bulunamadı",
                systemImage: "questionmark.circle",
                description: Text("“\(proverb.text)” için sözlükte kayıt yok.")
            )
        case .failed(let message):
            ContentUnavailableView(
                "Hata",
                systemImage: "exclamationmark.triangle",
                description: Text(message)
            )
        }
    }
}
