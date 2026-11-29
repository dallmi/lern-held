import AVFoundation
import WebKit

/// Native Sprachausgabe für die Web-Spiele (ersetzt die Web Speech API).
@MainActor
final class NativeSpeech: NSObject, AVSpeechSynthesizerDelegate {
    weak var webView: WKWebView?

    private let synthesizer = AVSpeechSynthesizer()
    private var ids: [ObjectIdentifier: Int] = [:]

    override init() {
        super.init()
        synthesizer.delegate = self
        synthesizer.usesApplicationAudioSession = true
    }

    // MARK: Stimmen

    /// Stimmen-Liste für JavaScript, beste Qualität zuerst. Damit findet die Auswahl-
    /// logik in index.html (sucht z. B. nach „Anna") automatisch die Premium-/Enhanced-
    /// Variante, falls auf dem Gerät geladen.
    static func voicesForJavaScript() -> [[String: Any]] {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { voice in
            if #available(iOS 17.0, *) {
                // Spaß-Stimmen („Bubbles", „Grandma" …) und Personal Voice ausschließen
                return !voice.voiceTraits.contains(.isNoveltyVoice)
                    && !voice.voiceTraits.contains(.isPersonalVoice)
            }
            return true
        }
        let sorted = voices.sorted { a, b in
            if a.quality.rawValue != b.quality.rawValue { return a.quality.rawValue > b.quality.rawValue }
            return a.name < b.name
        }
        let defaultLanguage = AVSpeechSynthesisVoice.currentLanguageCode()
        return sorted.map { voice in
            let suffix: String
            switch voice.quality {
            case .premium: suffix = " (Premium)"
            case .enhanced: suffix = " (Enhanced)"
            default: suffix = ""
            }
            return [
                "id": voice.identifier,
                "name": voice.name + suffix,
                "lang": voice.language,
                "isDefault": voice.language == defaultLanguage,
            ]
        }
    }

    // MARK: Befehle aus JavaScript

    func handle(_ body: [String: Any]) {
        switch body["cmd"] as? String {
        case "speak":
            speak(body)
        case "cancel":
            ids.removeAll()
            synthesizer.stopSpeaking(at: .immediate)
        case "pause":
            synthesizer.pauseSpeaking(at: .word)
        case "resume":
            synthesizer.continueSpeaking()
        default:
            break
        }
    }

    private func speak(_ body: [String: Any]) {
        guard let id = (body["id"] as? NSNumber)?.intValue else { return }
        let text = body["text"] as? String ?? ""
        let utterance = AVSpeechUtterance(string: text)

        if let voiceID = body["voice"] as? String, !voiceID.isEmpty,
           let voice = AVSpeechSynthesisVoice(identifier: voiceID) {
            utterance.voice = voice
        } else if let lang = body["lang"] as? String, !lang.isEmpty {
            utterance.voice = AVSpeechSynthesisVoice(language: lang)
        }

        let rate = (body["rate"] as? NSNumber)?.floatValue ?? 1
        let pitch = (body["pitch"] as? NSNumber)?.floatValue ?? 1
        let volume = (body["volume"] as? NSNumber)?.floatValue ?? 1
        utterance.rate = Self.platformRate(fromWebRate: rate)
        utterance.pitchMultiplier = min(max(pitch, 0.5), 2.0)
        utterance.volume = min(max(volume, 0), 1)

        ids[ObjectIdentifier(utterance)] = id
        synthesizer.speak(utterance)
    }

    /// Gleiche Umrechnung wie Safari/WebKit: Web 1.0 = iOS-Standardtempo.
    static func platformRate(fromWebRate rate: Float) -> Float {
        let r = max(rate, 0.1)
        let mapped: Float
        if r < 1 {
            mapped = r * AVSpeechUtteranceDefaultSpeechRate
        } else {
            mapped = AVSpeechUtteranceDefaultSpeechRate
                + (r - 1) * (AVSpeechUtteranceMaximumSpeechRate - AVSpeechUtteranceDefaultSpeechRate)
        }
        return min(max(mapped, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
    }

    // MARK: Rückmeldungen an JavaScript

    private func send(_ utterance: AVSpeechUtterance, _ type: String, finished: Bool) {
        let key = ObjectIdentifier(utterance)
        guard let id = ids[key] else { return }
        if finished { ids[key] = nil }
        webView?.evaluateJavaScript("window.__lernheldSpeechEvent && window.__lernheldSpeechEvent(\(id), '\(type)')")
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        Task { @MainActor in self.send(utterance, "start", finished: false) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.send(utterance, "end", finished: true) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        // JavaScript meldet Abbrüche bereits selbst; hier nur aufräumen.
        Task { @MainActor in self.ids[ObjectIdentifier(utterance)] = nil }
    }
}
