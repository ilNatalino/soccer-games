# Trofei — piano

**Spec:** [spec.md](spec.md) · **Branch:** `feature/trofei`, parte da `feature/streak` (serve il suo record)

## Vincoli

- iOS 17, solo iPhone, nessuna dipendenza nuova, solo app.
- Nessun salvataggio nuovo: i trofei si ricalcolano dai file delle sfide e dai tentativi.
- I tentativi si leggono con `GameState`, che scarta già i salvataggi rovinati e tiene i nomi di quando si è giocato.
- Club per `team_id`, giocatori per `player_id`.
- Testi, soglie e colori: quelli della spec e dell'[immagine 8A](gagliardetti-8a.png).

## Da tenere d'occhio

- Streak che *eguaglia* il vecchio record: il gagliardetto c'era già, non va annunciato di nuovo.
- Sfida conclusa e riaperta: niente «Nuovo gagliardetto».
- Nome corretto nel file dopo che si è giocato: il titolare resta indovinato.
- File di una sfida rovinato: si salta, gli altri contano.
- Anni di sfide sul telefono: la bacheca deve aprirsi senza attesa.

## Task 1 — Calcolo

**File:** `MissingXI/Trophies.swift` (nuovo), `MissingXI/GameState.swift`, `MissingXITests/TrophiesTests.swift` (nuovo)

**Interfaccia:**

- `Trophies(_ challenges: [Challenge], record: Int, defaults: UserDefaults = .standard)`, con `clubs: [Levelled]`, `goals: [Levelled]`, `feats: [Feat]`.
- `Trophies.Levelled`: `id`, `name`, `count`, `thresholds`, `shirt`; calcolati `level` (0 = chiuso), `next`, `progress` («47 di 50», «52, completo»).
- `Trophies.Feat`: `id`, `name`, `how`, `won`.
- `nearest: Levelled?`; `new(since: Trophies) -> [String]` («Portieri, argento», «Saracinesca»).
- `Trophies.concluded(_ state: GameState) -> (new: [String], nearest: Levelled?)` per la prima pagina.
- `GameState.justConcluded: Bool` e `recordBefore: Int`; `justWon` diventa calcolato.

**Passi:**

- [x] Test, uno per regola della spec: soglie esatte dei nove trofei a livelli; rivelati esclusi; sfida passata e non conclusa inclusa; trequartista tra i centrocampisti; stesso giocatore in due sfide = 1 per il club e 2 per il totale; Giramondo, Fedelissimo, Saracinesca, Zona Cesarini, Manita; Occhio di falco sì con 30 e no con 31; «Internazionale» e «Inter» un club solo con il nome nuovo; «Ci sei quasi» e la parità; streak mai in «Ci sei quasi»; trofei nuovi solo della sfida conclusa; record eguagliato non annunciato; nome corretto nel file.
- [x] Vederli fallire, scrivere il calcolo, vederli passare.
- [x] Misurare il calcolo con tre anni di sfide giocate: 0,23 secondi nel simulatore, file compresi.

## Task 2 — Bacheca

**File:** `MissingXI/TrophiesView.swift` (nuovo), `MissingXI/PitchView.swift`, `MissingXI/MissingXIApp.swift`

- [x] Il disegno del motivo esce da `ShirtView` e diventa `GraphicsContext.paint(_ shirt:in:)`, usato da maglia e gagliardetto.
- [x] `PennantView`: bordo, frangia, nappe, stelle e contenuto in un `Canvas`, con le misure di 8A.
- [x] `TrophiesView`: le cinque sezioni della spec. Colonne adattive: 4 e 3 per riga con il testo normale, meno con il testo grande.
- [x] `StreakBadge` diventa il collegamento alla bacheca e resta visibile in alto a destra dentro la bacheca.
- [x] Simulatore: bacheca vuota, a metà e piena, testo grande, etichette di VoiceOver.

## Task 3 — Prima pagina

**File:** `MissingXI/FrontPageView.swift`

- [x] Righe «Nuovo gagliardetto: …» e «Ci sei quasi: …», ognuna apre la bacheca.
- [x] Simulatore: sfida conclusa, sfida riaperta, tocco sulla riga.

## Task 4 — Pagine e glossario

**File:** `public/supporto.html`, `CONTEXT.md`; `public/privacy.html` solo da rileggere

## Task 5 — Pop-up in tempo reale

Richiesto dopo la prima prova: sostituisce le righe «Nuovo gagliardetto» del Task 3 e toglie `Trophies.concluded`, `justConcluded` e `recordBefore` del Task 1.

**File:** `MissingXI/TrophyPopup.swift` (nuovo), `MissingXI/GuessView.swift`, `MissingXI/Trophies.swift`, `MissingXI/FrontPageView.swift`

- [x] Test nome per nome: cosa sblocca ogni tentativo, niente per i trofei vecchi e per il record eguagliato.
- [x] `GuessView` conta i trofei prima e dopo un nome giusto; `TrophyPopup` li mostra in una finestra sopra il pannello.
- [x] Simulatore: due trofei in fila, pannello aperto, tocchi sotto il pop-up, «Riduci movimento», testo grande.

## Chiusura

- [x] Tutti i test dell'app, build del sito, confronto della bacheca con l'immagine 8A.
- [ ] Soglie provate su salvataggi veri, su un iPhone reale.
