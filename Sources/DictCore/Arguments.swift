import Foundation

/// The parsed command line.
public enum Invocation: Equatable {
    case interactive(Selection)
    case lookup(String, Selection)
    case listLanguages
    case help
    case version
    case invalid(String)

    public static func parse(_ arguments: [String]) -> Invocation {
        var from: String?
        var to: String?
        var words: [String] = []
        var rest = arguments[...]

        while let argument = rest.popFirst() {
            switch argument {
            case "-h", "--help": return .help
            case "--version": return .version
            case "--langs": return .listLanguages
            case "--from", "--to":
                guard let value = rest.popFirst(), !value.hasPrefix("-") else {
                    return .invalid("\(argument) needs a language code, such as en, zh or ja.")
                }
                if argument == "--from" { from = value } else { to = value }
            case "--":
                words += rest
                rest = []
            default:
                if argument.hasPrefix("--") { return .invalid("Unknown option \(argument)") }
                words.append(argument)
            }
        }

        let selection = Selection(from: from, to: to)
        if arguments.isEmpty || words.isEmpty && !arguments.contains("--") {
            return .interactive(selection)
        }
        let term = words.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return term.isEmpty ? .invalid("Nothing to look up.") : .lookup(term, selection)
    }
}
