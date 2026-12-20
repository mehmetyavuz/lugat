import SwiftUI
import UIKit

/// A share button that presents the system share sheet directly via
/// `UIActivityViewController`, deliberately NOT `ShareLink`.
///
/// `ShareLink` on iOS 26 morphs the share sheet out of the source button; the
/// zoom transition places a rectangular source-snapshot container (with a drop
/// shadow) behind the button, and that square shadow flashes behind the button
/// as the sheet dismisses. There's no API to disable the morph. Presenting the
/// activity controller ourselves gives a plain bottom sheet with no source
/// morph — and no square shadow.
///
/// Style it like any button: the toolbar uses the default icon label, the page
/// foot passes `Text("KARTI PAYLAŞ")` with `.buttonStyle(.ink)`.
struct ShareButton<Label: View>: View {
    /// What to share, built when tapped (a card image is rendered then).
    let items: @MainActor () -> [Any]
    @ViewBuilder var label: Label

    /// Shares `text` (word entry or proverb).
    init(text: String, @ViewBuilder label: () -> Label) {
        self.items = { [text] }
        self.label = label()
    }

    init(items: @escaping @MainActor () -> [Any], @ViewBuilder label: () -> Label) {
        self.items = items
        self.label = label()
    }

    var body: some View {
        Button {
            let items = items()
            guard !items.isEmpty else { return }
            Self.presentShareSheet(for: items)
        } label: {
            label
        }
    }

    private static func presentShareSheet(for items: [Any]) {
        guard
            let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }),
            let root = scene.keyWindow?.rootViewController
        else { return }

        // Present on the top-most controller so we don't collide with any
        // controller that's already up.
        var top = root
        while let presented = top.presentedViewController { top = presented }

        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
        // Regular width: anchor the popover to the top-trailing corner so it
        // points at the toolbar instead of crashing for a missing source.
        if let popover = activity.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.maxX - 44, y: 44, width: 0, height: 0)
            popover.permittedArrowDirections = .up
        }
        top.present(activity, animated: true)
    }
}

extension ShareButton where Label == Image {
    /// The toolbar form: the system share icon, labelled "Paylaş".
    init(text: String) {
        self.init(text: text) { Image(systemName: "square.and.arrow.up") }
    }

    init(items: @escaping @MainActor () -> [Any]) {
        self.init(items: items) { Image(systemName: "square.and.arrow.up") }
    }
}
