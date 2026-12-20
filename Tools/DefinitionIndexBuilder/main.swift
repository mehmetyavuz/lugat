// Reads definitions as ASCII-mode records ("id \u{1F} text \u{1E}") on stdin,
// writes "id \u{1F} terms \u{1E}" on stdout, where terms are the definition's
// words reduced to headword roots by the app's own `DefinitionTerms`.
// Run by build-definitions-index.sh; argument: path to autocomplete.json.
import Foundation

let wordsURL = URL(fileURLWithPath: CommandLine.arguments[1])
let words = try JSONDecoder().decode([String].self, from: Data(contentsOf: wordsURL))
let terms = DefinitionTerms(finder: RootFinder(index: AutocompleteIndex(words: words)))

let input = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)
var cache: [String: [String]] = [:]
var output = ""
output.reserveCapacity(input.utf8.count)
for record in input.split(separator: "\u{1E}") {
    let fields = record.split(separator: "\u{1F}", maxSplits: 1, omittingEmptySubsequences: false)
    guard fields.count == 2 else { continue }
    var found: [String] = []
    for word in DefinitionTerms.words(in: String(fields[1])) {
        if let known = cache[word] { found += known; continue }
        let result = terms.terms(in: word)
        cache[word] = result
        found += result
    }
    output += "\(fields[0])\u{1F}\(found.joined(separator: " "))\u{1E}"
}
FileHandle.standardOutput.write(Data(output.utf8))
