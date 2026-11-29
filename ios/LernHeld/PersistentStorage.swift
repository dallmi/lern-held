import Foundation

/// Sicherungskopie der "lernheld-*"-Einträge aus localStorage im App-Speicher
/// (Sammel-Album, Statistik, Ton-Einstellung, Spielzeit-Wecker).
@MainActor
final class PersistentStorage {
    private let defaults = UserDefaults.standard
    private let key = "webLocalStorage"

    var snapshot: [String: String] {
        defaults.dictionary(forKey: key) as? [String: String] ?? [:]
    }

    func handle(_ body: [String: Any]) {
        var data = snapshot
        switch body["op"] as? String {
        case "set":
            guard let k = body["key"] as? String, let v = body["value"] as? String else { return }
            data[k] = v
        case "remove":
            guard let k = body["key"] as? String else { return }
            data[k] = nil
        case "clear":
            data.removeAll()
        default:
            return
        }
        defaults.set(data, forKey: key)
    }
}
