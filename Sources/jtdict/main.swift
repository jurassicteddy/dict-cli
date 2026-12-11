import CLineEdit
import DictCore
import Foundation

let usage = """
usage: jtdict [options]            start the interactive prompt
       jtdict [options] <term>...  print definitions and exit
       jtdict --langs              list your dictionaries and language codes
       jtdict -h, --help           show this help
       jtdict --version            show the version

options:
  --from <lang>   language of the word you look up (default: all)
  --to <lang>     language of the explanation (default: all)

Language codes: en, zh, zh-TW, zh-HK, ja, all, fr, ko, ... (see --langs)
Where no dictionary covers a language, Apple Translation is used (macOS 26+).
Searches the dictionaries enabled in Dictionary.app > Settings.
Exit status: 0 found, 1 not found, 2 bad usage.
"""

let promptHelp = """
Type a word or phrase in any language you have a dictionary for.
  :from [lang]   set the language you look up (en, zh, ja, all)
  :to [lang]     set the language of the explanation
  :langs         list your dictionaries and language codes
  :open [term]   show the term (default: last one) in Dictionary.app
  :history       list recent lookups
  :help          show this help
  :quit          leave (or press Ctrl-D)
Tab completes English words and commands.
"""

signal(SIGPIPE, SIG_IGN)

func listLanguages() {
    let all = PrivateDictionaryServices.active
    if all.isEmpty {
        warn("Language selection is unavailable: could not list your dictionaries.")
        return
    }
    let pairs = all.flatMap { $0.pairs }
    print("--from: " + Set(pairs.map { $0.from }).sorted().joined(separator: ", "))
    print("--to:   " + Set(pairs.map { $0.to }).sorted().joined(separator: ", "))
    print()
    for dictionary in all {
        let directions = dictionary.pairs.map { "\($0.from)->\($0.to)" }
        print("\(dictionary.name)  [\(directions.joined(separator: ", "))]")
    }
    if !Translator.languages.isEmpty {
        print("\nAlso by machine translation (Apple Translation):")
        print(Translator.languages.joined(separator: ", "))
    }
}

/// Explains why a language choice matches nothing, or returns nil if it is fine.
func problem(with selection: Selection) -> String? {
    if selection.isAll || !dictionaries(for: selection).isEmpty { return nil }
    if PrivateDictionaryServices.active.isEmpty {
        return "Language selection is unavailable on this system. Use --from all --to all."
    }
    // No dictionary covers it, so every chosen language must be translatable
    // or be one the dictionaries know.
    let known = Set(PrivateDictionaryServices.active.flatMap { $0.pairs }
        .flatMap { [Planner.canonical($0.from), Planner.canonical($0.to)] })
        .union(Translator.languages)
    let chosen = [selection.from, selection.to].compactMap { $0 }
    if !Translator.languages.isEmpty
        && chosen.allSatisfy({ known.contains(Planner.canonical($0)) }) { return nil }
    return "No dictionary or translation covers \(selection.label). See --langs or :langs."
}

@discardableResult
func lookUp(_ term: String, _ selection: Selection) -> Bool {
    let result = search(term, selection)
    let translated = translations(of: term, selection, result)
    let found = result.entries + translated.entries
    if !found.isEmpty { show(found) }
    fflush(stdout)
    translated.notes.forEach(warn)
    if !found.isEmpty { return true }

    let scope = selection.isAll ? "" : " in \(selection.label)"
    warn("No definition found for \"\(term)\"\(scope).")
    let close = suggestions(for: term, selection)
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
    let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".jtdict_history")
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

func report(_ selection: Selection) {
    print("Looking up: \(selection.label)")
    if let message = problem(with: selection) { warn(message) }
}

func interactive(_ initial: Selection) {
    var selection = initial
    let isTerminal = isatty(STDIN_FILENO) != 0
    var history = History()
    var last: String?

    if isTerminal {
        le_init(completer)
        history.terms.forEach { le_add_history($0) }
        print("jtdict: type a word, :help for commands, Ctrl-D to quit.")
    }

    func nextLine() -> String? {
        guard isTerminal else { return readLine() }
        let prompt = selection.isAll ? "jtdict> " : "jtdict[\(selection.label)]> "
        guard let pointer = le_readline(prompt) else { return nil }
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
            if let message = problem(with: selection) {
                warn(message)
            } else {
                lookUp(term, selection)
            }
        case .from(let code):
            if let code = code { selection.from = Selection.parse(code) }
            report(selection)
        case .to(let code):
            if let code = code { selection.to = Selection.parse(code) }
            report(selection)
        case .languages:
            listLanguages()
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

switch Invocation.parse(Array(CommandLine.arguments.dropFirst())) {
case .help:
    print(usage)
case .version:
    print("jtdict \(dictVersion)")
case .listLanguages:
    listLanguages()
case .invalid(let message):
    warn("\(message)\n\(usage)")
    exit(2)
case .interactive(let selection):
    if let message = problem(with: selection) {
        warn(message)
        exit(2)
    }
    interactive(selection)
case .lookup(let term, let selection):
    if let message = problem(with: selection) {
        warn(message)
        exit(2)
    }
    exit(lookUp(term, selection) ? 0 : 1)
}
