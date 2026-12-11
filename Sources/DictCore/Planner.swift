import Foundation

/// Decides which languages a dictionary lookup left unanswered, so that they
/// can be filled in by machine translation. Languages here are "canonical":
/// regional variants are merged (en-us -> en, zh-hant-hk -> zh-hant).
public enum Planner {
    public static func canonical(_ code: String) -> String {
        let tag = Language.normalize(code)
        if tag == "zh" || tag.hasPrefix("zh-hant") { return "zh-hant" }
        if tag.hasPrefix("zh-hans") { return "zh-hans" }
        return String(tag.prefix(while: { $0 != "-" }))
    }

    /// The languages the user's dictionaries explain things in, in their order.
    public static func setupLanguages(_ dictionaries: [[LanguagePair]]) -> [String] {
        var result: [String] = []
        for pair in dictionaries.joined() where !result.contains(canonical(pair.to)) {
            result.append(canonical(pair.to))
        }
        return result
    }

    /// What language the term is in. `hits` holds the pairs of every dictionary
    /// that has the term; Chinese characters alone can be Chinese, Japanese or
    /// both, and a one-language dictionary tells which.
    public static func sourceLanguages(of term: String, from: String?,
                                       hits: [[LanguagePair]]) -> [String] {
        if let from = from { return [canonical(from)] }
        let scalars = term.unicodeScalars.map { $0.value }
        if scalars.contains(where: { (0x3040...0x30FF).contains($0) }) { return ["ja"] }
        if scalars.contains(where: { (0xAC00...0xD7A3).contains($0) }) { return ["ko"] }
        let isHan = scalars.contains {
            (0x3400...0x9FFF).contains($0) || (0x20000...0x3FFFF).contains($0)
        }
        guard isHan else { return ["en"] }

        let east = ["zh-hant", "ja"]
        let oneLanguage = hits.filter { pairs in
            Set(pairs.flatMap { [canonical($0.from), canonical($0.to)] }).count == 1
        }
        for group in [oneLanguage, hits] {
            let seen = Set(group.joined().map { canonical($0.from) })
            let found = east.filter { seen.contains($0) }
            if !found.isEmpty { return found }
        }
        return ["zh-hant"]
    }

    /// Whether the term is several words long, as opposed to a single word
    /// that may just be misspelled.
    public static func isPhrase(_ term: String) -> Bool {
        term.split(whereSeparator: { $0.isWhitespace }).count > 1
    }

    /// The translations still needed.
    /// - `answered`: pairs of the dictionaries whose entries are being shown.
    /// - `available`: pairs of all the user's dictionaries.
    /// - `unknownPhrase`: the term is several words that no dictionary has.
    ///
    /// For a single English word, a direction counts as covered if any
    /// dictionary offers it, so a misspelled word is not sent to the translator.
    /// For an unknown phrase, and for other languages, it counts only if an
    /// entry was actually found.
    public static func gaps(sources: [String], from: String?, to: String?, setup: [String],
                            answered: [LanguagePair], available: [LanguagePair],
                            unknownPhrase: Bool = false) -> [LanguagePair] {
        var result: [LanguagePair] = []
        for source in sources {
            let isEnglish = source == "en"
            // With no language chosen, English the dictionaries can handle
            // needs no translation.
            if to == nil && from == nil && isEnglish && !unknownPhrase { continue }
            let covered = isEnglish && !unknownPhrase ? available : answered
            for target in to.map({ [canonical($0)] }) ?? setup where target != source {
                let has = covered.contains {
                    canonical($0.from) == source && canonical($0.to) == target
                }
                if !has { result.append(LanguagePair(from: source, to: target)) }
            }
        }
        return result
    }
}
