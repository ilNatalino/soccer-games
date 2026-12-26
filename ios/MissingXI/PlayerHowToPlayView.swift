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
            HowToPlayStep("Ogni giorno la stagione di un calciatore di Serie A, raccontata dai numeri.") {
                Image(systemName: "person.fill.questionmark").howToPlayIcon()
            }
            HowToPlayStep("Prova a indovinarlo al primo colpo. Hai sei tentativi.") {
                Image(systemName: "1.circle.fill").howToPlayIcon()
            }
            HowToPlayStep("A ogni errore scopri un indizio: piede, età, nazionalità, numero di maglia e squadra.") {
                Image("TileBall").resizable().scaledToFit()
            }
        }
    }
}
