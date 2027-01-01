import Foundation

/// The subset of the TextMate grammar format that Blood's official grammar uses.
struct Grammar: Decodable {
    let patterns: [Rule]
    let repository: [String: Rule]

    struct Rule: Decodable {
        var include: String?
        var name: String?
        var match: String?
        var begin: String?
        var end: String?
        var captures: [String: Capture]?
        var beginCaptures: [String: Capture]?
        var endCaptures: [String: Capture]?
        var patterns: [Rule]?
    }

    struct Capture: Decodable {
        let name: String?
    }
}
