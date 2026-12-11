import Foundation

/// Lays out the single-line text that Dictionary Services returns.
/// Only whitespace is changed; no other character is added or removed.
public enum DefinitionFormatter {
    public static func format(_ raw: String) -> String {
        var text = raw
        // Examples, and bullets that stand apart. A bullet with no space
        // before it is a separator in Japanese citations.
        text = replace(text, #"\s*▸\s*"#, "\n    ▸ ")
        text = replace(text, #"\s+•\s*"#, "\n    • ")
        // Circled sense numbers used by Chinese and Japanese dictionaries.
        text = replace(text, #"\s*([①-⑳])\s*"#, "\n  $1 ")
        text = breakNumberedSenses(text)

        return text
            .components(separatedBy: "\n")
            .map { $0.replacingOccurrences(of: #"\s+$"#, with: "", options: .regularExpression) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }

    /// Breaks before " 1 ", " 2 ", ... only when they count upward, so that
    /// ordinary numbers in a sentence are left alone.
    static func breakNumberedSenses(_ text: String) -> String {
        let regex = try! NSRegularExpression(pattern: #"(?<=\s)[1-9][0-9]?(?=\s)"#)
        let ns = text as NSString
        let found = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
            .map { (location: $0.range.location, value: Int(ns.substring(with: $0.range))!) }

        var breaks: [Int] = []
        var run: [Int] = []
        var expected = 1
        func closeRun() {
            if run.count >= 2 { breaks += run }
            run = []
        }
        for item in found {
            if item.value == 1 {
                closeRun()
                run = [item.location]
                expected = 2
            } else if item.value == expected && !run.isEmpty {
                run.append(item.location)
                expected += 1
            }
        }
        closeRun()

        let result = NSMutableString(string: text)
        for location in breaks.reversed() {
            result.insert("\n  ", at: location)
        }
        return result as String
    }

    private static func replace(_ text: String, _ pattern: String, _ template: String) -> String {
        text.replacingOccurrences(of: pattern, with: template, options: .regularExpression)
    }
}

/// Word wrapping that counts East Asian characters as two columns.
public enum Wrapper {
    public static func width(of character: Character) -> Int {
        guard let scalar = character.unicodeScalars.first else { return 0 }
        switch scalar.value {
        case 0x1100...0x115F, 0x2E80...0xA4CF, 0xAC00...0xD7A3, 0xF900...0xFAFF,
             0xFE30...0xFE4F, 0xFF00...0xFF60, 0xFFE0...0xFFE6, 0x20000...0x3FFFD:
            return 2
        default:
            return 1
        }
    }

    public static func wrap(_ text: String, columns: Int) -> String {
        text.components(separatedBy: "\n")
            .map { wrapLine($0, columns: max(columns, 20)) }
            .joined(separator: "\n")
    }

    private static func wrapLine(_ line: String, columns: Int) -> String {
        let indent = String(line.prefix(while: { $0 == " " }))
        let hanging = indent + (indent.isEmpty ? "" : "  ")

        // A token is a run of narrow characters, one wide character, or one space.
        var tokens: [String] = []
        var word = ""
        for character in line.dropFirst(indent.count) {
            if character == " " || width(of: character) == 2 {
                if !word.isEmpty { tokens.append(word); word = "" }
                tokens.append(String(character))
            } else {
                word.append(character)
            }
        }
        if !word.isEmpty { tokens.append(word) }

        var lines: [String] = []
        var current = indent
        var used = indent.count
        var hasContent = false
        for token in tokens {
            let size = token.reduce(0) { $0 + width(of: $1) }
            if used + size > columns && hasContent {
                lines.append(current)
                current = hanging
                used = hanging.count
                hasContent = false
                if token == " " { continue }
            }
            current += token
            used += size
            if token != " " { hasContent = true }
        }
        lines.append(current)
        return lines.joined(separator: "\n")
    }
}
