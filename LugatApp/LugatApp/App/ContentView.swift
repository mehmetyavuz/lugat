import SwiftUI

struct ContentView: View {
    private enum Status {
        case loading
        case ready(entryCount: Int)
        case failed(String)
    }

    @State private var status: Status = .loading

    var body: some View {
        VStack(spacing: 12) {
            Text("Lügat")
                .font(.largeTitle.bold())
            switch status {
            case .loading:
                ProgressView()
            case .ready(let entryCount):
                Label(
                    "Sözlük hazır — \(entryCount.formatted(.number.locale(Locale(identifier: "tr_TR")))) madde",
                    systemImage: "checkmark.circle.fill"
                )
                .foregroundStyle(.green)
            case .failed(let message):
                Label(message, systemImage: "xmark.circle.fill")
                    .foregroundStyle(.red)
            }
        }
        .task {
            do {
                let repository = try DictionaryRepository.bundled()
                status = .ready(entryCount: try await repository.entryCount())
            } catch {
                status = .failed("Sözlük açılamadı: \(error.localizedDescription)")
            }
        }
    }
}

#Preview {
    ContentView()
}
