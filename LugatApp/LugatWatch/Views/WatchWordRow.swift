import SwiftUI

/// A 40 pt row that opens a word, separated by a dotted leader.
struct WatchWordRow: View {
    let word: String

    var body: some View {
        NavigationLink(value: WatchRoute.entry(word)) {
            Text(word)
                .font(.watchSerif(17, weight: .textSemibold))
                .foregroundStyle(WatchPalette.ink)
                .lineLimit(2)
                .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { DottedRule(color: WatchPalette.leader) }
    }
}
