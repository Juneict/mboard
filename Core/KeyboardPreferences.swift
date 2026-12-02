import Foundation
import Security

enum CapitalizationStyle: String, CaseIterable, Codable {
    case off, sentenceStarts, firstEnglishWord, everyEnglishWord
}

/// The app writes explicit choices. Until then, the extension uses its own saved
/// settings, including values from versions before the app could change them.
struct KeyboardPreferences: Codable {
    static let defaultCapitalization: CapitalizationStyle = .everyEnglishWord
    static let defaultKeyAlternatives = false
    private static let appGroup = "group.com.eimg.mboard"

    static var sharedFile: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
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

    func activeChoices(from file: URL?) -> (capitalization: CapitalizationStyle, keyAlternatives: Bool) {
        if let capitalization, let keyAlternatives { return (capitalization, keyAlternatives) }
        let legacy = Self.loadLegacyChoices(for: file)
        return (capitalization ?? legacy.capitalization ?? Self.defaultCapitalization,
                keyAlternatives ?? legacy.keyAlternatives ?? Self.defaultKeyAlternatives)
    }

    // The extension can share these older choices while its App Group file is read-only.
    @discardableResult
    func publishLegacyChoices(for file: URL?) -> Bool {
        guard let query = Self.legacyQuery(for: file), let data = try? JSONEncoder().encode(self) else { return false }
        var item = query
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        item[kSecValueData as String] = data
        let status = SecItemAdd(item as CFDictionary, nil)
        if status == errSecDuplicateItem {
            let attributes = [kSecValueData as String: data]
            return SecItemUpdate(query as CFDictionary, attributes as CFDictionary) == errSecSuccess
        }
        return status == errSecSuccess
    }

    private static func loadLegacyChoices(for file: URL?) -> Self {
        guard var query = legacyQuery(for: file) else { return Self() }
        query[kSecReturnData as String] = true
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return Self() }
        return (try? JSONDecoder().decode(Self.self, from: data)) ?? Self()
    }

    private static func legacyQuery(for file: URL?) -> [String: Any]? {
        guard let file else { return nil }
        return [kSecClass as String: kSecClassGenericPassword,
                kSecAttrAccessGroup as String: appGroup,
                kSecAttrService as String: "com.eimg.mboard.legacy-keyboard-preferences",
                // Scope the snapshot to the current shared container so it cannot carry over after reinstall.
                kSecAttrAccount as String: file.deletingLastPathComponent().lastPathComponent]
    }
}
