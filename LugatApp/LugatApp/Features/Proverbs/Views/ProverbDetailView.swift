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
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Atasözü ve deyim".uppercased())
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(proverb.text)
                            .font(.title.bold())
                    }

                    if entry.meanings.isEmpty {
                        Text("Bu atasözü için anlam bulunmuyor.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    } else {
                        VStack(alignment: .leading, spacing: 16) {
                            ForEach(Array(entry.meanings.enumerated()), id: \.element.meaning.id) { index, meaning in
                                MeaningView(number: index + 1, meaning: meaning)
                            }
                        }
                    }

                    ShareLink(item: model.shareText(for: proverb)) {
                        Label("Paylaş", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(.tint, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .padding(.top, 8)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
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
