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

/// What the dictionaries have for a term.
struct DictionaryResult {
    /// Entries from the selected dictionaries.
    var entries: [Entry] = []
    /// Language pairs of the dictionaries behind those entries.
    var answered: [LanguagePair] = []
    /// Pairs of every dictionary that has the term, selected or not.
    var hits: [[LanguagePair]] = []
}

func search(_ term: String, _ selection: Selection) -> DictionaryResult {
    var result = DictionaryResult()
    for dictionary in PrivateDictionaryServices.active {
        guard let text = PrivateDictionaryServices.definition(of: term, in: dictionary)
        else { continue }
        result.hits.append(dictionary.pairs)
        if selection.includes(dictionary.pairs) {
            result.entries.append(Entry(source: dictionary.name, text: text))
            result.answered += dictionary.pairs
        }
    }
    // With no language filter, the public API is still a valid fallback: it
    // covers sources not listed above, and a macOS without the private calls.
    if result.entries.isEmpty && selection.isAll, let text = publicDefinition(of: term) {
        result.entries = [Entry(source: nil, text: text)]
    }
    return result
}

/// Machine translations for the languages the dictionaries did not cover.
/// `notes` explains any that could not be made.
func translations(of term: String, _ selection: Selection,
                  _ result: DictionaryResult) -> (entries: [Entry], notes: [String]) {
    // Without the dictionary list we cannot tell what is missing.
    let active = PrivateDictionaryServices.active.map { $0.pairs }
    if active.isEmpty { return ([], []) }

    let sources = Planner.sourceLanguages(of: term, from: selection.from, hits: result.hits)
    let unknownPhrase = Planner.isPhrase(term) && result.hits.isEmpty && result.entries.isEmpty
    let gaps = Planner.gaps(sources: sources, from: selection.from, to: selection.to,
                            setup: Planner.setupLanguages(active),
                            answered: result.answered, available: Array(active.joined()),
                            unknownPhrase: unknownPhrase)
    var entries: [Entry] = []
    var notes: [String] = []
    var missing: [String] = []
    for pair in gaps {
        let label = "\(Translator.identifier(pair.from)) -> \(Translator.identifier(pair.to))"
        switch Translator.translate(term, pair) {
        case .translated(let text):
            entries.append(Entry(source: "Apple Translation (machine) \(label)", text: text))
        case .notDownloaded:
            missing.append(label)
        case .unsupported:
            notes.append("No dictionary or translation available for \(label).")
        case .failed(let reason):
            notes.append("Translation \(label) failed: \(reason)")
        }
    }
    if !missing.isEmpty {
        notes.append("Not downloaded yet: \(missing.joined(separator: ", ")). Get the languages in "
            + "System Settings > General > Language & Region > Translation Languages.")
    }
    return (entries, notes)
}

/// Spelling guesses that actually have an entry. The macOS spell checker has
/// no Chinese or Japanese, so those terms get no guesses.
func suggestions(for term: String, _ selection: Selection, limit: Int = 5) -> [String] {
    guard term.allSatisfy({ $0.isASCII }) else { return [] }
    let checker = NSSpellChecker.shared
    let range = NSRange(location: 0, length: term.utf16.count)
    let guesses = checker.guesses(forWordRange: range, in: term, language: "en",
                                  inSpellDocumentWithTag: 0) ?? []
    return Array(guesses.lazy.filter { !search($0, selection).entries.isEmpty }.prefix(limit))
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
