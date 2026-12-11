import AppKit
import CoreServices

/// Looks up a term in the dictionaries enabled in Dictionary.app, in their
/// order of preference. The public API returns the first match only.
func definition(of term: String) -> String? {
    let range = CFRange(location: 0, length: term.utf16.count)
    return DCSCopyTextDefinition(nil, term as CFString, range)?.takeRetainedValue() as String?
}

/// Spelling guesses that actually have a dictionary entry. The macOS spell
/// checker has no Chinese or Japanese, so those terms get no guesses.
func suggestions(for term: String, limit: Int = 5) -> [String] {
    guard term.allSatisfy({ $0.isASCII }) else { return [] }
    let checker = NSSpellChecker.shared
    let range = NSRange(location: 0, length: term.utf16.count)
    let guesses = checker.guesses(forWordRange: range, in: term, language: "en",
                                  inSpellDocumentWithTag: 0) ?? []
    return Array(guesses.lazy.filter { definition(of: $0) != nil }.prefix(limit))
}

func completions(for prefix: String) -> [String] {
    guard !prefix.isEmpty, prefix.allSatisfy({ $0.isASCII }) else { return [] }
    let range = NSRange(location: 0, length: prefix.utf16.count)
    let words = NSSpellChecker.shared.completions(
        forPartialWordRange: range, in: prefix, language: "en", inSpellDocumentWithTag: 0) ?? []
    // The line editor replaces the typed text with the common prefix of all
    // matches, so every match must start with exactly what was typed.
    return words.filter { $0.hasPrefix(prefix) }.prefix(50).map { $0 }
}

@discardableResult
func openInDictionaryApp(_ term: String) -> Bool {
    var allowed = CharacterSet.alphanumerics
    allowed.insert(charactersIn: "-._~")
    guard let encoded = term.addingPercentEncoding(withAllowedCharacters: allowed),
          let url = URL(string: "dict://\(encoded)") else { return false }
    return NSWorkspace.shared.open(url)
}
