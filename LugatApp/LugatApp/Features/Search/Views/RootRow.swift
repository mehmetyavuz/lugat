import SwiftUI

/// One dictionary form of a typed inflection, set like a printed dictionary's
/// cross-reference: a cherry "bk." (bakınız), then the headword with the
/// letters it shares with the typed word in black ("ren" in "renk" for
/// "renginden"). Same metrics as a suggestion row.
struct RootRow: View {
    let root: String
    /// The word as typed, e.g. "kitaplarımızdan".
    let typed: String
    /// True when there are several possible roots.
    let isOneOfSeveral: Bool
    let open: (String) -> Void

    var body: some View {
        Button { open(root) } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("bk.")
                    .font(.lugat(.textItalic, 16, relativeTo: .callout))
                    .foregroundStyle(Color.cherry)
                    .accessibilityHidden(true)
                highlighted
                Spacer(minLength: DesignTokens.Spacing.sm)
            }
            .padding(.top, DesignTokens.Spacing.md)
            .frame(minHeight: 50, alignment: .bottom)
        }
        .buttonStyle(.row)
        .leaderBelow()
        .selectionMark(for: root)
        .accessibilityLabel(
            "\(root). “\(typed)” kelimesinin \(isOneOfSeveral ? "olası " : "")sözlük biçimi."
        )
        .accessibilityHint("Maddeyi açar.")
    }

    private var highlighted: Text {
        let split = root.index(root.startIndex, offsetBy: Self.sharedLength(root, typed))
        let shared = Text(root[..<split])
            .font(.lugat(.displayBlack, 24, relativeTo: .title2))
            .foregroundStyle(Color.ink)
        let rest = Text(root[split...])
            .font(.suggestion)
            .foregroundStyle(Color.lead)
        return Text("\(shared)\(rest)")
    }

    /// How many leading letters `root` shares with `typed`, compared
    /// Turkish-folded (folding keeps every letter, so counts line up).
    nonisolated static func sharedLength(_ root: String, _ typed: String) -> Int {
        zip(TurkishText.fold(root), TurkishText.fold(typed)).prefix { $0 == $1 }.count
    }
}

#Preview {
    VStack(spacing: 0) {
        RootRow(root: "kitap", typed: "kitaplarımızdan", isOneOfSeveral: false) { _ in }
        RootRow(root: "renk", typed: "renginden", isOneOfSeveral: false) { _ in }
        RootRow(root: "gitmek", typed: "gidiyorum", isOneOfSeveral: false) { _ in }
    }
    .padding()
    .screenCanvas()
}
