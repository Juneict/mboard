import Foundation

enum CapitalizationStyle: String, CaseIterable, Codable {
    case off, sentenceStarts, firstEnglishWord, everyEnglishWord
}

/// The app writes explicit choices. Until then, the extension uses its own saved
/// settings, including values from versions before the app could change them.
struct KeyboardPreferences: Codable {
    static var sharedFile: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.eimg.mboard")?
            .appendingPathComponent("keyboard-preferences.json")
    }

    var capitalization: CapitalizationStyle?
    var keyAlternatives: Bool?

    static func load(from file: URL?) -> Self {
        guard let file, let data = try? Data(contentsOf: file),
              let preferences = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        return preferences
    }

    func save(to file: URL?) throws {
        guard let file else { throw CocoaError(.fileNoSuchFile) }
        try JSONEncoder().encode(self).write(to: file, options: .atomic)
    }
}
