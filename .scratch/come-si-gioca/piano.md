# Scheda «Come si gioca» — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Obiettivo:** alla prima apertura una scheda spiega il gioco; poi si riapre da un link in fondo alla sfida.

**Architettura:** una vista nuova, `HowToPlayView`, tiene i testi e la regola della prima volta. `RootView` la presenta, sia a fine animazione sia dal link, così resta aperta anche se sotto cambia la sfida. Le caselle dell'esempio sono quelle di `GuessView`.

**Tecnologie:** Swift, SwiftUI, Swift Testing.

**Spec:** [spec.md](spec.md) · **Branch:** `feature/come-si-gioca`, da `main`

## Vincoli

- iOS 17, nessuna dipendenza nuova, solo app.
- Testi identici a quelli della spec.
- La chiave salvata è `missing-xi:come-si-gioca`. Ogni salvataggio del gioco comincia già con `missing-xi:`.
- `public/` si pubblica da solo quando arriva su `main`.
- I file nuovi entrano da soli nel progetto Xcode, che usa cartelle sincronizzate.

## Da tenere d'occhio

Casi che la spec non nomina; ognuno ha la sua prova nel task indicato.

1. Notifica toccata con la scheda aperta: deve portare alla sfida di oggi, quindi la scheda si chiude, come fa già la bacheca. (Task 2)
2. Tre link in fondo con il testo molto grande: in una riga non ci stanno più, devono andare in colonna. (Task 2)
3. Esempio sbagliato: i colori di ROSSI si calcolano con `evaluateGuess`, non si scrivono a mano. (Task 2)
4. Mezzanotte con la scheda aperta: la sfida sotto cambia e la scheda resta. (Task 2, perché la presenta `RootView`)

## Comandi

```bash
xcodebuild test -quiet -project ios/MissingXI.xcodeproj -scheme MissingXI -destination 'platform=iOS Simulator,name=iPhone 17e'
```

---

## Task 1 — La regola della prima volta

**File**

- Crea: `ios/MissingXI/HowToPlayView.swift`
- Test: `ios/MissingXITests/HowToPlayTests.swift`

**Interfaccia prodotta**

```swift
struct HowToPlayView: View {
    static func isNeeded(_ defaults: UserDefaults = .standard) -> Bool   // nessuna chiave «missing-xi:»
    static func markSeen(_ defaults: UserDefaults = .standard)
}
```

- [x] Scrivere i test, ognuno con un `UserDefaults(suiteName:)` nuovo:
  - `comesUpUntilItIsClosed`: `isNeeded` è vero, dopo `markSeen` è falso;
  - `staysAwayOnceAChallengeIsStarted`: dopo `GameState.select` di una maglia `isNeeded` è falso;
  - `staysAwayFromAStreakOfVersion11`: con `missing-xi:streak:v1` salvata `isNeeded` è falso.
- [x] Lanciarli e vederli fallire: `HowToPlayView` non esiste.
- [x] Scrivere le due funzioni.
- [x] Lanciarli e vederli passare. Commit.

## Task 2 — La scheda e il link

**File**

- Modifica: `ios/MissingXI/HowToPlayView.swift`, `ios/MissingXI/GuessView.swift`, `ios/MissingXI/MissingXIApp.swift`, `ios/MissingXI/ChallengeView.swift`

**Interfaccia usata:** `HowToPlayView.isNeeded`, `HowToPlayView.markSeen`, `evaluateGuess(answer:guess:)`, `ShirtView`, `LetterTile`.

- [x] In `GuessView.swift` togliere `private` a `LetterTile` e all'estensione di `Feedback` con i colori.
- [x] Scrivere il corpo di `HowToPlayView`: titolo, due righe con maglia «?» e dito, esempio, legenda, «Gioca» fermo in basso. La legenda è nascosta a VoiceOver. Il pannello è alto quanto il contenuto, misurato come in `ConcludeSheet`.
- [x] In `ChallengeView` aggiungere `howToPlay: () -> Void` e il pulsante «Come si gioca» prima di «Supporto». I tre link vanno in colonna quando non stanno in riga.
- [x] In `RootView`:
  - `@State private var explaining = false` e `.sheet(isPresented: $explaining, onDismiss:)`, che chiama `markSeen`;
  - finita la dissolvenza dell'animazione iniziale, `explaining = HowToPlayView.isNeeded()`;
  - un tocco sulla notifica mette `explaining = false`.
- [x] Compilare e lanciare tutti i test. Commit.
- [x] Provare nel simulatore le voci della sezione «Verifiche» della spec e i quattro casi qui sopra.

## Task 3 — La pagina Privacy

**File:** `public/privacy.html`

- [x] Nell'elenco «Cosa resta sul tuo dispositivo» l'ultima voce diventa: «nell'app, l'altezza della tastiera e se ti sono già stati mostrati la spiegazione del gioco e la proposta del promemoria.»
- [x] La data in alto è quella del giorno della modifica. Commit.

## Resta

- [ ] Su un iPhone reale: l'aggiornamento sopra la versione già giocata.
