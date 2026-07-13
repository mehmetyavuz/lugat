import SwiftUI

struct ContentView: View {
    private var isDatabaseBundled: Bool {
        Bundle.main.url(forResource: "gts", withExtension: "sqlite3") != nil
    }

    var body: some View {
        VStack(spacing: 12) {
            Text("Lügat")
                .font(.largeTitle.bold())
            Label(
                isDatabaseBundled ? "Sözlük hazır" : "Sözlük bulunamadı",
                systemImage: isDatabaseBundled ? "checkmark.circle.fill" : "xmark.circle.fill"
            )
            .foregroundStyle(isDatabaseBundled ? .green : .red)
        }
    }
}

#Preview {
    ContentView()
}
