import SwiftUI

/// Search: the field opens the system text input (keyboard or Scribble);
/// matching words are listed under it. Voice search is marked for the next
/// version until Turkish dictation is tried on a real watch.
struct WatchSearchView: View {
    @Environment(WatchModel.self) private var model
    @State private var query = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                TextField("Ara", text: $query)
                    .font(.watchSerif(16, weight: .textSemibold))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                if query.isEmpty {
                    voiceRow
                    Text("Yazdıkça öneriler listelenir.")
                        .font(.watchSerif(13, weight: .textItalic, relativeTo: .footnote))
                        .foregroundStyle(WatchPalette.lead)
                } else if let index = model.autocomplete {
                    let words = index.suggestions(for: query)
                    if words.isEmpty {
                        Text("Sonuç yok.")
                            .font(.watchSerif(14, weight: .textItalic))
                            .foregroundStyle(WatchPalette.lead)
                    }
                    ForEach(words, id: \.self) { word in
                        WatchWordRow(word: word)
                    }
                } else {
                    ProgressView().frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 4)
        }
        .navigationTitle("Ara")
        .task { await model.loadAutocomplete() }
    }

    private var voiceRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "mic")
            Text("Sesle ara")
            Spacer(minLength: 4)
            Text("SONRAKİ SÜRÜM")
                .font(.watchSerif(8, weight: .textSemibold, relativeTo: .caption2))
                .tracking(1)
        }
        .font(.watchSerif(15, weight: .textSemibold))
        .foregroundStyle(WatchPalette.lead.opacity(0.7))
        .frame(minHeight: 40)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Sesle arama, sonraki sürümde")
    }
}
