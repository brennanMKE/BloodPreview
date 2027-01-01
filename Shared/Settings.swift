import Foundation

/// What the app's window sets and the Quick Look extension reads.
struct Settings: Codable, Equatable, Sendable {
    enum Appearance: String, Codable, CaseIterable, Sendable {
        case automatic, light, dark
    }

    static let fontSizes = 9.0...24.0

    var themeID = Theme.builtIn[0].id
    var customLight = Theme.builtIn[0].light
    var customDark = Theme.builtIn[0].dark
    var appearance = Appearance.automatic
    var fontSize = 12.0
    var showsLineNumbers = false
    var wrapsLines = true

    var theme: Theme {
        if themeID == Theme.customID {
            return Theme(id: Theme.customID, name: "Custom", summary: "Your own colors", light: customLight, dark: customDark)
        }
        return Theme.builtIn.first { $0.id == themeID } ?? Theme.builtIn[0]
    }

    init() {}

    /// Keeps every value that can still be read, so that a newer or older version's settings are not lost.
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys, _ fallback: Value) -> Value {
            (try? values.decode(Value.self, forKey: key)) ?? fallback
        }
        themeID = read(.themeID, themeID)
        customLight = read(.customLight, customLight)
        customDark = read(.customDark, customDark)
        appearance = read(.appearance, appearance)
        let size = read(.fontSize, fontSize)
        fontSize = min(max(size, Self.fontSizes.lowerBound), Self.fontSizes.upperBound)
        showsLineNumbers = read(.showsLineNumbers, showsLineNumbers)
        wrapsLines = read(.wrapsLines, wrapsLines)
    }
}

enum SettingsStore {
    /// The extension is sandboxed and reads this domain through its shared-preference entitlement. That
    /// needs no app group, and so no provisioning profile.
    private static let domain = "com.brennanmke.BloodPreview"
    private static let key = "settings"

    static func load() -> Settings {
        CFPreferencesAppSynchronize(domain as CFString)
        guard let data = CFPreferencesCopyAppValue(key as CFString, domain as CFString) as? Data else { return Settings() }
        return (try? JSONDecoder().decode(Settings.self, from: data)) ?? Settings()
    }

    static func save(_ settings: Settings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        CFPreferencesSetAppValue(key as CFString, data as CFData, domain as CFString)
        CFPreferencesAppSynchronize(domain as CFString)
    }
}
