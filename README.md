# Gol Games

Due quiz di calcio per PC e telefono, ognuno con una sfida al giorno. In **Missing XI** ricordi gli undici titolari di una partita storica di Serie A, con sei tentativi Wordle per maglia. In **Identikit** indovini un calciatore dai numeri di una sua stagione, in sei tentativi.

## Avviare la prima prova

Servono Node.js 22.18+ (o 24+) e npm.

```sh
npm ci
npm run dev
```

Apri l’indirizzo `Local` stampato nel terminale sul PC. Sul telefono, collegato alla stessa rete Wi-Fi, apri l’indirizzo `Network`. Lascia il PC acceso e il comando in esecuzione; se il sistema chiede accesso alla rete locale, consentilo. Per fermare il server premi `Ctrl+C`.

All’indirizzo stampato si apre Missing XI; Identikit è allo stesso indirizzo seguito da `/identikit/`, per esempio `http://localhost:5173/identikit/`.

### Missing XI

Per provare subito il derby del 29 agosto 2009, aggiungi `/?partita=demo` all’indirizzo del gioco. Per giocare le sfide del calendario, importa le partite come descritto qui sotto.

Scegli una delle undici maglie e scrivi le lettere indicate dalla griglia. Gli spazi dei nomi composti sono già al loro posto. Ogni maglia ha sei tentativi e puoi cambiare titolare e ritrovare le righe già inviate. La risposta corretta o il sesto errore chiude la maglia e mostra il nome del titolare.

Quando tutte le maglie sono chiuse, il campo mostra gli undici titolari. Il riepilogo indica quanti ne hai indovinati e il totale dei tentativi inviati. Puoi anche scegliere «Concludi» per rivelare i titolari rimasti e vedere il risultato.

Accanto a ogni nome visibile sul campo leggi il numero di tentativi inviati per quella maglia. Un piccolo pallone segnala le maglie dei marcatori fin dall’inizio.

Riaprendo lo stesso indirizzo nello stesso browser ritrovi i tentativi inviati o, a sfida conclusa, il risultato definitivo. Ogni browser conserva i propri progressi.

## Importare le partite di Missing XI da StrikerAPI

Inserisci la chiave dopo `STRIKERAPI_KEY=` nel file privato `.env` nella radice del progetto. Se il file manca, crealo con permessi `600`. Git lo ignora. Avvia l’importazione con Python 3 da un terminale con accesso alla rete.

```sh
python3 scripts/import_matches.py
```

Lo script accetta anche la variabile d’ambiente `STRIKERAPI_KEY` o un file con la sola chiave tramite `--key-file`. Copre i sette giorni precedenti, oggi e gli otto giorni successivi in `Europe/Rome`. Mantiene gli abbinamenti già presenti e recupera le relative formazioni se mancano. Per ogni data libera sceglie una stagione a caso dal 2007–08, la prima con le formazioni di tutte le partite, fino a quella in corso. Poi prende una partita conclusa a caso di quella stagione e scarta quelle con dati di formazione incompleti. Salva ogni abbinamento in `src/calendar.json` e la formazione in `src/strikerapi/game-*.json` appena li trova, così un errore a metà non fa perdere le partite già scelte. Se StrikerAPI risponde 429, attende almeno un minuto e riprova una volta. [Limiti di richieste di StrikerAPI](https://strikerapi.com/docs#rate-limits) · [Copertura Serie A di StrikerAPI](https://strikerapi.com/serie-a)

La prima volta che pesca una stagione conclusa, l’importatore scarica con `list_games` 50 partite da un punto a caso della stagione e le salva in `data/strikerapi-seasons/<anno>.json`, dove l’anno è quello di inizio. Le volte successive usa il file senza chiamare StrikerAPI. Toglie dal file le partite scartate e ne registra il motivo in `rejected`, così non le scarica di nuovo. Non salva la stagione in corso, che scarica al massimo una volta per esecuzione.

Le [palette personalizzate delle maglie](src/team-shirt-overrides.json) hanno la precedenza e sono indicizzate per `team_id`. Ogni voce indica il colore di base (`color`), il colore del numero (`text_color`) ed eventualmente un motivo (`pattern`) e un colore secondario (`accent_color`). Per le altre squadre il gioco usa una palette disponibile in `src/strikerapi/team-colors/` o la maglia neutra.

Per ogni nuova partita l’importatore sceglie a caso la squadra da indovinare tra casa e trasferta quando entrambe le formazioni sono valide. Se una sola è valida, usa quella. Salva la scelta in `quiz_side` nel JSON della partita. Per i titolari scelti ricava il nome breve togliendo la prima parola del nome, oppure tiene il nome intero se è una sola parola, e lo salva nella formazione. Riusa i nomi brevi già salvati per lo stesso `player_id`. La griglia rimuove l’eventuale iniziale puntata e usa il nome della formazione quando manca il nome breve. I JSON precedenti senza `quiz_side` usano la squadra ospite e possono ancora usare i nomi brevi locali in `src/strikerapi/short-names/`.

Le [correzioni dei nomi](src/strikerapi-name-overrides.json) sono indicizzate per `player_id`. Imposta `name` per tutte le partite di un giocatore o aggiungi `team_id` se la correzione vale solo per una squadra. Júlio César è limitato all’Inter perché StrikerAPI gli associa l’ID di Julio César De León. Una correzione applicabile ha la precedenza.

I nomi con più di due parole o con un trattino finiscono in [src/strikerapi-name-review.json](src/strikerapi-name-review.json), indicizzato per `player_id` con il nome breve ricavato, la squadra, la partita e la data della sfida. Se il nome breve è sbagliato, aggiungi la correzione: l’importatore toglie la voce all’esecuzione successiva. Se è giusto, cancella la voce. I nomi di due parole non vengono segnalati, anche quando il nome breve ricavato è sbagliato, come per Alex Sandro.

## Aggiornare il calendario di Missing XI

La pagina principale apre la sfida di oggi e mostra anche i sette giorni precedenti, secondo il fuso italiano. Una data senza una partita importata mostra «Sfida non disponibile».

Puoi anche assegnare una partita a mano in [src/calendar.json](src/calendar.json) associando una data di pubblicazione `AAAA-MM-GG` al `data.game.game_id` di una partita importata. Scegli una partita diversa per ogni data.

## Importare i calciatori di Identikit

Senza argomenti lo script non chiama StrikerAPI: con i dati già salvati ricostruisce i file delle sfide e riempie le date libere del calendario, da sette giorni prima a otto giorni dopo oggi.

```sh
python3 scripts/import_players.py
```

Per importare altre stagioni indica l’anno d’inizio di ognuna. Sono ammesse le stagioni concluse dal 2012-13 in poi; una stagione conta come conclusa dal 1° luglio. Questo comando è a pagamento e usa la chiave come l’importatore delle partite, da `.env`, da `STRIKERAPI_KEY` o da `--key-file`.

```sh
python3 scripts/import_players.py --seasons 2023 2022
```

La prima stagione, 2024-25, è costata 345 crediti. Prima di una stagione nuova lo script ne mette in conto al massimo 410 e vuole che ne restino 500: con un saldo sotto 910 non la comincia. Il profilo di un calciatore che torna in più stagioni si paga una volta sola, se sono nello stesso comando. Salva dopo ogni chiamata, quindi un’importazione interrotta riprende da dove era arrivata, senza ripagare i dati già presi: rilancia lo stesso comando. Le stagioni già complete escono anche quando il comando si ferma.

| File | Contenuto | Chi lo scrive |
|---|---|---|
| `data/players/<anno>.json` | I dati scaricati di una stagione | lo script |
| [src/players/challenges.json](src/players/challenges.json) | Le sfide complete | lo script |
| [src/players/names.json](src/players/names.json) | I nomi dell’elenco da cui si sceglie | lo script |
| [src/players/calendar.json](src/players/calendar.json) | La sfida di ogni data | lo script |
| [src/players/review.json](src/players/review.json) | I dubbi ancora aperti | lo script |
| [src/players/overrides.json](src/players/overrides.json) | Le correzioni | tu, a mano |

### Chiudere un dubbio

Quando un dato non è sicuro lo script non lo indovina: la sfida resta fuori e finisce in `review.json`, con chiave `player_id:stagione` (per esempio `268703:2024-25`), il nome e il motivo di ogni campo in dubbio. Scrivi il valore giusto in `overrides.json` e rilancia `python3 scripts/import_players.py`.

La chiave di una correzione è `player_id`, se vale per tutte le stagioni, oppure `player_id:stagione`, che ha la precedenza.

```json
{
  "258158": { "nationality": "Montenegro", "birth_year": 2000 },
  "275842:2024-25": { "role": "attaccante" }
}
```

| Campo | Valori ammessi |
|---|---|
| `name` | testo non vuoto; vale per il calciatore in tutte le stagioni |
| `role` | `difensore`, `centrocampista`, `attaccante` |
| `foot` | `destro`, `mancino`, `ambidestro` |
| `nationality` | testo non vuoto |
| `birth_year` | anno come numero, per esempio `2000` |
| `jersey` | da una a tre cifre, tra virgolette |
| `penalties_scored`, `penalties_missed` | numero intero, da 0 in su |

Il dubbio su `penalties_scored` segnala che i gol della mappa dei tiri non coincidono con quelli del profilo: controlla e scrivi i rigori segnati e sbagliati.

I dubbi `appearances` (profilo mancante, doppio o incompleto) e `team` (squadra non trovata) non hanno una correzione: quella sfida resta fuori.

## Provare e pubblicare i calendari da GitHub

1. Aggiungi `STRIKERAPI_KEY` come secret del repository in **Settings → Secrets and variables → Actions**.
2. Quando [il workflow](.github/workflows/fill-calendar.yml) è su `main`, apri **Actions → Calendario sfide → Run workflow**.
3. Per la prova lascia `publish` disattivato. Scarica il risultato da **Artifacts → calendario-sfide-test**.
4. Per provare la pubblicazione, avvia il workflow da `main` con `publish` attivato. Controlla se su `main` compare il commit `Update daily challenge calendar` e cerca il deploy associato nella scheda **Deployments** di Vercel. Il progetto Vercel deve essere collegato al repository con `main` come branch di produzione. [Deploy da Git su Vercel](https://vercel.com/docs/git)

Il workflow parte anche da solo ogni sabato alle 3, ora italiana. Dopo le partite esegue `python3 scripts/import_players.py`, anche se l’importazione delle partite è fallita: non ha la chiave e non usa crediti. Riempie il calendario di Identikit e, quando restano meno di 30 sfide da assegnare, lo segnala con un avviso nel run. Se un giorno da oggi a otto giorni dopo resta senza sfida il run fallisce, dopo aver salvato tutto: è il momento di importare un’altra stagione.

In modalità pubblicazione il workflow committa e pusha su `main` solo le modifiche al calendario di Missing XI, ai JSON `game-*.json`, ai nomi da rivedere, alle stagioni salvate e alla cartella `src/players` di Identikit. Li pubblica anche quando l’importazione si interrompe con un errore, che resta comunque segnalato nel run. Il push richiede che il token di GitHub Actions possa scrivere sul branch. Vercel gestisce build e deploy tramite l’integrazione Git.

## Verifiche

```sh
npm run typecheck
npm test -- tests/maglia.spec.ts --project=desktop
npm test
npm run build
```

I test Playwright richiedono Google Chrome installato e avviano automaticamente il server sulla porta 4173. Coprono l’interfaccia desktop e una viewport mobile con tocco emulato; non sostituiscono la prova della tastiera di sistema su un telefono reale. La build statica viene generata in `dist/`.

## Prima di pubblicare Identikit

Il branch `feature/identikit` non pubblica niente. Prima di unirlo a `main`, che aggiorna subito il sito:

1. Chiedi a StrikerAPI se i file pubblici sono ammessi. È la domanda già aperta per Missing XI nel ticket [nome, marchi e licenze](.scratch/app-ios-versione-finale/issues/03-nome-marchi-e-licenze.md) e vale anche per questi.
2. Importa le altre stagioni, dal 2021-22 al 2025-26, con `python3 scripts/import_players.py --seasons 2025 2023 2022 2021`, e risolvi i dubbi segnalati. Se il saldo non basta per l’ultima il comando si ferma: le altre escono lo stesso, e quella la importi quando avrai altri crediti. Per ogni stagione nuova confronta i rigori sbagliati con un’altra fonte: sono l’unico numero della figurina che nessun controllo può smentire, e ognuno pesa −3.
3. Prova le prime sfide con qualche amico tifoso, per capire se la difficoltà è giusta.
4. Il giorno dell’uscita svuota il calendario di prova e riempilo di nuovo, così le sfide usate per le prove tornano disponibili. Poi salva il risultato con un commit.

   ```sh
   echo '{}' > src/players/calendar.json
   python3 scripts/import_players.py
   ```

5. Pubblica prima il sito e poi l’app, che scarica i file dal sito. Per l’app servono anche numero di versione, descrizione e schermate dell’App Store.

## Da dove iniziare

La [specifica dell’MVP](.scratch/archive/mvp/spec.md) raccoglie la formazione verificata, le regole concordate e le condizioni per la prima prova. La [specifica di Identikit](.scratch/identikit/spec.md) fa lo stesso per il secondo gioco. Il [glossario](CONTEXT.md) definisce i termini dei due giochi.

## Ticket dell’MVP di Missing XI

| Ticket | Risultato da provare | Dipende da |
|---|---|---|
| [01 · Giocare una maglia](.scratch/archive/mvp/issues/01-giocare-una-maglia.md) | Aprire il derby e completare una maglia da PC o telefono | — |
| [02 · Giocare tutta la formazione](.scratch/archive/mvp/issues/02-giocare-la-formazione.md) | Passare fra gli undici titolari mantenendo i tentativi di ciascuno | 01 |
| [03 · Concludere la sfida](.scratch/archive/mvp/issues/03-concludere-la-sfida.md) | Scoprire la formazione e leggere il punteggio finale | 02 |
| [04 · Riprendere la sfida](.scratch/archive/mvp/issues/04-riprendere-la-sfida.md) | Ritrovare i tentativi in corso o il primo risultato definitivo | 03 |

I quattro ticket sono proposte di lavoro ricavate dalla specifica approvata. Lo stato iniziale `needs-triage` indica che la suddivisione è da rivedere prima di assegnarli. Ogni ticket contiene criteri di accettazione da spuntare durante lo sviluppo.

## Riferimenti

L’[architettura iniziale](docs/riferimenti/gioco-quotidiano/architettura-tecnica.md) e la [guida al gioco quotidiano](docs/riferimenti/gioco-quotidiano/guida-semplice.md) documentano l’idea più ampia, con calendario e storico. Per sviluppare il primo derby vale la specifica dell’MVP.

Specifica e ticket sono file Markdown locali organizzati secondo il [flusso di Matt Pocock](https://github.com/mattpocock/skills).
