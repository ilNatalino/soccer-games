# Streak, jolly e promemoria — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Obiettivo:** la streak conta le sfide concluse, i jolly coprono i giorni saltati, una sola notifica alle 19:00 nomina la partita e si spegne dalla bacheca.

**Architettura:** `Streak` salva l'ultimo giorno fatto e i jolly, e ricava ogni volta i giorni saltati dalle sfide sul telefono. `Reminder` costruisce i testi con una funzione pura e riscrive le notifiche dei 14 giorni successivi a ogni apertura e a ogni sfida conclusa. Le viste leggono solo questi due.

**Tecnologie:** Swift, SwiftUI, UserNotifications, Swift Testing.

**Spec:** [spec.md](spec.md) · **Branch:** `feature/streak-jolly`, da `release/1.1`

## Vincoli

- iOS 17, nessuna dipendenza nuova, nessun server, solo app.
- Testi identici a quelli della spec. Il titolo della notifica è «Missing XI».
- Il giorno è quello di Roma (`ChallengeFiles.today`).
- La chiave del salvataggio resta `missing-xi:streak:v1`: chi aggiorna dalla 1.1 non perde niente.
- `public/` si pubblica da solo quando arriva su `main`: il branch si unisce solo insieme all'uscita della nuova versione.
- I file nuovi entrano da soli nel progetto Xcode, che usa cartelle sincronizzate.

## Da tenere d'occhio

Casi che la spec non nomina; ognuno ha il suo test o la sua prova nel task indicato.

1. L'ultima maglia sbagliata o «Concludi» alzano il record: il trofeo «Record di streak» deve comparire anche lì. Oggi il pop-up parte solo con un nome giusto. (Task 3)
2. Giorni futuri non ancora scaricati: valgono come giorni da giocare, o la notifica direbbe viva una streak già persa. (Task 1)
3. Sfida di ieri conclusa stasera: la notifica di oggi deve restare. (Task 1)
4. App aperta dopo le 19:00: nessuna notifica per oggi, si parte da domani. (Task 2)
5. Promemoria acceso dalla bacheca prima di concludere la prima sfida: la domanda non deve comparire dopo. (Task 4)

## Comandi

Si compila una volta, poi si lanciano solo le suite toccate. Dopo ogni modifica al codice si ricompila.

```bash
xcodebuild build-for-testing -quiet -project ios/MissingXI.xcodeproj -scheme MissingXI -destination 'platform=iOS Simulator,name=iPhone 17e'
```

```bash
xcodebuild test-without-building -project ios/MissingXI.xcodeproj -scheme MissingXI -destination 'platform=iOS Simulator,name=iPhone 17e' -only-testing:MissingXITests/StreakTests
```

Punto di partenza, il 23 dicembre 2026: 67 test, tutti verdi.

---

## Task 1 — Regola della streak e jolly

**File**

- Modifica: `ios/MissingXI/Streak.swift`, `ios/MissingXI/GameState.swift` (`settleStreak`), `ios/MissingXI/MissingXIApp.swift` (`StreakBadge`), `ios/MissingXI/ChallengeView.swift` (via `Streak.shared.remind()`), `ios/MissingXI/Reminder.swift` (via `scheduleStreak` e `streakNotice`)
- Test: `ios/MissingXITests/StreakTests.swift`, `ios/MissingXITests/TrophiesTests.swift`

**Interfaccia prodotta**

```swift
@Observable final class Streak {
    enum Day { case open, done, perfect, empty }   // empty: conclusa senza nomi indovinati
    static let maxJokers = 2
    private(set) var current: Int, record: Int, jokers: Int
    private(set) var usedJokers: Int               // giorni coperti dall'ultima sfida fatta a oggi
    private(set) var day: Day                      // prende il posto di wonToday
    private(set) var earnedJoker: Bool             // guadagnato con la sfida di oggi
    init(defaults:, today:, dates:, changed: @escaping () -> Void = {})
    func concluded(_ date: String, guessed: Int, of total: Int)   // al posto di won e lost
    func refresh()
    func days(on day: String) -> Int               // streak viva quel giorno se non si gioca più
    func isConcluded(_ date: String) -> Bool
    var jokerNotice: String?
    var spokenLabel: String
}
```

`days(on:)` e `isConcluded` leggono il salvataggio, non ciò che è a schermo: servono prima della fine dei flip.

**Decisioni**

- In `Saved` si aggiungono `jokers: Int?`, `perfect: Bool?`, `earned: Bool?`, `lastConcluded: String?`. **Devono essere opzionali:** con un campo obbligatorio il salvataggio della 1.1 non si decodifica e la streak riparte da zero. `perfect` mancante vale `true`, perché nella 1.1 si vinceva solo con 11 su 11.
- `lastWin` tiene il nome ma vale «ultimo giorno fatto».
- Giorni saltati per il giorno `d`: le date di `dates()` più tutti i giorni di calendario da oggi in poi, comprese tra `lastWin` e `d`, estremi esclusi. Se sono al massimo quanti i jolly, la streak resta e i jolly calano; altrimenti streak 0 e jolly intatti. Con streak 0 non si usa nessun jolly.
- I jolly si scalano nel salvataggio solo in `concluded`. Prima si ricavano, quindi riaprire l'app non ne consuma altri.
- `concluded` ignora i giorni diversi da oggi e un giorno già concluso, altrimenti salva e chiama `changed`.
- `GameState.settleStreak` chiama `concluded` solo quando `remaining == 0`.

**Passi**

- [ ] **1. Test di `Streak`.** `World` ha le date dal 1° al 30 novembre 2026 e un contatore `changes`. L'aiuto `play(_ streak, days: ClosedRange<Int>, guessed: Int = 5)` conclude quei giorni e chiama `refresh`.

| Test | Attese |
|---|---|
| `concludedDaysAddUpAndSurviveARestart` | giorni 1–2: `current == 2`, `.done`, «Streak: 2 giorni, sfida di oggi fatta»; il 3: `.open`, «Streak: 2 giorni, sfida di oggi da concludere» |
| `elevenOutOfElevenIsPerfect` | `guessed: 11`: `.perfect`, «Streak: 1 giorno, sfida di oggi fatta con 11 su 11» |
| `noNameGuessedIsASkippedDay` | giorni 1–2, il 3 con 0 nomi: `.empty`, «Streak: 2 giorni», `isConcluded` vero; il 4: `current == 0`, `record == 2` |
| `aJokerComesEverySevenDaysUpToTwo` | al 7: 1 ed `earnedJoker`; all'8: 1 e non `earnedJoker`; al 14: 2; al 21: 2 e non `earnedJoker` |
| `aJokerCoversOneSkippedDayOnce` | giorni 1–7, poi il 9 dopo tre `refresh` e una riapertura: `current == 7`, `jokers == 0`, `usedJokers == 1`; fatta la sfida: 8, 0, 0 |
| `tooManySkippedDaysLeaveTheJokers` | giorni 1–7, poi il 10: `current == 0`, `jokers == 1`, `jokerNotice == nil`; fatta la sfida: `current == 1`, `jokers == 1` |
| `aDayWithNoChallengeUsesNoJoker` | giorni 1–7, manca l'8, il 9: `current == 7`, `jokers == 1` |
| `skippedDaysFoundByTheDownloadCount` | date solo fino al 7, il giorno 9: `usedJokers == 0`; aggiunte 8 e 9: `usedJokers == 1` |
| `aPastChallengeChangesNothing` | giorno 2 fatto, poi conclusa quella del giorno 1: valori uguali, `changes` non cresce |
| `aSaveOfVersion11IsKept` | `{"current":5,"record":9,"lastWin":"2026-11-21"}`: il 22 dà 5, 9 e 0 jolly; il 21 dà `.perfect` |
| `theDaysAheadCountAsToPlay` | giorni 1–14, date note solo fino al 15: `days(on:)` del 15, 16 e 17 è 14, del 18 è 0 |
| `theJokerNoticeSaysHowManyAreLeft` | i tre testi qui sotto; `nil` dopo aver concluso la sfida di oggi |

```
Un jolly ha salvato la tua streak. Te ne resta 1.
Un jolly ha salvato la tua streak. Non te ne restano.
2 jolly hanno salvato la tua streak. Non te ne restano.
```

- [ ] **2. Test con `GameState`.** Restano `elevenOutOfElevenCountsOnceEvenWhenReopened` e `theLastNameCountsWhenItIsSentAndShowsAfterTheFlips`. `theSixthErrorEndsItAtOnce` diventa `aRevealedNameResetsNothing`: dopo sei errori su Chivu `current == 1` e `day == .open`. `concludingEarlyEndsIt` diventa `concludingEarlyCountsWithAtLeastOneName`: con un nome indovinato `current == 2`, senza nomi `day == .empty`. Si tolgono i due test sull'avviso delle 20:00.
- [ ] **3. `TrophiesTests.aRecordRaisedIsNewAndARecordEqualledIsNot`.** Al posto di `streak.lost`, `dates` restituisce `["2026-12-04"]`: quel giorno risulta saltato. Attese invariate.
- [ ] **4. Vederli fallire**, scrivere il codice, vederli passare: `StreakTests`, `TrophiesTests`.
- [ ] **5. `StreakBadge`.** `.open` e `.empty`: `flame` bianca. `.done`: `flame.fill` `#ffb02e`. `.perfect`: `flame.fill` `#8fb7ff`.
- [ ] **6. Commit:** `feat(ios): count concluded days in the streak and cover skipped ones with jokers`

## Task 2 — Una notifica alle 19:00

**File**

- Modifica: `ios/MissingXI/Reminder.swift`, `ios/MissingXI/Streak.swift` (`shared`), `ios/MissingXI/MissingXIApp.swift` (`RootView`)
- Test: crea `ios/MissingXITests/ReminderTests.swift` e spostaci la suite `ReminderTests` di `ChallengeTests.swift`

**Usa:** `Streak.days(on:)`, `Streak.isConcluded(_:)`, `Streak.daysLabel(_:)`, `ChallengeFiles.saved(_:)`, `ChallengeFiles.day(after:)`.

**Interfaccia prodotta**

```swift
struct Notice: Equatable { let date: String; let body: String }
static func question(_ challenge: Challenge) -> String
static func notices(from today: String, tonight: Bool, challenge: (String) -> Challenge?, days: (String) -> Int) -> [Notice]
static func request(_ notice: Notice) -> UNNotificationRequest   // id "sfida-2026-11-22"
static func reschedule()                                         // al posto di scheduleDaily
```

**Decisioni**

- La domanda dipende dal giorno: giorni dal 1° gennaio 1970, modulo 4, nell'ordine porta, gol, attacco, 10. I due casi che possono mancare non sono vicini, quindi la riserva non esce mai due giorni di fila.
- «Chi ha segnato?» guarda solo i titolari della squadra da indovinare con `goals > 0`.
- `notices` copre oggi, se `tonight`, e i 14 giorni dopo. `tonight` è falso se la sfida di oggi è conclusa o se le 19:00 di Roma sono passate.
- `reschedule` aggiunge le notifiche del periodo e toglie per identificativo quelle senza testo, più `daily` e `streak` della 1.1. Non usa `removeAllPendingNotificationRequests`: lavora in modo asincrono e potrebbe togliere anche quelle appena aggiunte. Se la sfida di oggi è conclusa svuota anche il Centro Notifiche.
- Si chiama in `RootView` dopo `sync`, in `Reminder.accept` e da `Streak.shared` tramite `changed`.

**Passi**

- [ ] **1. Test.** La sfida di prova è quella del 22 novembre 2026; l'aiuto `challenge(_ date:, without:)` ne cambia la data e toglie i gol o il 10 dal JSON.

```swift
// theQuestionTurnsEveryDay
"2026-11-22": "chi aveva il 10?"      "2026-11-23": "chi c'era in porta?"
"2026-11-24": "chi ha segnato?"       "2026-11-25": "chi giocava in attacco?"
// aMissingAnswerHasASpareQuestion: il 22 senza 10 e il 24 senza gol
"quanti titolari ricordi?"
// theBodyNamesTheMatchAndTheLivingStreak, 23 novembre, streak 5, 1 e 0
"AC Milan-Inter 2009, formazione Inter: chi c'era in porta? Continua la tua streak di 5 giorni."
"AC Milan-Inter 2009, formazione Inter: chi c'era in porta? Continua la tua streak di 1 giorno."
"AC Milan-Inter 2009, formazione Inter: chi c'era in porta?"
// anUnknownDayHasAPlainBody, streak 0
"La sfida di oggi ti aspetta."
```

| Test | Attese |
|---|---|
| `oneNoticeADayForFourteenDays` | dal 22 con `tonight`: 15 date diverse, dal 22 novembre al 6 dicembre; senza: 14, dal 23 |
| `itRingsAtSevenInTheEveningInRome` | `2090-01-15` → `18:00Z`, `2090-07-15` → `17:00Z`, non ripetuta, titolo «Missing XI» |

- [ ] **2. Vederli fallire**, scrivere il codice, vederli passare: `ReminderTests`, `StreakTests`.
- [ ] **3. Simulatore.** Con la 1.1 installata e il promemoria accettato, aggiornare e controllare con `getPendingNotificationRequests` nel debugger: niente `daily` né `streak`, una sola notifica per giorno. Concludere la sfida: quella di oggi sparisce.
- [ ] **4. Commit:** `feat(ios): send one reminder at 19:00 that names the match`

## Task 3 — Streak e jolly a schermo

**File:** `ios/MissingXI/TrophiesView.swift`, `ios/MissingXI/ChallengeView.swift`, `ios/MissingXI/RecapView.swift`, `ios/MissingXI/GuessView.swift`, `ios/MissingXI/MissingXIApp.swift`; test in `ios/MissingXITests/TrophiesTests.swift`

**Usa:** `current`, `record`, `jokers`, `maxJokers`, `earnedJoker`, `jokerNotice`.

- [ ] **1. Test** `aLastWrongNameCanRaiseTheRecord`: due giorni fatti, il terzo con dieci nomi giusti e l'ultimo rivelato al sesto errore; i trofei nuovi dell'ultimo invio sono `["Record di streak, bronzo"]`.
- [ ] **2. Pop-up.** In `GuessView.send` il confronto prima e dopo si fa anche quando `state.remaining == 1`. In `ChallengeView` si fa attorno a `concludeEarly()`.
- [ ] **3. Bacheca.** Sezione «Streak» in cima, prima di «Ci sei quasi»: i tre numeri, «giorno» al singolare, «1 di 2», e la frase «Un jolly ogni 7 giorni di fila. Salva la streak se salti un giorno.» Con il testo molto grande i numeri vanno in colonna, come in `almost`. VoiceOver: «Streak: 5 giorni. Record: 12 giorni. Jolly: 1 di 2.»
- [ ] **4. Jolly usato.** In `ChallengeView`, sopra la partita, `jokerNotice` solo nella sfida di oggi.
- [ ] **5. Jolly guadagnato.** In `RecapView`, sotto i numeri, solo nella sfida di oggi e con `earnedJoker`: «Hai un jolly in più: salva la streak se salti un giorno.»
- [ ] **6.** Il suggerimento di VoiceOver sulla fiamma diventa «Apre streak, notifiche e trofei».
- [ ] **7. Simulatore:** le quattro fiamme, 0, 1 e 2 jolly, i due messaggi, il trofeo dopo «Concludi», testo grande e VoiceOver.
- [ ] **8. Commit:** `feat(ios): show the streak, the record and the jokers on the trophy wall`

## Task 4 — Sezione «Notifiche»

**File:** crea `ios/MissingXI/ReminderToggle.swift`; modifica `ios/MissingXI/Reminder.swift`, `ios/MissingXI/TrophiesView.swift`; test in `ios/MissingXITests/ReminderTests.swift`

**Interfaccia prodotta**

```swift
enum Permission { case notAsked, granted, denied }   // provvisorio ed effimero valgono granted
static let onKey = "missing-xi:reminder-on:v1"       // assente vale acceso
func isOn(_ permission: Permission) -> Bool          // granted e non spento
func turn(_ on: Bool, _ permission: Permission) async -> Bool   // true: vanno aperte le impostazioni di iOS
```

**Decisioni**

- `turn` segna sempre `askedKey`, così la domanda dopo la prima sfida non compare più.
- `notAsked`: chiama `accept()`. `granted`: salva la scelta e riprogramma. `denied`: salva «acceso», così al ritorno dalle impostazioni è già attivo, e restituisce `true`.
- `accept()` salva «acceso» quando iOS dice sì.
- Da spento, `reschedule` toglie tutto e non aggiunge niente.
- La vista rilegge il permesso quando compare e quando l'app torna attiva. Le impostazioni si aprono con `UIApplication.openNotificationSettingsURLString`.

**Passi**

- [ ] **1. Test**

| Test | Attese |
|---|---|
| `theSwitchFollowsThePermission` | `isOn`: mai chiesto `false`, dato `true`, negato `false` |
| `turningItOffIsRemembered` | `turn(false, .granted)`: `isOn(.granted) == false`, una riprogrammazione, nessuna apertura |
| `turningItOnAsksIOSOnlyOnce` | `turn(true, .notAsked)` con il sì: una richiesta, `isOn(.granted)`, e poi `shouldAsk() == false` |
| `aDeniedPermissionOpensTheSettings` | `turn(true, .denied)` restituisce `true` senza chiedere niente a iOS |

- [ ] **2. Vederli fallire**, scrivere il codice, vederli passare: `ReminderTests`.
- [ ] **3. Vista.** Sezione «Notifiche» subito dopo «Streak»: `Toggle` «Promemoria alle 19:00», sotto «Solo se non hai ancora concluso la sfida.» o, con il permesso negato, «Le notifiche sono bloccate nelle impostazioni di iOS.»
- [ ] **4. Simulatore:** i tre stati del permesso, il ritorno dalle impostazioni, spento e riacceso con le notifiche in attesa che spariscono e tornano.
- [ ] **5. Commit:** `feat(ios): turn the reminder on and off from the trophy wall`

## Task 5 — Pagine, glossario e altre spec

**File:** `public/privacy.html`, `public/supporto.html`, `CONTEXT.md`, `.scratch/trofei/spec.md`, `.scratch/app-ios/spec.md`

- [ ] **Privacy:** tra i dati sul dispositivo la streak con i giorni, il record, l'ultimo giorno fatto e i jolly, e la scelta sul promemoria; una sola notifica alle 19:00 ora italiana, che si spegne dalla bacheca o da iOS; data aggiornata.
- [ ] **Supporto:** «Come funziona la streak?» con la nuova regola, i jolly e i due colori della fiamma; «Come spengo il promemoria?» con la sezione «Notifiche».
- [ ] **Glossario:** «Streak» con la nuova regola e una voce «Jolly».
- [ ] **Spec vecchie:** l'obiettivo dei trofei e il promemoria delle 9:00 rimandano a questa spec.
- [ ] **Commit:** `docs: explain the jokers and the 19:00 reminder`

## Chiusura

- [ ] Tutti i test dell'app e, in parallelo, `npm run build`.
- [ ] Riletta della spec, sezione «Verifiche», una voce alla volta.
- [ ] Su un iPhone reale: arrivo alle 19:00, aggiornamento sopra la 1.1 con il promemoria già accettato, mezzanotte con l'app aperta.
- [ ] Numero di versione, unione a `main` e invio all'App Store: li decide Antonio.
