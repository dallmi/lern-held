import AVFoundation
import SwiftUI

@main
struct LernHeldApp: App {
    init() {
        AudioSessionConfigurator.configure()
    }

    var body: some Scene {
        WindowGroup {
            GameView()
        }
    }
}

struct GameView: View {
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GameWebView()
            .ignoresSafeArea()                       // Web-Inhalt nutzt selbst env(safe-area-inset-*)
            .background(Color("LaunchBackground").ignoresSafeArea())
            .statusBarHidden(true)
            .persistentSystemOverlays(.hidden)       // Home-Balken dezent ausblenden
            .onChange(of: scenePhase) { phase in
                if phase == .active { AudioSessionConfigurator.configure() }
            }
    }
}

enum AudioSessionConfigurator {
    /// `.playback`: Töne und gesprochene Anweisungen sind auch dann hörbar, wenn der
    /// Lautlos-Schalter an ist – bei einer Lern-App für Kinder, die nicht lesen können,
    /// ist die Sprachausgabe zentral. Die Lautstärke regelt man über die Tasten.
    static func configure() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.duckOthers])
            try session.setActive(true)
        } catch {
            #if DEBUG
            print("AudioSession: \(error)")
            #endif
        }
    }
}
