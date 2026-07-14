import Foundation
import Observation

/// Loads and holds the full graph for a headword (all homographs) for the
/// detail screen.
@MainActor
@Observable
final class EntryViewModel {
    enum Phase {
        case loading
        case loaded([EntryDetail])
        case notFound
        case failed(String)
    }

    private(set) var phase: Phase = .loading

    /// Loads every entry for `headword`. An empty result is `.notFound`; an
    /// entry with no meanings (a handful of proverbs) still loads normally.
    func load(headword: String, repository: DictionaryRepository?) async {
        guard let repository else {
            phase = .failed("Sözlük yüklenmedi.")
            return
        }
        phase = .loading
        do {
            let entries = try await repository.entries(matching: headword)
            phase = entries.isEmpty ? .notFound : .loaded(entries)
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    /// Plain-text rendering of the loaded entry for the system share sheet.
    func shareText(for headword: String) -> String {
        guard case .loaded(let entries) = phase else { return headword }
        var lines = [headword]
        for entry in entries {
            for (index, meaning) in entry.meanings.enumerated() {
                lines.append("\(index + 1). \(meaning.meaning.text)")
            }
        }
        return lines.joined(separator: "\n")
    }
}
