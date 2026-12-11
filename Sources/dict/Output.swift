import CLineEdit
import DictCore
import Foundation

let stdoutIsTerminal = isatty(STDOUT_FILENO) != 0

func terminalSize() -> (rows: Int, columns: Int) {
    var size = winsize()
    if ioctl(STDOUT_FILENO, UInt(TIOCGWINSZ), &size) == 0, size.ws_col > 0 {
        return (Int(size.ws_row), Int(size.ws_col))
    }
    return (24, 80)
}

func warn(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

/// One definition, with the dictionary it came from when known.
struct Entry {
    let source: String?
    let text: String
}

/// Prints entries: wrapped, highlighted and paged on a terminal,
/// plain text when piped.
func show(_ entries: [Entry]) {
    let size = terminalSize()
    let color = stdoutIsTerminal && ProcessInfo.processInfo.environment["NO_COLOR"] == nil
    let blocks = entries.map { entry -> String in
        var body = DefinitionFormatter.format(entry.text)
        if stdoutIsTerminal { body = Wrapper.wrap(body, columns: min(size.columns, 100)) }
        guard let source = entry.source else { return body }
        let title = "== \(source) =="
        return (color ? "\u{1B}[1m\(title)\u{1B}[0m" : title) + "\n" + body
    }
    let text = blocks.joined(separator: "\n\n") + "\n"
    let rows = text.components(separatedBy: "\n").count
    if !stdoutIsTerminal || rows < size.rows || !page(text) {
        print(text, terminator: "")
    }
}

private func page(_ text: String) -> Bool {
    fflush(stdout)
    return le_page(text) == 0
}
