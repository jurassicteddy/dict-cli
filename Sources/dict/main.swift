import CLineEdit
import DictCore
import Foundation

let usage = """
usage: dict              start the interactive prompt
       dict <term>...    print one definition and exit
       dict -h, --help   show this help

Searches the dictionaries enabled in Dictionary.app > Settings.
Exit status: 0 found, 1 not found, 2 bad usage.
"""

let promptHelp = """
Type a word or phrase in any language you have a dictionary for.
  :open [term]   show the term (default: last one) in Dictionary.app
  :history       list recent lookups
  :help          show this help
  :quit          leave (or press Ctrl-D)
Tab completes English words and commands.
"""

signal(SIGPIPE, SIG_IGN)

@discardableResult
func lookUp(_ term: String) -> Bool {
    if let text = definition(of: term) {
        show(text)
        return true
    }
    warn("No definition found for \"\(term)\".")
    let close = suggestions(for: term)
    if !close.isEmpty { warn("Did you mean: " + close.joined(separator: ", ") + "?") }
    return false
}

let completer: le_completer = { prefix, count in
    let text = prefix.map { String(cString: $0) } ?? ""
    let found = text.hasPrefix(":")
        ? Command.names.filter { $0.hasPrefix(text) }
        : completions(for: text)
    count?.pointee = Int32(found.count)
    let array = UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>.allocate(capacity: max(found.count, 1))
    for (index, word) in found.enumerated() { array[index] = strdup(word) }
    return array
}

/// Lookups are saved between sessions, newest last.
struct History {
    let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".dict_history")
    private(set) var terms: [String] = []

    init() {
        let saved = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        terms = saved.split(separator: "\n").suffix(500).map(String.init)
    }

    mutating func add(_ term: String, save: Bool) {
        if terms.last == term { return }
        terms = Array((terms + [term]).suffix(500))
        guard save else { return }
        let data = Data((terms.joined(separator: "\n") + "\n").utf8)
        FileManager.default.createFile(atPath: url.path, contents: data,
                                       attributes: [.posixPermissions: 0o600])
    }
}

func interactive() {
    let isTerminal = isatty(STDIN_FILENO) != 0
    var history = History()
    var last: String?

    if isTerminal {
        le_init(completer)
        history.terms.forEach { le_add_history($0) }
        print("dict: type a word, :help for commands, Ctrl-D to quit.")
    }

    func nextLine() -> String? {
        guard isTerminal else { return readLine() }
        guard let pointer = le_readline("dict> ") else { return nil }
        defer { free(pointer) }
        return String(cString: pointer)
    }

    while let line = nextLine() {
        let command = Command.parse(line)
        if isTerminal && command != .empty { le_add_history(line) }

        switch command {
        case .lookup(let term):
            last = term
            history.add(term, save: isTerminal)
            lookUp(term)
        case .open(let argument):
            guard let term = argument ?? last else {
                warn("Nothing to open yet. Try :open <term>.")
                continue
            }
            if !openInDictionaryApp(term) { warn("Could not open Dictionary.app.") }
        case .history:
            let recent = history.terms.suffix(20)
            print(recent.isEmpty ? "No lookups yet." : recent.joined(separator: "\n"))
        case .help:
            print(promptHelp)
        case .quit:
            return
        case .unknown(let text):
            warn("Unknown command \(text). Try :help.")
        case .empty:
            continue
        }
    }
    if isTerminal { print() }
}

let arguments = Array(CommandLine.arguments.dropFirst())
switch arguments.first {
case nil:
    interactive()
case "-h", "--help":
    print(usage)
case let first? where first.hasPrefix("--") && first != "--":
    warn("Unknown option \(first)\n\(usage)")
    exit(2)
default:
    let words = arguments.first == "--" ? Array(arguments.dropFirst()) : arguments
    let term = words.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    if term.isEmpty {
        warn(usage)
        exit(2)
    }
    exit(lookUp(term) ? 0 : 1)
}
