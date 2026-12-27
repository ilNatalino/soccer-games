import SwiftUI

/// The rules of the second game (see .scratch/identikit/spec.md): up by itself the first time, then from the link under the challenge.
struct PlayerHowToPlayView: View {
    /// Every key of the game starts like this, the mark of the panel too.
    static func isNeeded(_ defaults: UserDefaults = .standard) -> Bool {
        !defaults.dictionaryRepresentation().keys.contains { $0.hasPrefix("giocatore:") }
    }

    static func markSeen(_ defaults: UserDefaults = .standard) { defaults.set(true, forKey: "giocatore:come-si-gioca") }

    var body: some View {
        HowToPlayPanel {
            HowToPlayStep("Ogni giorno le statistiche di un calciatore in una stagione di Serie A. Indovina chi è.") {
                Image(systemName: "person.fill.questionmark").howToPlayIcon()
            }
            HowToPlayStep("Scegli il giocatore dall'elenco. Hai sei tentativi.") {
                Image(systemName: "text.magnifyingglass").howToPlayIcon()
            }
            HowToPlayStep("A ogni errore scopri un indizio: piede, età, nazionalità, numero di maglia e squadra.") {
                Image("TileBall").resizable().scaledToFit()
            }
        }
    }
}
