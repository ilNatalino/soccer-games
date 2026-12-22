# Riepilogo della sfida — piano

**Spec:** [spec.md](spec.md) · **Branch:** `feature/trofei`, perché usa i suoi gagliardetti

## Vincoli

- iOS 17, solo iPhone, nessuna dipendenza nuova, solo app.
- Nessun salvataggio nuovo: la fila si rilegge dai file delle sfide e dai tentativi, con `GameState`.
- I gagliardetti dei trofei non cambiano di un pixel.
- Testi, fasce e colori: quelli della spec e dell'[immagine 6D](gagliardetto-6d.png).

## Da tenere d'occhio

- Sfida lasciata a metà: niente numero parziale nella fila.
- Giorno senza file, o con un file rovinato: contorno vuoto, gli altri restano.
- App riaperta il giorno dopo su una sfida passata: «oggi» deve spostarsi.
- Fine sfida: lo scorrimento deve mostrare il riepilogo intero, anche se la fila si riempie subito dopo.
- Testo grande e schermi stretti: gagliardetto e numeri non si toccano, i numeri non vanno a capo a metà parola.
- Squadra senza palette: gagliardetto grigio, non vuoto.

## Task 1 — Calcolo

**File:** `MissingXI/GameState.swift`, `MissingXI/FrontPageView.swift` (solo il nome), `MissingXITests/ChallengeTests.swift`

**Interfaccia:**

- `GameState.recap: (headline: String, quote: String, level: Int)` al posto di `frontPage`; `level` usa la scala di `PennantView`: 0 semplice, 1 bronzo, 2 argento, 4 tricolore.
- `GameState.firstTries: Int`.
- `GameState.concluded(on days: [String], in folder: URL = ChallengeFiles.folder, defaults: UserDefaults = .standard) -> [String: GameState]`, per data.

**Passi:**

- [x] Test: fasce con il livello, primo colpo, solo le sfide concluse.
- [x] Vederli fallire, scrivere il codice, vederli passare.

## Task 2 — Gagliardetto della sfida

**File:** `MissingXI/TrophiesView.swift`

**Interfaccia:** `PennantView(_ game: GameState?, bare: Bool = false)`. Con `nil` è una sfida non conclusa; `bare` è quello piccolo della fila.

- [x] `Field.result`: numero grande e «su 11», bordo semplice al livello 0, niente stelle.
- [x] `bare`: senza asta, cordino, nappe e «su 11».
- [x] Bacheca confrontata prima e dopo.

## Task 3 — Riepilogo

**File:** `MissingXI/RecapView.swift` (nuovo, al posto di `FrontPageView.swift`), `MissingXI/ChallengeView.swift`, `MissingXI/MissingXIApp.swift`, `MissingXITests/ChallengeTests.swift`

**Interfaccia:** `RecapView(state: GameState, days: [String], arriving: Bool)`; `ChallengeView(challenge:days:)`. `days` sono i giorni del calendario, oggi per primo.

- [x] Test: i sette giorni della fila a cavallo della mezzanotte italiana, «oggi» e i nomi dei giorni.
- [x] Vista, ingresso, testo grande, VoiceOver.
- [x] Simulatore: tutti i casi in fondo alla spec.

## Task 4 — Pagine e glossario

**File:** `public/supporto.html`, `CONTEXT.md`, le altre spec che descrivono il giornale nell'app

## Chiusura

- [x] Tutti i test dell'app, build del sito.
- [ ] Su un iPhone reale: l'ingresso all'11 su 11.
