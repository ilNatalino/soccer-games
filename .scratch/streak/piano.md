# Streak giornaliera — piano

**Spec:** [spec.md](spec.md) · **Branch:** `feature/streak`

## Vincoli

- iOS 17, nessuna dipendenza nuova, solo app.
- Il salvataggio sta in `UserDefaults`, chiave `missing-xi:streak:v1`: streak, record, ultimo giorno vinto.
- Il giorno è quello di Roma (`ChallengeFiles.today`).

## Da tenere d'occhio

- Ultimo nome inviato un attimo prima di mezzanotte, con le lettere che finiscono di girare dopo: conta. Quindi si salva all'invio e si mostra alla fine dei flip.
- Chi torna dopo molti giorni: i file dei giorni saltati arrivano solo con il download, quindi la streak va ricalcolata anche dopo `sync`.
- Sfida di oggi già persa: VoiceOver non deve dire che è «da vincere».
- Permesso delle notifiche dato dopo la prima vittoria: l'avviso va riprogrammato in quel momento, perché prima iOS lo scarta.
- Avviso delle 20:00 con il telefono in un altro fuso: vale l'ora di Roma.

## Task 1 — Regole

**File:** `MissingXI/Streak.swift` (nuovo), `MissingXI/GameState.swift`, `MissingXI/Challenge.swift`, `MissingXITests/StreakTests.swift` (nuovo)

- [x] Test: due giorni di fila, giorno saltato, giorno senza sfida, sfida passata, nome rivelato, «Concludi», sfida vinta riaperta, numero mostrato solo dopo i flip.
- [x] `Streak`: `won(_ date:)`, `lost(_ date:)`, `refresh()`; in lettura `current`, `record`, `wonToday`.
- [x] `ChallengeFiles.savedDates(in:)` e `ChallengeFiles.day(after:)`.
- [x] `GameState` chiama `won` o `lost` dopo il salvataggio, `refresh` a fine flip.

## Task 2 — Avviso serale

**File:** `MissingXI/Reminder.swift`, `MissingXI/Streak.swift`, `MissingXI/ChallengeView.swift`, `MissingXITests/StreakTests.swift`

- [x] Test: programmato alla vittoria per la sfida successiva, tolto quando si perde, 20:00 di Roma d'inverno e d'estate, «1 giorno» al singolare.
- [x] `Reminder.streakNotice(days:date:)` crea la richiesta, `Reminder.scheduleStreak` la programma o la toglie.
- [x] Dopo il sì al promemoria `ChallengeView` chiama `Streak.shared.remind()`.

## Task 3 — Cosa si vede

**File:** `MissingXI/MissingXIApp.swift`, `MissingXI/FrontPageView.swift`

- [x] Fiamma e numero in alto a sinistra; `refresh` all'apertura, a mezzanotte e dopo `sync`.
- [x] Riga «Streak 5 giorni · Record 12» nella prima pagina, solo per la sfida di oggi.

## Task 4 — Pagine e glossario

**File:** `public/privacy.html`, `public/supporto.html`, `CONTEXT.md`

## Chiusura

- [x] Tutti i test dell'app, build del sito, prova nel simulatore di vittoria, sconfitta, sfida passata e avviso programmato.
- [ ] Mezzanotte con l'app aperta e arrivo dell'avviso delle 20:00, su un iPhone reale.
