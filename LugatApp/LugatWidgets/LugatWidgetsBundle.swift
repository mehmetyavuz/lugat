import SwiftUI
import WidgetKit

@main
struct LugatWidgetsBundle: WidgetBundle {
    init() {
        // Fonts ship in the app bundle; register them before any view builds.
        AppResources.registerFontsForExtension()
    }

    var body: some Widget {
        WordOfTheDayWidget()
    }
}
