import Foundation
import Observation

/// Loads a proverb's own entry (its meaning, examples, and authors).
///
/// A proverb is itself a `madde` row, so it is fetched by its `madde_id` — this
/// resolves the exact proverb even when several proverbs share the same text.
@MainActor
@Observable
final class ProverbViewModel {
    enum Phase {
        case loading
        case loaded(EntryDetail)
        case notFound
        case failed(String)
    }

    private(set) var phase: Phase = .loading

    func load(id: Int64, repository: DictionaryRepository?) async {
        guard let repository else {
            phase = .failed("Sözlük yüklenmedi.")
            return
        }
        phase = .loading
        do {
            if let entry = try await repository.proverbEntry(id: id) {
                phase = .loaded(entry)
            } else {
                phase = .notFound
            }
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    /// Plain-text rendering of the proverb for the system share sheet.
    func shareText(for proverb: Proverb) -> String {
        guard case .loaded(let entry) = phase else { return proverb.text }
        var lines = [proverb.text]
        for meaning in entry.meanings {
            lines.append(meaning.meaning.text)
        }
        return lines.joined(separator: "\n")
    }
}
