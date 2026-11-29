import SwiftUI
import WebKit

/// Zeigt die Lern-Held-Spiele (index.html aus dem App-Bundle) bildschirmfüllend an.
struct GameWebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let coordinator = context.coordinator

        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(BundleSchemeHandler(), forURLScheme: BundleSchemeHandler.scheme)
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.suppressesIncrementalRendering = true          // kein halb gezeichnetes Menü beim Start

        let content = config.userContentController
        content.add(WeakMessageHandler(coordinator), name: "lernheld")
        content.addUserScript(WKUserScript(
            source: Coordinator.bridgeScript(storage: coordinator.storage.snapshot),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        ))
        content.addUserScript(WKUserScript(
            // App-Feeling: kein Lupen-/Kontextmenü bei langem Drücken
            source: """
            (function(){var s=document.createElement('style');
            s.textContent='*{-webkit-touch-callout:none!important}';
            document.documentElement.appendChild(s);})();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        ))

        let webView = WKWebView(frame: .zero, configuration: config)
        let background = UIColor(named: "LaunchBackground") ?? .black
        webView.isOpaque = false
        webView.backgroundColor = background
        webView.scrollView.backgroundColor = background
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsLinkPreview = false
        webView.allowsBackForwardNavigationGestures = false
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        webView.accessibilityIdentifier = "gameWebView"
        #if DEBUG
        if #available(iOS 16.4, *) { webView.isInspectable = true }   // Safari ▸ Entwickler
        #endif

        coordinator.webView = webView
        coordinator.speech.webView = webView
        webView.load(URLRequest(url: BundleSchemeHandler.startURL))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    // MARK: - Coordinator

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        let speech = NativeSpeech()
        let storage = PersistentStorage()
        weak var webView: WKWebView?

        static func bridgeScript(storage: [String: String]) -> String {
            guard let url = Bundle.main.url(forResource: "NativeBridge", withExtension: "js"),
                  let template = try? String(contentsOf: url, encoding: .utf8)
            else { return "" }
            return template
                .replacingOccurrences(of: "__LH_VOICES__", with: json(NativeSpeech.voicesForJavaScript()))
                .replacingOccurrences(of: "__LH_STORAGE__", with: json(storage))
        }

        private static func json(_ value: Any) -> String {
            guard let data = try? JSONSerialization.data(withJSONObject: value),
                  let string = String(data: data, encoding: .utf8)
            else { return "null" }
            // U+2028/2029 sind in JSON erlaubt, in älterem JavaScript aber Zeilenumbrüche
            return string
                .replacingOccurrences(of: "\u{2028}", with: "\\u2028")
                .replacingOccurrences(of: "\u{2029}", with: "\\u2029")
        }

        // Nachrichten aus JavaScript
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any] else { return }
            switch body["type"] as? String {
            case "speech": speech.handle(body)
            case "storage": storage.handle(body)
            default: break
            }
        }

        // Nur die eigenen, mitgelieferten Seiten – keine Links ins Internet (Kinder-App).
        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let scheme = navigationAction.request.url?.scheme?.lowercased()
            decisionHandler(scheme == BundleSchemeHandler.scheme || scheme == "about" ? .allow : .cancel)
        }

        // Falls iOS den Web-Prozess im Hintergrund beendet: einfach neu laden.
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            webView.load(URLRequest(url: BundleSchemeHandler.startURL))
        }

        // window.open / target=_blank ignorieren
        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            nil
        }

        // alert() / confirm() aus den Spielen (z. B. „Statistik wirklich zurücksetzen?")
        func webView(_ webView: WKWebView,
                     runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping () -> Void) {
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
            present(alert, from: webView, fallback: completionHandler)
        }

        func webView(_ webView: WKWebView,
                     runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (Bool) -> Void) {
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(title: "OK", style: .destructive) { _ in completionHandler(true) })
            present(alert, from: webView) { completionHandler(false) }
        }

        func webView(_ webView: WKWebView,
                     runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {
            let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            alert.addTextField { $0.text = defaultText }
            alert.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(nil) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak alert] _ in
                completionHandler(alert?.textFields?.first?.text)
            })
            present(alert, from: webView) { completionHandler(nil) }
        }

        private func present(_ alert: UIAlertController, from webView: WKWebView, fallback: () -> Void) {
            var top = webView.window?.rootViewController
            while let presented = top?.presentedViewController { top = presented }
            guard let presenter = top else { fallback(); return }
            presenter.present(alert, animated: true)
        }
    }
}

/// Verhindert einen Retain-Zyklus (WKUserContentController hält Handler stark).
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}
