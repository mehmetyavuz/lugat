import LinkPresentation
import SwiftUI
import UIKit

/// Renders a `ShareCard` to a 1080×1350 image for the share sheet.
@MainActor
enum ShareCardRenderer {
    static let scale: CGFloat = 3

    static func image(for card: ShareCard) -> UIImage? {
        let renderer = ImageRenderer(content: ShareCardView(card: card))
        renderer.scale = scale
        renderer.isOpaque = true
        renderer.proposedSize = ProposedViewSize(ShareCardView.size)
        return renderer.uiImage
    }

    /// The share sheet items for a card: the image, titled "gönül · Lügat"
    /// in the sheet's header. Empty if it could not be rendered.
    static func items(for card: ShareCard) -> [Any] {
        guard let image = image(for: card) else { return [] }
        return [ShareCardItem(image: image, title: card.shareTitle)]
    }
}

/// Hands the share sheet the card image, with a title and thumbnail for
/// the sheet's header.
final class ShareCardItem: NSObject, UIActivityItemSource {
    let image: UIImage
    let title: String

    init(image: UIImage, title: String) {
        self.image = image
        self.title = title
    }

    func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any {
        image
    }

    func activityViewController(
        _ controller: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?
    ) -> Any? {
        image
    }

    func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = title
        metadata.imageProvider = NSItemProvider(object: image)
        return metadata
    }
}
