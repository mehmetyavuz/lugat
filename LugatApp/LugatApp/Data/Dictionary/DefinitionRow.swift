import Foundation
import GRDB

/// One meaning as the reverse dictionary reads it: its text, sense number and headword.
struct DefinitionRow: Decodable, FetchableRecord, Sendable {
    let anlamId: Int64
    let anlamSira: Int
    let anlam: String
    let maddeId: Int64
    let madde: String

    enum CodingKeys: String, CodingKey {
        case anlamId = "anlam_id", anlamSira = "anlam_sira", anlam
        case maddeId = "madde_id", madde
    }
}
