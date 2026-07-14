import SwiftUI

/// Phase 2 stub for the entry detail screen. It performs a real repository
/// lookup so navigation is verified end to end, but renders the graph as plain
/// text. Phase 3 replaces this body with the designed reading experience.
struct EntryDetailView: View {
    let headword: String

    @Environment(\.dictionaryRepository) private var repository

    private enum LoadState {
        case loading
        case loaded([EntryDetail])
        case failed(String)
    }

    @State private var state: LoadState = .loading

    var body: some View {
        Group {
            switch state {
            case .loading:
                ProgressView()
            case .loaded(let entries) where entries.isEmpty:
                ContentUnavailableView(
                    "Kayıt bulunamadı",
                    systemImage: "questionmark.circle",
                    description: Text("“\(headword)” için sözlükte kayıt yok.")
                )
            case .loaded(let entries):
                List {
                    ForEach(Array(entries.enumerated()), id: \.offset) { _, entry in
                        entrySection(entry)
                    }
                }
            case .failed(let message):
                ContentUnavailableView(
                    "Hata",
                    systemImage: "exclamationmark.triangle",
                    description: Text(message)
                )
            }
        }
        .navigationTitle(headword)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: headword) { await load() }
    }

    @ViewBuilder
    private func entrySection(_ entry: EntryDetail) -> some View {
        Section(entry.entry.displayLanguage ?? entry.entry.word) {
            ForEach(Array(entry.meanings.enumerated()), id: \.offset) { index, meaning in
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(index + 1). \(meaning.meaning.text)")
                    ForEach(meaning.examples, id: \.example.id) { example in
                        if let text = example.example.text, !text.isEmpty {
                            Text("“\(text)”\(example.author.map { " — \($0.shortName)" } ?? "")")
                                .font(.callout)
                                .italic()
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            if !entry.proverbs.isEmpty {
                Text("\(entry.proverbs.count) atasözü/deyim")
                    .font(.footnote)
                    .foregroundStyle(.tint)
            }
        }
    }

    private func load() async {
        guard let repository else {
            state = .failed("Sözlük yüklenmedi.")
            return
        }
        state = .loading
        do {
            state = .loaded(try await repository.entries(matching: headword))
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
