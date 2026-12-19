import SwiftUI
import WidgetKit

@main
struct LugatWatchWidgetsBundle: WidgetBundle {
    init() {
        // Source Serif ships in the watch app's bundle; register it here.
        AppResources.registerFontsForExtension()
    }

    var body: some Widget {
        WatchWordOfTheDayWidget()
    }
}
