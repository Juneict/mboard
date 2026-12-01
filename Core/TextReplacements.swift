import Foundation

/// An in-memory projection of the system's mixed supplementary lexicon. UIKit
/// does not identify which entries came from Text Replacement in Settings.
struct TextReplacements {
    struct Entry: Hashable {
        let input: String
        let replacement: String
    }

    private var entries: [String: [Entry]] = [:]
    private var lengths: [Int] = []

    init(_ supplied: [Entry] = []) {
        var sizes = Set<Int>()
        for entry in Set(supplied) {
            guard !entry.input.isEmpty, entry.input.count <= 64, entry.input.utf16.count <= 256,
                  !entry.input.contains(where: \.isWhitespace),
                  !entry.replacement.isEmpty, entry.replacement.utf16.count <= 4096,
                  entry.input != entry.replacement else { continue }
            entries[entry.input.lowercased(), default: []].append(entry)
            sizes.insert(entry.input.count)
        }
        lengths = sizes.sorted(by: >)
        for key in entries.keys {
            entries[key]?.sort {
                $0.input == $1.input ? $0.replacement < $1.replacement : $0.input < $1.input
            }
        }
    }

    func matches(at context: HostContext) -> [TextReplacementMatch] {
        guard context.document != nil, context.selection?.isEmpty != false,
              let before = context.before,
              context.after?.first.map({ $0.isWhitespace || ".,!?;:)]}”’\"'၊။".contains($0) }) ?? true
        else { return [] }
        let window = String(before.suffix(65))
        for length in lengths where window.count >= length {
            let input = String(window.suffix(length))
            let prefix = window.dropLast(length)
            guard prefix.last.map({ $0.isWhitespace || "([{“‘\"'".contains($0) }) ?? true,
                  let options = entries[input.lowercased()] else { continue }
            // Case-insensitive matching also finds a shortcut after automatic
            // sentence capitalization. Exact-case entries take precedence.
            let ranked = options.sorted { ($0.input == input ? 0 : 1) < ($1.input == input ? 0 : 1) }
            var seen = Set<String>()
            return Array(ranked.compactMap { entry in
                guard entry.replacement != input, seen.insert(entry.replacement).inserted else { return nil }
                return TextReplacementMatch(input: input, replacement: entry.replacement)
            }.prefix(2))
        }
        return []
    }
}

struct TextReplacementMatch: Equatable {
    let input: String
    let replacement: String

    func confirmed(from original: HostContext, to result: HostContext) -> Bool {
        guard let left = original.before, left.hasSuffix(input) else { return false }
        return result.matchesCaret(in: original, before: String(left.dropLast(input.count)) + replacement,
                                   after: original.after ?? "")
    }

    /// Delete only a fully visible suffix, checking each scalar/grapheme deletion.
    /// No caret movement into Burmese clusters or emoji is required. A readable
    /// rejected/truncated insertion restores the original shortcut.
    @MainActor
    func replace(at original: HostContext, in host: BurmeseEditHost) -> Bool {
        guard host.context == original, original.document != nil,
              original.selection?.isEmpty != false, let left = original.before,
              !input.isEmpty, !replacement.isEmpty,
              left.hasSuffix(input) else { return false }
        guard remove(input, anchoredAt: original, in: host) else { return false }
        let insertion = host.context
        host.insert(replacement)
        let result = host.context
        if confirmed(from: original, to: result), result.before?.hasSuffix(replacement) == true { return true }

        if result == insertion {
            host.insert(input)
            return false
        }
        // Identify exactly one accepted prefix, including the complete expansion
        // when it is longer than the proxy's visible window. Ambiguous/hidden
        // host context must never cause speculative deletions.
        var accepted: String?
        let scalars = replacement.unicodeScalars
        for end in Array(scalars.indices.dropFirst()) + [scalars.endIndex] {
            let prefix = String(scalars[..<end])
            guard result.matchesCaret(in: insertion, before: (insertion.before ?? "") + prefix,
                                      after: insertion.after ?? "") else { continue }
            guard accepted == nil else { return false }
            accepted = prefix
        }
        if accepted == replacement { return true }
        if let accepted, remove(accepted, anchoredAt: result, in: host) { host.insert(input) }
        return false
    }

    @MainActor
    private func remove(_ suffix: String, anchoredAt original: HostContext, in host: BurmeseEditHost) -> Bool {
        var remaining = suffix
        var deleted = ""
        while !remaining.isEmpty {
            let before = host.context
            guard before.document == original.document, before.selection?.isEmpty != false,
                  before.before?.hasSuffix(remaining) == true,
                  before.matchesCaret(in: original,
                                      before: String((original.before ?? "").dropLast(suffix.count)) + remaining,
                                      after: original.after ?? "") else { return false }
            host.deleteBackward()
            let after = host.context
            // UIKit uses nil at the start of a document, including when text
            // remains to the right. Accept that edge only with a verified right
            // boundary, or when the host explicitly reports an empty document.
            let atStart = original.before == suffix && remaining.count == 1
                && before.after?.isEmpty == false && after.after == before.after
            guard after.document == original.document, after.selection?.isEmpty != false,
                  let old = before.before, let new = after.before ?? (!host.hasText || atStart ? "" : nil),
                  let removed = BurmeseDeletion.removedSuffix(before: old, after: new),
                  after.matchesCaret(in: before, before: String(old.unicodeScalars.dropLast(removed.unicodeScalars.count)),
                                     after: before.after ?? "") else {
                // A host that rejects Delete has not changed the verified caret.
                if after == before, !deleted.isEmpty { host.insert(deleted) }
                return false
            }
            guard remaining.unicodeScalars.suffix(removed.unicodeScalars.count).elementsEqual(removed.unicodeScalars) else {
                // A whole-grapheme deletion can include a neighboring scalar.
                // Restore that observed deletion and everything already removed.
                host.insert(removed + deleted)
                return false
            }
            remaining = String(remaining.unicodeScalars.dropLast(removed.unicodeScalars.count))
            deleted = removed + deleted
        }
        return true
    }
}
