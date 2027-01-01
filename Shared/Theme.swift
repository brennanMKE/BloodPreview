import Foundation

enum ColorRole: String, CaseIterable, Codable, Sendable {
    case background, text, comment, doc, string, escape, number, keyword, type, function, member, attribute
    case `operator`

    var title: String {
        switch self {
        case .background: "Background"
        case .text: "Text"
        case .comment: "Comments"
        case .doc: "Doc comments"
        case .string: "Strings"
        case .escape: "Escapes and $names"
        case .number: "Numbers"
        case .keyword: "Keywords"
        case .type: "Types"
        case .function: "Functions"
        case .member: "Variants"
        case .attribute: "Attributes"
        case .operator: "Operators"
        }
    }
}

struct Palette: Codable, Equatable, Sendable {
    private var colors: [String: String]

    /// The colors in the order of `ColorRole.allCases`, as rrggbb separated by spaces.
    init(_ list: String) {
        let values = list.split(separator: " ").map { "#\($0)" }
        precondition(values.count == ColorRole.allCases.count)
        colors = Dictionary(uniqueKeysWithValues: zip(ColorRole.allCases.map(\.rawValue), values))
    }

    /// Always a valid `#rrggbb`, because it goes into the page's style as it is.
    subscript(role: ColorRole) -> String {
        get {
            if let color = colors[role.rawValue], Self.isValid(color) { return color }
            return role == .background ? "#ffffff" : "#808080"
        }
        set { if Self.isValid(newValue) { colors[role.rawValue] = newValue } }
    }

    private static func isValid(_ color: String) -> Bool {
        color.wholeMatch(of: /#[0-9a-fA-F]{6}/) != nil
    }

    var css: String {
        ColorRole.allCases.map { role in
            switch role {
            case .background: "body { background: \(self[role]); }"
            case .text: "body { color: \(self[role]); }"
            default: ".\(role.rawValue) { color: \(self[role]); }"
            }
        }.joined(separator: "\n")
    }
}

struct Theme: Equatable, Identifiable, Sendable {
    let id: String
    let name: String
    let summary: String
    var light: Palette
    var dark: Palette

    static let customID = "custom"

    //                 background text   comment doc    string escape number keywrd type   functn member attrib operator
    static let builtIn = [
        Theme(
            id: "platelets", name: "Platelets", summary: "Red and white",
            light: Palette("ffffff 2a1517 806468 8a5560 c2410c 9a4a00 a8326e c8102e 8f1d3f 9b2c2c a33b5c 8a4b3c 7a5c60"),
            dark: Palette("2a0b10 fff5f5 c49a9f dcb0b4 ffc2a8 ffd9a0 ffb3d1 ff8088 ffffff ffd0d4 ffb59e f0b8a0 d9b5b8")),
        Theme(
            id: "plasma", name: "Plasma", summary: "Straw and gold, like the liquid that carries the cells",
            light: Palette("fdf8e4 352c14 766a48 636b2c 9c3d10 865000 2f5d80 8a5a00 4d6412 7a4a1c a0341c 6e5a10 6a5f42"),
            dark: Palette("231d0e f2e7c4 a89a70 bcc280 f5a97a ffcf8a a9cbe6 f7c948 c9d678 f0d9a0 ff9f80 dbb95a bfb28a")),
        Theme(
            id: "hemerythrin", name: "Hemerythrin", summary: "Violet, like the blood of peanut worms",
            light: Palette("fcf9ff 24173a 6f6385 6a5a94 a8326e 8a4b10 4656b8 7a22b8 8a2f9a 5540b0 a03a50 7a5290 625878"),
            dark: Palette("1b1229 ebe2f8 9c8fb5 b3a3d8 ff9ccb f5c08a a9b8ff c792ff e8a5f5 b7a6ff ff9fae cfa8e0 b3a6c8")),
        Theme(
            id: "hemocyanin", name: "Hemocyanin", summary: "Blue, like the blood of an octopus or a horseshoe crab",
            light: Palette("f7fbff 12283a 5a7084 3f7377 0a6e55 7a5a00 8a3ea8 0b57b0 00707f 2b55a8 9a4a12 6a5a9a 4d6579"),
            dark: Palette("0f1c28 d8e6f1 8199ad 86b8b8 8be0b8 f0cf7c d9a8f5 72b7ff 6fdbe6 a3c4ff ffb68a c0b0f0 9db4c7")),
        Theme(
            id: "biliverdin", name: "Biliverdin", summary: "Green, like the blood of some New Guinea skinks",
            light: Palette("f7fcf5 16291c 5c7262 4a6f3a 8a4a10 7a5600 2a5f92 0f7038 00706a 3d6a12 9a3f4a 6a5f1a 526658"),
            dark: Palette("0f1d14 dcf0e0 86a58e a8c890 f0b080 ecd07a 9ccbf0 5fdc8a 74dccb b8e07a ffa6a6 d8cc78 a2bba8")),
        Theme(
            id: "oNegative", name: "O Negative", summary: "High contrast, for everyone",
            light: Palette("ffffff 000000 4a4a4a 2f5230 8b0000 6b3e00 0000b8 78006e 00505a 1d2f9a 5e3300 5e3d00 262626"),
            dark: Palette("000000 ffffff c4c4c4 b4e6b8 ffb0a8 ffd58a bccfff ffb0ee 98f4f6 c8d2ff ffe09a ffd08a e0e0e0")),
    ]
}
