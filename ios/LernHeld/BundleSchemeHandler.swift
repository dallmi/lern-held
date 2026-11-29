import Foundation
import UniformTypeIdentifiers
import WebKit

/// Liefert die mitgelieferten Web-Dateien (index.html, …) unter `lernheld://app/…` aus.
///
/// Warum kein `file://`? Ein eigenes Schema gibt der Seite eine feste, saubere Herkunft
/// (Origin). Dadurch bleibt `localStorage` zuverlässig erhalten und Web-APIs verhalten
/// sich wie auf einer normalen Webseite – alles ohne Internet.
final class BundleSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "lernheld"
    static let host = "app"
    static let startURL = URL(string: "\(scheme)://\(host)/index.html")!

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else {
            urlSchemeTask.didFailWithError(URLError(.badURL))
            return
        }

        var name = url.path
        if name.isEmpty || name == "/" { name = "/index.html" }
        name.removeFirst() // führenden "/" entfernen

        // Nur flache Dateinamen aus dem App-Bundle – keine Unterordner, kein "..".
        guard !name.contains("/"), !name.contains(".."),
              let fileURL = Bundle.main.url(forResource: name, withExtension: nil),
              let data = try? Data(contentsOf: fileURL)
        else {
            respond(urlSchemeTask, url: url, status: 404, mime: "text/plain", data: Data())
            return
        }

        respond(urlSchemeTask, url: url, status: 200, mime: Self.mimeType(for: fileURL), data: data)
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {
        // Alles wird synchron beantwortet – nichts abzubrechen.
    }

    private func respond(_ task: WKURLSchemeTask, url: URL, status: Int, mime: String, data: Data) {
        let headers = [
            "Content-Type": mime,
            "Content-Length": String(data.count),
            "Cache-Control": "no-cache",
        ]
        guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers) else {
            task.didFailWithError(URLError(.cannotParseResponse))
            return
        }
        task.didReceive(response)
        task.didReceive(data)
        task.didFinish()
    }

    static func mimeType(for url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "html", "htm": return "text/html; charset=utf-8"
        case "js": return "text/javascript; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "json", "webmanifest": return "application/json"
        case "svg": return "image/svg+xml"
        default:
            return UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        }
    }
}
