import SwiftUI

extension EnvironmentValues {
    /// The live dictionary repository, injected at the app root once the
    /// bundled database is open. Views that need entry data read this.
    @Entry var dictionaryRepository: DictionaryRepository?
}
