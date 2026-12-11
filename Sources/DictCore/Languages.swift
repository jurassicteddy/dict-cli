import Foundation

/// One direction a dictionary covers: look up in `from`, read the answer in `to`.
public struct LanguagePair: Hashable {
    public let from: String
    public let to: String

    public init(from: String, to: String) {
        self.from = Language.normalize(from)
        self.to = Language.normalize(to)
    }
}

public enum Language {
    /// "en_US" -> "en-us", "zh-TW" -> "zh-hant-tw", "all" stays "all".
    public static func normalize(_ code: String) -> String {
        let tag = code.lowercased().replacingOccurrences(of: "_", with: "-")
        switch tag {
        case "zh-tw": return "zh-hant-tw"
        case "zh-hk": return "zh-hant-hk"
        case "zh-cn": return "zh-hans"
        default: return tag
        }
    }

    /// "zh" covers "zh-hant" and "zh-hant-hk"; "zh-hant-hk" does not cover "zh-hant".
    /// nil means any language.
    public static func matches(_ wanted: String?, _ actual: String) -> Bool {
        guard let wanted = wanted else { return true }
        // Apple tags its Taiwan dictionaries plain "zh-Hant".
        if wanted == "zh-hant-tw" && actual == "zh-hant" { return true }
        return actual == wanted || actual.hasPrefix(wanted + "-")
    }

    /// Apple labels one direction of a bilingual dictionary as A -> A. For
    /// example, an English/Chinese dictionary reports zh->zh and en->zh, but its
    /// Chinese entries are explained in English. When a dictionary has both
    /// A -> A and B -> A, read the first as A -> B.
    public static func corrected(_ pairs: [LanguagePair]) -> [LanguagePair] {
        pairs.map { pair in
            guard pair.from == pair.to else { return pair }
            let other = pairs.first {
                $0.to == pair.to && base($0.from) != base(pair.from)
            }
            return other.map { LanguagePair(from: pair.from, to: $0.from) } ?? pair
        }
    }

    private static func base(_ code: String) -> String {
        String(code.prefix(while: { $0 != "-" }))
    }
}

/// The languages the user asked for. nil means all.
public struct Selection: Equatable {
    public var from: String?
    public var to: String?

    public init(from: String? = nil, to: String? = nil) {
        self.from = Selection.parse(from)
        self.to = Selection.parse(to)
    }

    public static func parse(_ code: String?) -> String? {
        guard let code = code, code.lowercased() != "all" else { return nil }
        return Language.normalize(code)
    }

    public var isAll: Bool { from == nil && to == nil }

    public var label: String { "\(from ?? "all")->\(to ?? "all")" }

    public func includes(_ pairs: [LanguagePair]) -> Bool {
        isAll || pairs.contains {
            Language.matches(from, $0.from) && Language.matches(to, $0.to)
        }
    }
}
