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

/// Prints a definition: wrapped, highlighted and paged on a terminal,
/// plain text when piped.
func show(_ raw: String) {
    let formatted = DefinitionFormatter.format(raw)
    guard stdoutIsTerminal else {
        print(formatted)
        return
    }
    let size = terminalSize()
    var lines = Wrapper.wrap(formatted, columns: min(size.columns, 100))
        .components(separatedBy: "\n")
    if ProcessInfo.processInfo.environment["NO_COLOR"] == nil, !lines.isEmpty {
        lines[0] = "\u{1B}[1m" + lines[0] + "\u{1B}[0m"
    }
    let text = lines.joined(separator: "\n") + "\n"
    if lines.count < size.rows - 1 || !page(text) {
        print(text, terminator: "")
    }
}

private func page(_ text: String) -> Bool {
    fflush(stdout)
    return le_page(text) == 0
}
