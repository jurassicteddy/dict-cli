import Foundation

/// One line typed at the prompt.
public enum Command: Equatable {
    case lookup(String)
    case open(String?)
    /// `:from` / `:to`; nil means show the current choice.
    case from(String?)
    case to(String?)
    case languages
    case history
    case help
    case quit
    case empty
    case unknown(String)

    public static let names = [":from", ":to", ":langs", ":open", ":history", ":help", ":quit"]

    public static func parse(_ line: String) -> Command {
        let text = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return .empty }
        // A full-width colon is what a Chinese or Japanese input method types.
        guard text.hasPrefix(":") || text.hasPrefix("：") else { return .lookup(text) }

        let parts = text.dropFirst().split(maxSplits: 1, whereSeparator: \.isWhitespace)
        let name = parts.first.map { $0.lowercased() } ?? ""
        let argument = parts.count > 1
            ? parts[1].trimmingCharacters(in: .whitespaces) : nil

        switch name {
        case "open", "o": return .open(argument)
        case "from": return .from(argument)
        case "to": return .to(argument)
        case "langs": return .languages
        case "history": return .history
        case "help", "h", "?": return .help
        case "quit", "q", "exit": return .quit
        default: return .unknown(text)
        }
    }
}
