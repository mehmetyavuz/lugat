import SwiftUI

extension EnvironmentValues {
    /// True when the window lies across the fold of a folding iPhone (the
    /// open inner screen of an iPhone Duo). False on the closed outer screen,
    /// on other iPhones and on iPad.
    @Entry var spansFold = false

    /// True for the two pages of the open book (`SearchView`'s fold layout).
    /// Each is about as wide as an iPhone, so it is set like one.
    @Entry var isBookPage = false

    /// Whether reading pages take the wide iPad setting: a larger headword
    /// and a centered measure. A page of the open book never does.
    var usesWidePage: Bool {
        horizontalSizeClass == .regular && !isBookPage
    }
}

extension View {
    /// Reads whether this view lies across a device fold and publishes it to
    /// its subviews as `spansFold`.
    ///
    /// The fold is found from the system's division region (iOS 27.1), which
    /// is layout information. The hinge's angle is not used: Apple reserves
    /// hinge updates for input, not layout.
    func readsFold() -> some View {
        modifier(FoldReader())
    }
}

private struct FoldReader: ViewModifier {
    @State private var spansFold = false

    func body(content: Content) -> some View {
        content
            .environment(\.spansFold, spansFold)
            .onGeometryChange(for: Bool.self) { proxy in
                if #available(iOS 27.1, *) {
                    // Inactive too: the region stays when the device lies flat.
                    !proxy.reservedRegions(kind: .division, options: [.includeInactive]).isEmpty
                } else {
                    false
                }
            } action: { newValue in
                spansFold = newValue
            }
    }
}
