import SwiftUI
import UIKit

/// Why voice search can't run (a permission is off, or Turkish dictation isn't
/// set up), shown between the search line and the page like `NoResultsView`.
/// The short notices ("nothing heard") are a single line instead; see
/// `VoiceSearchModel.Notice.line`.
struct VoiceNoticeView: View {
    let notice: VoiceSearchModel.Notice
    let dismiss: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            Text(notice.title)
                .font(.lugat(.displayBold, 22, relativeTo: .title2))
                .foregroundStyle(Color.ink)
            Text(notice.message)
                .font(.lugat(.text, 17))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: DesignTokens.Spacing.xl) {
                if notice.offersSettings {
                    Button(TurkishText.upper("Ayarları aç")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .buttonStyle(.outline)
                }
                Button("Tamam", action: dismiss)
                    .font(.lugat(.textItalic, 16, relativeTo: .callout))
                    .foregroundStyle(Color.cherry)
                    .buttonStyle(.plain)
                    .frame(minHeight: DesignTokens.minTapHeight)
            }
            .padding(.top, DesignTokens.Spacing.xs)
            OrnamentDivider().padding(.top, DesignTokens.Spacing.sm)
        }
        .padding(.horizontal, DesignTokens.Spacing.page)
        .padding(.top, DesignTokens.Spacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension VoiceSearchModel.Notice {
    /// The one-line notices, shown under the search line and gone after a few seconds.
    var line: String? {
        switch self {
        case .nothingHeard: "Bir şey duyamadım. Yeniden deneyin."
        case .couldNotStart: "Mikrofon açılamadı. Yeniden deneyin."
        case .microphoneDenied, .speechDenied, .onDeviceUnavailable: nil
        }
    }

    fileprivate var title: String {
        switch self {
        case .microphoneDenied: "Mikrofon kapalı"
        case .speechDenied: "Konuşma tanıma kapalı"
        case .onDeviceUnavailable: "Türkçe dikte kurulu değil"
        case .nothingHeard, .couldNotStart: ""
        }
    }

    fileprivate var message: String {
        switch self {
        case .microphoneDenied:
            "Sesli arama için Lügat’ın mikrofonu kullanmasına izin verin."
        case .speechDenied:
            "Sesli arama için Ayarlar’da Konuşma Tanıma iznini açın."
        case .onDeviceUnavailable:
            "Sesli arama çevrimdışı çalışır. Ayarlar › Genel › Klavye yolundan Türkçe klavyeyi ekleyin ve Dikte’yi açın, sonra yeniden deneyin."
        case .nothingHeard, .couldNotStart: line ?? ""
        }
    }

    fileprivate var offersSettings: Bool {
        self == .microphoneDenied || self == .speechDenied
    }
}

#Preview {
    VoiceNoticeView(notice: .onDeviceUnavailable) {}.screenCanvas()
}
