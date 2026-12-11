import CoreServices
import DictCore
import Foundation

/// A dictionary that is enabled in Dictionary.app.
struct ActiveDictionary {
    let name: String
    let pairs: [LanguagePair]
    let reference: AnyObject
}

/// Access to individual dictionaries through PRIVATE Dictionary Services
/// functions. They are undocumented and may change in any macOS release, so
/// they are resolved at run time and every failure yields an empty list; the
/// caller then falls back to the public API.
enum PrivateDictionaryServices {
    private typealias CopyAvailable = @convention(c) () -> Unmanaged<CFSet>?
    private typealias GetString = @convention(c) (AnyObject) -> Unmanaged<CFString>?
    private typealias GetArray = @convention(c) (AnyObject) -> Unmanaged<CFArray>?
    private typealias CopyDefinition =
        @convention(c) (AnyObject, CFString, CFRange) -> Unmanaged<CFString>?

    private static let handle = dlopen(
        "/System/Library/Frameworks/CoreServices.framework/CoreServices", RTLD_NOW)

    private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
        dlsym(handle, name).map { unsafeBitCast($0, to: type) }
    }

    /// Active dictionaries in the user's order of preference.
    static let active: [ActiveDictionary] = {
        guard let copyAvailable = symbol("DCSCopyAvailableDictionaries", as: CopyAvailable.self),
              let getIdentifier = symbol("DCSDictionaryGetIdentifier", as: GetString.self),
              let getName = symbol("DCSDictionaryGetName", as: GetString.self),
              let getLanguages = symbol("DCSDictionaryGetLanguages", as: GetArray.self),
              let available = copyAvailable()?.takeRetainedValue() as NSSet?
        else { return [] }

        let order = UserDefaults(suiteName: "com.apple.DictionaryServices")?
            .stringArray(forKey: "DCSActiveDictionaries") ?? []

        var found: [String: ActiveDictionary] = [:]
        for item in available {
            let reference = item as AnyObject
            guard let id = getIdentifier(reference)?.takeUnretainedValue() as String?,
                  order.contains(id),
                  let name = getName(reference)?.takeUnretainedValue() as String?
            else { continue }
            let languages = getLanguages(reference)?.takeUnretainedValue()
                as? [[String: Any]] ?? []
            let pairs = languages.compactMap { entry -> LanguagePair? in
                guard let from = entry["DCSDictionaryIndexLanguage"] as? String,
                      let to = entry["DCSDictionaryDescriptionLanguage"] as? String
                else { return nil }
                return LanguagePair(from: from, to: to)
            }
            found[id] = ActiveDictionary(name: name, pairs: Language.corrected(pairs),
                                         reference: reference)
        }
        return order.compactMap { found[$0] }
    }()

    static func definition(of term: String, in dictionary: ActiveDictionary) -> String? {
        guard let copy = symbol("DCSCopyTextDefinition", as: CopyDefinition.self) else { return nil }
        let range = CFRange(location: 0, length: term.utf16.count)
        return copy(dictionary.reference, term as CFString, range)?.takeRetainedValue() as String?
    }
}
