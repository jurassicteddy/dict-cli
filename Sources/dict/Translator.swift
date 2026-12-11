import DictCore
import Foundation
#if compiler(>=6.2) && canImport(Translation)
import Translation
#endif

/// Apple's on-device translation (public API, macOS 26 or later).
enum Translator {
    enum Outcome {
        case translated(String)
        case notDownloaded
        case unsupported
        case failed(String)
    }

    /// Apple's identifier for one of our canonical codes. Plain "zh" means
    /// Simplified Chinese to Apple, so Traditional is spelled as Taiwan.
    static func identifier(_ code: String) -> String {
        switch Planner.canonical(code) {
        case "zh-hant": return "zh-TW"
        case "zh-hans": return "zh"
        case let other: return other
        }
    }

#if compiler(>=6.2) && canImport(Translation)
    /// Canonical codes that can be translated; empty before macOS 26.
    static let languages: [String] = {
        guard #available(macOS 26.0, *) else { return [] }
        let found = wait { await LanguageAvailability().supportedLanguages }
        let codes = found.map { language -> String in
            let id = language.minimalIdentifier
            return id == "zh" ? "zh-hans" : Planner.canonical(id)
        }
        return Set(codes).sorted()
    }()

    static func translate(_ text: String, _ pair: LanguagePair) -> Outcome {
        guard #available(macOS 26.0, *) else { return .unsupported }
        let source = Locale.Language(identifier: identifier(pair.from))
        let target = Locale.Language(identifier: identifier(pair.to))
        return wait {
            switch await LanguageAvailability().status(from: source, to: target) {
            case .installed:
                do {
                    let session = TranslationSession(installedSource: source, target: target)
                    return .translated(try await session.translate(text).targetText)
                } catch {
                    return .failed(error.localizedDescription)
                }
            case .supported: return .notDownloaded
            default: return .unsupported
            }
        }
    }

    private final class Box<Value> { var value: Value? }

    /// Runs async work to completion from this synchronous program.
    private static func wait<T>(_ work: @escaping () async -> T) -> T {
        let box = Box<T>()
        let done = DispatchSemaphore(value: 0)
        Task.detached {
            box.value = await work()
            done.signal()
        }
        // Keep the main run loop turning in case the framework needs it.
        while done.wait(timeout: .now() + .milliseconds(10)) == .timedOut {
            RunLoop.current.run(mode: .default, before: Date())
        }
        return box.value!
    }
#else
    static let languages: [String] = []
    static func translate(_ text: String, _ pair: LanguagePair) -> Outcome { .unsupported }
#endif
}
