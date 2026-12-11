import AppKit
import CoreServices
import DictCore

/// The public API: searches the dictionaries enabled in Dictionary.app and
/// returns the first match only.
func publicDefinition(of term: String) -> String? {
    let range = CFRange(location: 0, length: term.utf16.count)
    return DCSCopyTextDefinition(nil, term as CFString, range)?.takeRetainedValue() as String?
}

func dictionaries(for selection: Selection) -> [ActiveDictionary] {
    PrivateDictionaryServices.active.filter { selection.includes($0.pairs) }
}

/// One entry from every selected dictionary that has the term.
func entries(for term: String, _ selection: Selection) -> [Entry] {
    let found = dictionaries(for: selection).compactMap { dictionary in
        PrivateDictionaryServices.definition(of: term, in: dictionary)
            .map { Entry(source: dictionary.name, text: $0) }
    }
    // With no language filter, the public API is still a valid fallback: it
    // covers sources not listed above, and a macOS without the private calls.
    if found.isEmpty && selection.isAll, let text = publicDefinition(of: term) {
        return [Entry(source: nil, text: text)]
    }
    return found
}

/// Spelling guesses that actually have an entry. The macOS spell checker has
/// no Chinese or Japanese, so those terms get no guesses.
func suggestions(for term: String, _ selection: Selection, limit: Int = 5) -> [String] {
    guard term.allSatisfy({ $0.isASCII }) else { return [] }
    let checker = NSSpellChecker.shared
    let range = NSRange(location: 0, length: term.utf16.count)
    let guesses = checker.guesses(forWordRange: range, in: term, language: "en",
                                  inSpellDocumentWithTag: 0) ?? []
    return Array(guesses.lazy.filter { !entries(for: $0, selection).isEmpty }.prefix(limit))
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
