# Identikit — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Obiettivo:** un secondo gioco quotidiano, giocabile sul sito e nell'app iPhone, con Missing XI identico a prima.

**Architettura:** uno script Python importa le stagioni e scrive in `src/players/` solo sfide complete, con i conti già fatti. Il sito le legge da lì, e la build le pubblica in `/giocatore/`. L'app scarica quei file accanto a quelli di Missing XI. Sito e app hanno ognuno la propria schermata e condividono i file pubblicati e i casi di prova della ricerca.

**Tecnologie:** Python 3 senza dipendenze, Vue 3 con TypeScript e Vite 8, Playwright, SwiftUI, Swift Testing.

**Spec:** [spec.md](spec.md) · **Ticket:** [issues/](issues/), uno per task con lo stesso numero · **Branch:** `feature/identikit`, da `main`

## Global Constraints

- Missing XI non cambia: regole, testi, salvataggi `missing-xi:*`, streak, trofei, promemoria e file in `/sfide/`. I test esistenti restano validi così come sono, tranne la riga indicata nel task 3.
- Nessuna dipendenza nuova: né npm, né Swift, né Python. iOS 17, solo iPhone. Python deve girare con la 3.9 e con la 3.12.
- I nomi tecnici sono neutri: cartella `/giocatore/`, chiavi `giocatore:…`, codice `player…`. «Identikit» compare solo nei testi visibili e nell'indirizzo `/identikit/`.
- I testi visibili sono quelli della spec, in italiano. I commenti nel codice sono in inglese e spiegano solo un perché che il codice non mostra.
- StrikerAPI si paga a chiamata: mai dai test, mai durante lo sviluppo. L'importazione vera la lancia chi coordina.
- Sei tentativi. Gli indizi escono sempre in quest'ordine: piede, età, nazionalità, maglia, squadra.
- Il salvataggio ha la stessa forma sul sito e nell'app. Chiave `giocatore:<player_id>:<stagione>:v1`, per esempio `giocatore:268703:2024-25:v1`. Contenuto `{"attempts": ["Moise Kean", null], "guessed": false}`, dove `null` è un «Passa». La sfida è conclusa con `guessed` vero o con sei tentativi.
- Commit con messaggi in inglese come quelli del repository e la riga `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. `git add` solo dei propri file, per nome. Niente push, merge o stash.

## Da tenere d'occhio

Casi che la spec non spiega; ognuno ha la sua prova nel task indicato.

1. Il nome giusto viene corretto nei dati dopo una vittoria: la sfida resta vinta, perché conta `guessed`. (Task 4 e 6)
2. Un nome già provato non è più nell'elenco: si legge ancora e la sfida riprende. (Task 4 e 6)
3. Mezzanotte mentre si scrive: il testo non finisce nella sfida nuova. (Task 4 e 6)
4. Due schede del browser sulla stessa sfida: prima di ogni invio si rilegge il salvataggio. (Task 4)
5. Spazi in più da un incolla o dal completamento automatico: ` Mateo  Retegui ` vale. (Task 2)
6. Un gioco non si scarica e l'altro sì: ognuno mostra il proprio stato. (Task 5)

## Comandi

```bash
python3 -m unittest tests/test_import_matches.py tests/test_import_players.py
npm run typecheck
CI=1 npx playwright test
xcodebuild test -quiet -project ios/MissingXI.xcodeproj -scheme MissingXI -destination 'platform=iOS Simulator,name=iPhone 17e'
```

Con `CI=1` Playwright avvia sempre il proprio server, e non prova per sbaglio quello di un'altra copia del progetto.

---

## Task 1 — Importare i calciatori

> Superato il 25 dicembre 2026: i dati vengono da Transfermarkt e non da StrikerAPI e Wikidata, e al posto di `penalties_missed` c'è `starts`. Valgono la [spec](spec.md#i-dati), il README e `scripts/import_players.py`.

**File**

- Crea: `scripts/import_players.py`, `tests/test_import_players.py`, `src/players/overrides.json` (con `{}`)
- Modifica: `scripts/import_matches.py`, solo per estrarre da `main()` la lettura della chiave in una funzione che usano entrambi gli script

**File prodotti dal comando**

| File | Contenuto |
|---|---|
| `data/players/<anno>.json` | Fatti grezzi di una stagione, con i candidati delle due fonti. L'anno è quello d'inizio, come in `data/strikerapi-seasons/` |
| `src/players/challenges.json` | Solo sfide complete. Chiave `268703:2024-25`, valore: i campi del file pubblicato nella spec, tranne `schema_version`, `date`, `shirt` e `names` |
| `src/players/names.json` | I nomi per i suggerimenti, ordinati senza badare agli accenti |
| `src/players/calendar.json` | `{"2027-01-04": "268703:2024-25"}` |
| `src/players/review.json` | Dubbi aperti: `{"268703:2024-25": {"name": "Mateo Retegui", "foot": "56% destro (36 destro, 28 sinistro)", "nationality": "Argentina, Italia"}}` |

`src/players/overrides.json` lo scrive una persona: `{"268703": {"foot": "destro", "nationality": "Italia"}, "268703:2024-25": {"jersey": "32"}}`. La prima chiave vale per tutte le stagioni, la seconda per una sola e ha la precedenza. Campi ammessi: `name`, `role` (difensore, centrocampista, attaccante), `foot` (destro, mancino, ambidestro), `nationality`, `birth_year`, `jersey`, `penalties_scored`, `penalties_missed`. Un campo o un valore non ammesso ferma il comando con un messaggio.

**Comando:** `python3 scripts/import_players.py [--seasons 2024 2023] [--key-file FILE]`. Con `--seasons` importa e poi pubblica. Senza, non usa né rete né chiave: rilegge `data/players/`, applica le correzioni, riscrive i file di `src/players/` e completa il calendario. Una stagione è ammessa dal 2012 in poi e solo se è finita: per il 2024 serve almeno il 1° luglio 2025.

**Risposte di StrikerAPI**, già verificate. Si chiamano con `request_data(tool, key, **params)` di `import_matches.py`, e il contenuto sta in `["data"]`.

| Chiamata | Crediti | Campi che servono |
|---|---|---|
| `get_leaders`: `stat` («goals», poi «assists»), `season`, `min_games=20`, `limit=100` | 5 | `leaders[]`: `player_id`, `name`, `position`, `team` («ATA/TOR» se le squadre sono due), `games`, `value` |
| `get_player`: `player_id` | 5 | `seasons[]`: `season`, `appearances`, `goals`, `assists`, `yellow_cards`, `red_cards` |
| `get_shot_map`: `player`, `season` | 10 | `shots[]`: `game_id`, `team_id`, `outcome` («goal» se è gol), `body_part` («right_foot», «left_foot», «header»…), `penalty` |
| `get_lineups`: `game_id` | 5 | `game.home` e `game.away`: `team_id`, `name`. `lineups[]`: `team_id`, `starting_xi`, `substitutes_used`, `unused_substitutes`, tutti con `player_id` e `jersey` |
| `GET https://mcp.strikerapi.com/v1/balance` | 0 | `data.credits_remaining` |

**Wikidata**, metodo già provato: 5 secondi in tutto. POST a `https://query-next.wikidata.org/sparql` con `Accept: text/tab-separated-values` e uno User-Agent generico, senza nomi del progetto o di persone. Quattro query, una per dato, lanciate insieme:

```sparql
SELECT DISTINCT ?i ?v WHERE { ?i p:P54/ps:P54 ?c . ?c wdt:P17 wd:Q38 . ?i wdt:P106 wd:Q937857 . … }
```

Al posto dei puntini: i nomi con `?i rdfs:label ?v FILTER(LANG(?v) IN ("en", "mul", "it"))`, la nascita con `?i wdt:P569 ?v`, la nazionale con `?i wdt:P1532 ?x . ?x rdfs:label ?v FILTER(LANG(?v)="it")`, il ruolo con lo stesso schema e `P413`. Servono i `PREFIX` espliciti di `wd`, `wdt`, `p`, `ps` e `rdfs`.

**Regole**

- Classifica: `(3 × gol + assist) / games` sull'unione delle due classifiche, dove chi manca da una vale 0. Le prime 20 righe con almeno 20 partite, senza `Goalkeeper` e senza «/» in `team`.
- Nomi: in tutti i file le lettere ø, đ, ð, ł, ı, æ, œ, þ, ß diventano o, d, d, l, i, ae, oe, th, ss, maiuscole comprese. Gli accenti restano. Per ogni `player_id` vale il nome della stagione più recente, o quello corretto a mano. `names.json` contiene tutti i nomi delle due classifiche di ogni stagione importata, e quindi sempre anche la risposta.
- Squadra: il `team_id` è quello dei tiri della stagione. Il nome viene dalla formazione, con «Internazionale» che diventa «Inter», «AC Milan» «Milan» e «AS Roma» «Roma».
- Ruolo: «attaccante» solo se `position` contiene `Forward` e Wikidata dà almeno un ruolo, tutti tra attaccante, centravanti, punta centrale, prima punta e seconda punta. Altrimenti è un dubbio.
- Piede: si contano i tiri di destro e di sinistro senza i rigori. Con almeno il 60% da una parte è destro o mancino, altrimenti è un dubbio.
- Profilo: se per la stagione non c'è una sola riga, la sfida resta fuori con un dubbio su `appearances`.
- Rigori: segnati quelli con `outcome` «goal», sbagliati tutti gli altri. Se i gol dei tiri sono diversi da quelli del profilo è un dubbio su `penalties_scored`.
- Anno di nascita e nazionalità: dal solo calciatore di Wikidata con lo stesso nome, senza accenti e con «-» uguale a uno spazio, e con un'età tra 16 e 45 anni in quella stagione. Se non è uno solo, o se le nazionali sono zero o più di una, è un dubbio.
- Maglia: finché mancano numeri si scarica la formazione della partita in cui hanno tirato più calciatori ancora senza numero. Al massimo tante formazioni quanti sono i calciatori della stagione. Una formazione che non c'è (`ValueError`) si salta.
- `age` è l'anno d'inizio della stagione meno l'anno di nascita. `bonus` è `3 × goals + assists − 0,5 × yellow_cards − red_cards − 3 × penalties_missed`. `bonus_per_game` è `bonus / appearances` con due decimali.
- Saldo: prima di ogni stagione, se `credits_remaining` meno il costo massimo di quello che manca è sotto 500, il comando si ferma senza spendere.
- Ripresa: il file della stagione si salva dopo ogni risposta pagata, e quello che c'è già non si richiede.
- Calendario: le date sono quelle di Missing XI, da −7 a +8 rispetto a oggi in Italia, scelte con `Random(today.toordinal())`. Una data già assegnata non cambia mai. Se nessuna sfida è adatta la data resta vuota e il comando lo dice. Con meno di 30 sfide da assegnare stampa una riga che comincia con `::warning::`, che GitHub mette in evidenza.

**Passi**

- [ ] Scrivere i test in `tests/test_import_players.py`, con `request_data` e Wikidata sostituiti e cartelle temporanee, come in `test_import_matches.py`:
  - `test_ranks_by_bonus_per_game`: portieri, «ATA/TOR» e 19 partite restano fuori;
  - `test_builds_the_example_of_the_spec`: Retegui 2024 con le correzioni di piede e nazionale dà `bonus` 79, `bonus_per_game` 2.19, `age` 25, `foot` «destro», 4 rigori segnati e 1 sbagliato;
  - `test_half_points`: 15 gol e 3 gialli danno 43.5;
  - `test_leaves_doubts_empty_and_says_why`, un caso per ogni dubbio della spec, omonimi compresi: la sfida non è in `challenges.json` e il campo è in `review.json`;
  - `test_overrides_close_a_doubt`, anche per una sola stagione, e `test_rejects_a_wrong_override` per campo, ruolo e piede sbagliati;
  - `test_plain_letters`: «Rasmus Højlund» diventa «Rasmus Hojlund», «Leão» resta «Leão»;
  - `test_a_finished_season_costs_nothing_again` e `test_resumes_after_an_error`, contando le chiamate;
  - `test_does_not_start_below_the_reserve`: nessuna chiamata a pagamento;
  - `test_fills_the_calendar`: 16 date, nessuna sfida ripetuta, stesso calciatore ad almeno 14 giorni, date esistenti intatte, avviso sotto le 30;
  - `test_without_seasons_needs_no_key_and_no_network`.
- [ ] Lanciarli e vederli fallire perché lo script non esiste.
- [ ] Scrivere lo script. Le regole stanno in funzioni senza rete né file, che i test chiamano direttamente.
- [ ] Lanciare anche `test_import_matches.py`, che passa senza modifiche. Commit.

---

## Task 2 — Pubblicare le sfide

**File**

- Crea: `src/player-challenge.ts`, `src/name-search.ts`, `src/letters.ts`, `src/team-colors.ts`, `tests/player-files.spec.ts`, `tests/name-search.spec.ts`, `tests/fixtures/name-search.json`
- Modifica: `src/challenge-files.ts`, `src/challenge.ts`, `src/strikerapi.ts`, `src/Game.vue`, `vite.config.ts`, `.github/workflows/fill-calendar.yml`

**Interfaccia usata:** i file di `src/players/` del task 1.

**Interfaccia prodotta**

```ts
// src/player-challenge.ts
export interface PlayerChallenge {
  player_id: string; name: string; season: string; role: string
  appearances: number; goals: number; penalties_scored: number; penalties_missed: number
  assists: number; yellow_cards: number; red_cards: number
  bonus: number; bonus_per_game: number
  foot: string; age: number; nationality: string; jersey: string
  team: { team_id: string; name: string }
}
export const playerNames: string[]
export function playerChallenge(date: string): PlayerChallenge | undefined

// src/name-search.ts
export function suggestions(text: string, names: string[]): string[]          // al massimo 5, nell'ordine di names
export function matchingName(text: string, names: string[]): string | undefined
```

- `src/team-colors.ts` riceve `ShirtPalette` e `teamColors` da `strikerapi.ts`, che li riesporta: i test di Missing XI li importano da lì. `src/letters.ts` riceve `letters` da `challenge.ts`. Serve perché `strikerapi.ts` porta con sé tutte le partite importate, e la pagina di Identikit non le deve scaricare.
- `playerFiles()` sta in `challenge-files.ts` accanto a `challengeFiles()`, e il plugin di `vite.config.ts` pubblica anche `giocatore/`.
- Ricerca: un nome si divide in parole a ogni carattere che non è una lettera, dopo aver tolto gli accenti. Il testo cercato, ridotto alle sole lettere con `letters`, deve coincidere con l'inizio delle parole unite a partire da una qualunque. `matchingName` vuole invece il nome intero.

**Passi**

- [ ] Scrivere `tests/fixtures/name-search.json`, che leggerà anche il test Swift, con questa forma e tutti gli esempi della spec, più: una lettera sola, più di cinque risultati, nessun risultato, un testo solo di simboli, spazi in più.

  ```json
  {
    "names": ["Ademola Lookman", "Charles De Ketelaere", "Lautaro Martínez", "Mateo Retegui"],
    "suggestions": [{ "text": "ret", "found": ["Mateo Retegui"] }],
    "matches": [{ "text": " mateo  retegui ", "name": "Mateo Retegui" }, { "text": "retegui", "name": null }]
  }
  ```
- [ ] Scrivere `tests/name-search.spec.ts` sul modello di `evaluate-guess.spec.ts`, vederlo fallire, scrivere `name-search.ts`, vederlo passare.
- [ ] Scrivere `tests/player-files.spec.ts` sul modello di `sfide.spec.ts`. Il calendario cambia ogni settimana, quindi i valori attesi si ricavano da `src/players/`: `index.json` elenca tutte e sole le date con una sfida presente, ogni file ha i campi della spec, `name` è in `names`, `shirt` è la palette della squadra o `null`. Vederlo fallire, scrivere `playerFiles()`, vederlo passare.
- [ ] Verificare che i file di `/sfide/` siano identici a prima, confrontando due build.
- [ ] Workflow: un passo «Completa il calendario di Identikit» dopo l'importazione, con `if: ${{ !cancelled() && steps.import.outcome != 'skipped' }}` e senza chiave. `src/players` si aggiunge ai file salvati e a quelli del risultato di prova.
- [ ] `npm run typecheck` e tutti i test del sito. Commit.

---

## Task 3 — Due giochi sul sito

**File**

- Crea: `identikit/index.html`, `src/player-main.ts`, `src/player.css`, `src/PlayerApp.vue`, `src/PlayerGame.vue`, `src/PlayerCard.vue`, `src/Masthead.vue`, `src/challenge-day.ts`, `tests/player-game.spec.ts`
- Modifica: `src/App.vue`, `src/ChallengeCalendar.vue`, `src/Game.vue`, `src/team-colors.ts`, `src/style.css`, `vite.config.ts`

**Interfaccia usata:** `playerChallenge(date)` e `teamColors` del task 2.

**Interfaccia prodotta**

```ts
// src/challenge-day.ts — la logica dei giorni che oggi sta in App.vue, compresa la mezzanotte di Roma
export function useChallengeDay(): { today: Ref<string>; days: ComputedRef<string[]>; selectedDate: ComputedRef<string> }
// src/team-colors.ts — le variabili --shirt-* che oggi scrive Game.vue
export function shirtStyle(palette: ShirtPalette | undefined): Record<string, string | undefined>
```

- `Masthead.vue`: prop `game: 'missing-xi' | 'giocatore'`. Un `nav` con `aria-label="Giochi"` e due link, `/` e `/identikit/`, con `aria-current="page"` su quello aperto. I nomi accessibili sono «Missing XI, inizio» e «Identikit, inizio». Il secondo si scrive IDENTI**KIT**, con le stesse classi del primo.
- `PlayerCard.vue`: prop `challenge` e `revealed`. `PlayerGame.vue`: prop `challenge`; contiene figurina e indizi, e nel task 4 anche il gioco.
- `ChallengeCalendar.vue`: il link di «Oggi» porta alla pagina in cui ci si trova, non più sempre a `/`.
- In `tests/maglia.spec.ts` il test «si sceglie con la tastiera…» conta i tasti Tab dell'intestazione: tra «Missing XI, inizio» e il pulsante dei suoni ora c'è «Identikit, inizio». È l'unica modifica ammessa a un test esistente.
- La sfida demo di Missing XI (`?partita=demo`) resta com'è, senza cambio di giorno a mezzanotte.
- `identikit/index.html`: titolo «Identikit», descrizione «Indovina il calciatore di Serie A dai numeri della sua stagione. Una sfida al giorno.», i meta `og:` di titolo, descrizione e indirizzo, nessuna immagine.

**Aspetto**

- Figurina: riquadro bianco con bordo `#dce2e9` e angoli da 8px, come i pannelli di Missing XI. In alto la maglia `.shirt` con «?», poi ruolo in grassetto e «Stagione 2024-25» in grigio. Sotto sei numeri su tre colonne, grandi e in cifre tabellari, con l'etichetta sotto. In fondo una fascia `#112238` a tutta larghezza con «Bonus e malus» a sinistra, il totale in `#8fb7ff` e la media a destra.
- Indizi: cinque righe, etichetta a sinistra e valore a destra. Coperto è una casella grigia `#536176` con «?».
- Sul computer due colonne, con la figurina a sinistra e gli indizi a destra. Sotto i 760px una sola colonna.
- Numeri e virgole con `Intl.NumberFormat('it-IT')`. Il totale ha sempre il segno.

**Passi**

- [ ] Scrivere `tests/player-game.spec.ts`, sostituendo i tre file di `src/players/` con `page.route` come fa `calendario.spec.ts`. Prove: figurina con e senza rigori e con mezzi punti; frase letta dal lettore di schermo, uguale a quella della spec, e una con i singolari; calendario che resta in `/identikit/`; data senza sfida; mezzanotte italiana; intestazione a 320px senza scorrimento orizzontale; nessuna richiesta a `src/strikerapi`.
- [ ] Vederli fallire, realizzare, vederli passare.
- [ ] Aggiungere a `tests/player-files.spec.ts` che la build produce `identikit/index.html` e che i file della pagina non contengono le partite.
- [ ] Guardare le due pagine su computer e a 375px e 320px. Tutti i test del sito passano. Commit.

---

## Task 4 — Giocare sul sito

**File**

- Modifica: `src/PlayerGame.vue`, `src/player.css`, `tests/player-game.spec.ts`

**Interfaccia usata:** `suggestions`, `matchingName`, `playerNames`; da `sound.ts` `flips`, `cheer`, `groan`, `finalWhistle`.

- Il campo ha etichetta visibile «Chi è?» e segue il modello ARIA «combobox» con elenco: `role="combobox"`, `aria-expanded`, `aria-controls`, `aria-activedescendant`, opzioni con `role="option"`. L'aspetto maiuscolo e spaziato degli `input` di Missing XI qui non serve.
- Sul computer la zona per giocare (campo, «Invia», tentativo, «Passa») sta in cima alla colonna destra, sopra gli indizi, e l'elenco si apre sotto il campo. Sotto i 760px resta attaccata in fondo allo schermo mentre la pagina scorre, e l'elenco si apre sopra il campo. In tutti e due i casi l'elenco si sovrappone al resto della pagina.
- A sfida conclusa titolo e frase prendono il posto della zona per giocare. Sotto i 760px stanno invece in cima, sopra la figurina scoperta.
- Dopo un errore il campo si svuota e resta attivo, e una regione `aria-live="polite"` dice «Non è Moise Kean. Indizio: età 25 anni.». Dopo un «Passa» dice solo l'indizio. Le parole degli indizi sono: «piede destro», «età 25 anni», «nazionalità Italia», «maglia numero 32», «squadra Atalanta».
- Suoni: indizio scoperto `flips(['absent'], 0)`; indovinato al primo tentativo `finalWhistle(true)`, più tardi `cheer()`; nome rivelato `groan()`.
- A sfida conclusa il titolo riceve il fuoco, come in Missing XI, e gli indizi sono tutti scoperti.
- Un salvataggio illeggibile o di forma sbagliata si ignora, e un browser che non permette di salvare non ferma il gioco.

**Passi**

- [ ] Scrivere i test, vederli fallire: vittoria al 1°, al 3° e al 5° tentativo; sconfitta al sesto errore; «Passa» e «Mostra il nome»; ordine degli indizi; nome già provato non riproposto e non inviabile; frecce, invio ed esc; invio con un solo suggerimento; ripresa a metà e da conclusa; due schede; nome corretto dopo una vittoria; nome provato che non è più nell'elenco; salvataggio rotto; mezzanotte mentre si scrive; annuncio dopo un errore; movimento ridotto; a 320px l'elenco sta dentro lo schermo.
- [ ] Realizzare e vederli passare. Tutti i test del sito passano. Commit.
- [ ] Guardare una sfida intera su computer e a 375px.

---

## Task 5 — Due giochi nell'app

**File**

- Crea: `ios/MissingXI/PlayerChallenge.swift`, `ios/MissingXI/PlayerCard.swift`, `ios/MissingXI/PlayerChallengeView.swift`, `ios/MissingXI/GameScreen.swift`, `ios/MissingXITests/PlayerTests.swift`, `ios/MissingXITests/giocatore.json` (un file pubblicato vero)
- Modifica: `ios/MissingXI/MissingXIApp.swift`, `ios/MissingXI/Challenge.swift`, `ios/MissingXI/ChallengeView.swift`

**Interfaccia usata:** i file di `/giocatore/`, nella forma della spec.

**Interfaccia prodotta**

```swift
struct PlayerChallenge: Codable {           // i campi del file, con shirt: Challenge.Shirt?
    struct Clue { let label: String; let value: String; let spoken: String }   // «Età», «25 anni», «età 25 anni»
    var clues: [Clue] { get }               // cinque, nell'ordine in cui si scoprono
    var spokenCard: String { get }          // la frase della spec, con i singolari giusti
}
extension ChallengeFiles {
    static let playerFolder: URL            // Application Support/giocatore: la cartella ha lo stesso nome sul sito
}
```

- `RootView` diventa un `TabView` con «Missing XI» (`tshirt.fill`) e «Identikit» (`person.fill.questionmark`), con `@AppStorage("ultimo-gioco")` che vale «missing-xi» o «giocatore». Tiene quello che è di tutta l'app: oggi, animazione iniziale, download, mezzanotte, tocco sul promemoria.
- `GameScreen` è la parte uguale nei due giochi, scritta una volta sola: calendario, «Sfida non disponibile» con il motivo, barra del titolo con il pulsante dei suoni. Ogni gioco ha il proprio giorno scelto. Il titolo di Identikit è IDENTI**KIT**, con gli stessi colori di «MISSING **XI**».
- `ChallengeFiles.saved` e `sync` servono anche la seconda cartella. Le chiamate di oggi e i test esistenti restano validi senza modifiche.
- I due download partono insieme, e uno che fallisce non tocca l'altro. `Streak.shared.refresh()` e `Reminder.reschedule()` si chiamano negli stessi momenti di oggi.
- In fondo a Identikit ci sono Supporto e Privacy, come in Missing XI.
- L'aspetto della figurina è quello del sito. Con `dynamicTypeSize.isAccessibilitySize` i sei numeri vanno in colonna.

**Passi**

- [ ] Scrivere i test, vederli fallire: lettura di `giocatore.json`; file con campi in più e `shirt` nullo; frase letta uguale a quella della spec, e una con i singolari; ordine e testi degli indizi; numeri con virgola e segno; download delle due cartelle con una che fallisce; file salvati leggibili senza rete.
- [ ] Realizzare e vederli passare, insieme a tutti quelli esistenti. Commit.
- [ ] Guardare nel simulatore i due giochi, il testo più grande e l'avvio con ognuno dei due come ultimo usato.

---

## Task 6 — Giocare nell'app

**File**

- Crea: `ios/MissingXI/PlayerGame.swift`, `ios/MissingXI/NameSearch.swift`, `ios/MissingXITests/PlayerGameTests.swift`
- Modifica: `ios/MissingXI/PlayerChallengeView.swift`, `ios/MissingXI/PlayerCard.swift`

**Interfaccia usata:** `PlayerChallenge`, `letters(_:)`, `Sounds.shared.play`, `tests/fixtures/name-search.json`.

**Interfaccia prodotta**

```swift
@Observable final class PlayerGame {
    static let maxAttempts = 6
    init(challenge: PlayerChallenge, defaults: UserDefaults = .standard, play: @escaping (Cue) -> Void = { Sounds.shared.play($0) })
    private(set) var attempts: [String?]    // nil è «Passa»
    private(set) var guessed: Bool
    var finished: Bool { get }
    var discovered: Int { get }             // indizi scoperti, da 0 a 5
    func submit(_ name: String)
    func pass()
}
func suggestions(_ text: String, in names: [String]) -> [String]
func matchingName(_ text: String, in names: [String]) -> String?
```

- La barra per scrivere sta in un `safeAreaInset` in basso: suggerimenti, campo con «Invia», «Tentativo 3 di 6» e «Passa». La figurina e gli indizi scorrono dietro.
- Il campo ha la correzione automatica e i suggerimenti della tastiera spenti. Dopo un tentativo la tastiera resta aperta, a sfida conclusa si chiude e la schermata torna in cima, dove ci sono titolo e frase.
- Testi, suoni, annunci e risultati sono quelli del task 4. I suoni corrispondono a `.flips([.absent], stagger: 0)`, `.whistle(perfect: true)`, `.cheer` e `.groan`.

**Passi**

- [ ] Scrivere i test, vederli fallire: i casi condivisi della ricerca; ordine degli indizi; vittoria al 1°, 3° e 5° tentativo con titolo e frase; sesto errore; «Passa»; nome già provato rifiutato; ripresa a metà e da conclusa senza suoni; nome corretto dopo una vittoria; nome non più in elenco; salvataggio rotto ignorato; il JSON salvato uguale a quello dei Global Constraints; nessuna chiave `missing-xi:` scritta giocando.
- [ ] Realizzare e vederli passare, insieme a tutti gli altri. Commit.
- [ ] Guardare nel simulatore una vittoria e una sconfitta, su un iPhone recente e su un iPhone SE, con la tastiera aperta.

---

## Task 7 — Come si gioca nell'app

**File**

- Crea: `ios/MissingXI/PlayerHowToPlayView.swift`
- Modifica: `ios/MissingXI/HowToPlayView.swift`, `ios/MissingXI/GameScreen.swift`, `ios/MissingXI/MissingXIApp.swift`, `ios/MissingXI/PlayerChallengeView.swift`, `ios/MissingXITests/HowToPlayTests.swift`

**Interfaccia prodotta:** `PlayerHowToPlayView` con `isNeeded(_:)` e `markSeen(_:)`, come `HowToPlayView`. È necessaria finché non c'è nessuna chiave che comincia con `giocatore:`; quella che la segna come vista è `giocatore:come-si-gioca`.

- Titolo, scorrimento, pulsante «Gioca» e altezza del pannello sono gli stessi per le due schede: si estraggono da `HowToPlayView`, che resta identica a vedersi.
- Ogni scheda compare quando si apre il suo gioco, dopo l'animazione iniziale. Il tocco sul promemoria le chiude tutte.

**Passi**

- [ ] Aggiungere i test: serve finché non la si chiude; non serve dopo un tentativo; le chiavi di Missing XI non contano, e viceversa. Vederli fallire, realizzare, vederli passare insieme agli altri. Commit.
- [ ] Guardare nel simulatore la prima apertura da zero, l'aggiornamento di chi ha già giocato a Missing XI e la scheda con il testo più grande.

---

## Task 8 — Pagine e glossario

**File**

- Modifica: `public/privacy.html`, `public/supporto.html`, `CONTEXT.md`, `README.md`

- In Privacy l'elenco di cosa resta sul dispositivo dice «soltanto», quindi deve essere completo: tentativi di Identikit, spiegazione già vista, ultimo gioco aperto. La data è quella del giorno della modifica.
- In `CONTEXT.md` «Sfida» e «Tentativo» oggi sono definiti solo per Missing XI. Le voci nuove sono Figurina, Indizio, Bonus e malus, Passa.
- Il README racconta i comandi del task 1 così come funzionano davvero, e l'elenco «Prima di pubblicare» della spec.

**Passi**

- [ ] Scrivere i testi. Controllare ogni affermazione nel codice.
- [ ] Guardare le due pagine su computer e telefono. Commit.
