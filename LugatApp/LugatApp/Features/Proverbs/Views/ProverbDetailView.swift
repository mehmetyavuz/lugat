import SwiftUI

/// Detail for a single proverb or idiom: its text set as a title, its
/// meaning(s) with examples and authors (reusing `MeaningView`), and an ink
/// share button.
struct ProverbDetailView: View {
    let proverb: Proverb

    @Environment(\.dictionaryRepository) private var repository
    @State private var model = ProverbViewModel()

    var body: some View {
        content
            .screenCanvas()
            .navigationTitle(proverb.text)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1) }
            }
            .task(id: proverb.id) {
                await model.load(id: proverb.id, repository: repository)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView()
                .tint(.ink)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let entry):
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    DoubleRule()
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                        Text("ATASÖZÜ VE DEYİM").smallCapsLabel(.cherry)
                        Text(proverb.text)
                            .font(.lugat(.displayBlack, 34, relativeTo: .largeTitle))
                            .foregroundStyle(Color.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                    }

                    Group {
                        if entry.meanings.isEmpty {
                            Text("Bu atasözü için anlam bulunmuyor.")
                                .font(.lugat(.textItalic, 17))
                                .foregroundStyle(Color.lead)
                        } else {
                            VStack(alignment: .leading, spacing: 18) {
                                ForEach(Array(entry.meanings.enumerated()), id: \.element.meaning.id) { index, meaning in
                                    MeaningView(number: index + 1, meaning: meaning)
                                }
                            }
                        }
                    }
                    .padding(.top, 18)
                    .overlay(alignment: .top) { HairlineRule() }

                    OrnamentDivider()

                    ShareButtons(
                        card: ShareCard(proverb: proverb.text, entry: entry),
                        text: model.shareText(for: proverb)
                    )
                }
                .padding(.horizontal, DesignTokens.Spacing.page)
                .padding(.bottom, DesignTokens.Spacing.xxl)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .notFound:
            PageMessage(
                title: "Kayıt bulunamadı",
                message: "“\(proverb.text)” için sözlükte kayıt yok."
            )
        case .failed(let message):
            PageMessage(title: "Bir hata oluştu", message: message)
        }
    }
}
