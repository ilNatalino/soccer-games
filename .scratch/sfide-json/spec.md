# Missing XI — File delle sfide per l'app

**Pronta per lo sviluppo** · 19 dicembre 2026

## Obiettivo

L'[app iPhone](../app-ios/spec.md) deve ricevere le nuove [sfide](../../CONTEXT.md) senza pubblicare una nuova versione. A ogni deploy il sito pubblica su Vercel un file per ogni data del calendario, con tutto quello che serve per giocare la sfida. L'app li scarica, valuta i tentativi e disegna il campo.

Oggi il sito ricava mentre la pagina gira il nome da indovinare, la griglia, i reparti, i ruoli e i colori della maglia (`src/strikerapi.ts` e `src/Game.vue`). I file contengono il risultato già calcolato, così queste regole non vanno riscritte in Swift.

## Comportamento concordato

- Ogni deploy pubblica `/sfide/index.json` e un file `/sfide/AAAA-MM-GG.json` per ogni data di `src/calendar.json` che punta a una partita importata. Una data senza partita importata non compare. La sfida demo del derby non si pubblica.
- I file includono anche le date future già presenti nel calendario, così l'app può scaricarle in anticipo e funzionare offline. Chi apre i file può leggere le sfide dei prossimi giorni: è accettato, perché succede già oggi con il bundle del sito.
- `index.json` contiene la versione del formato e le date disponibili:

  ```json
  { "schema_version": 1, "dates": ["2026-12-18", "2026-12-19"] }
  ```

- Il file di una data contiene la [partita storica](../../CONTEXT.md) e la [formazione da indovinare](../../CONTEXT.md), già pronte:

  ```json
  {
    "schema_version": 1,
    "date": "2026-11-22",
    "game_id": "278524",
    "match_date": "2009-08-29",
    "home": { "team_id": "...", "name": "AC Milan", "score": 0 },
    "away": { "team_id": "110", "name": "Internazionale", "score": 4 },
    "quiz_side": "away",
    "formation": "4-1-2-1-2",
    "shirt": { "color": "#...", "text_color": "#...", "accent_color": "#...", "pattern": "stripes" },
    "lines": [
      { "role": "portiere", "players": [
        { "player_id": "...", "jersey": "12", "name": "Júlio César", "grid": "JULIO CESAR", "goals": 0 }
      ] }
    ]
  }
  ```

  - `date` è la data della sfida; `match_date` quella della partita storica.
  - `quiz_side` vale `away` quando il JSON importato non lo indica, come fa oggi il sito.
  - `shirt` è la palette che il sito userebbe: prima le [palette personalizzate](../../src/team-shirt-overrides.json), poi `src/strikerapi/team-colors/`. Vale `null` quando non c'è nessuna delle due, e allora l'app usa la maglia neutra. `pattern` e `band_colors` compaiono solo quando la palette li ha.
  - `lines` va dal portiere all'attacco, nell'ordine dei titolari e con i ruoli calcolati oggi in `Game.vue` (`portiere`, `difensore`, `centrocampista`, `trequartista`, `attaccante`). L'app sceglie come disporre le righe sul campo.
  - `name` è il nome da mostrare, ottenuto con le stesse regole del sito: correzione per `player_id` (ed eventualmente per squadra), poi nome breve senza iniziale puntata, poi nome intero se il nome breve non ha lettere.
  - `grid` è la griglia della [maglia](../../CONTEXT.md): maiuscolo, senza accenti, apostrofi e trattini, con uno spazio tra le parole. La risposta corretta è `grid` senza spazi.
  - `goals` indica i gol del titolare; con almeno un gol è un [marcatore](../../CONTEXT.md).
- `schema_version` aumenta solo quando un'app già installata non saprebbe più leggere i file. Un campo nuovo e facoltativo non la cambia.
- Una correzione di un nome o di un colore arriva nei file al deploy successivo, come sul sito.
- Per la cache bastano gli header predefiniti di Vercel, che fanno rivalidare ogni file con l'ETag. L'app riceve un indice aggiornato senza riscaricare i file che non sono cambiati.

## Strade considerate

1. **Generare i file alla build del sito dal codice TypeScript esistente — scelta.** Le regole restano scritte una volta sola, e le correzioni manuali arrivano nei file al deploy successivo.
2. Aggiungere i campi calcolati nello script Python di importazione. Avremmo le regole dei nomi in due linguaggi, e le correzioni manuali arriverebbero solo all'importazione del sabato.
3. Pubblicare i JSON grezzi e ricalcolare tutto in Swift. Avremmo due implementazioni da tenere allineate per sempre.

## Indicazioni per l'implementazione

- Spostare da `Game.vue` in un modulo condiviso la normalizzazione delle lettere, la griglia del nome, la divisione in reparti con i ruoli e la scelta della palette. `Game.vue` li importa e il sito non cambia comportamento.
- Generare i file durante `npm run build` in `dist/sfide/`, usando quel modulo e `src/strikerapi.ts`. Siccome `strikerapi.ts` usa `import.meta.glob`, il generatore deve passare da Vite, per esempio con un piccolo plugin in `vite.config.ts`. Il modo esatto lo sceglie chi lo realizza.
- Il workflow del calendario non cambia: il commit del sabato fa partire il deploy di Vercel, che rigenera i file.

## Verifiche

- `npm test` resta verde senza modificare i test esistenti dopo lo spostamento delle regole.
- Dopo `npm run build`, `dist/sfide/index.json` elenca tutte le date del calendario con una partita importata, e per ognuna esiste il file.
- In `dist/sfide/2026-11-22.json` (Milan–Inter 0–4 del 2009) si indovina l'Internazionale. Il portiere è «Júlio César» con griglia `JULIO CESAR`, grazie alla correzione limitata all'Inter. Eto'o ha griglia `ETOO` e zero gol, mentre Stankovic, Milito, Maicon e Motta hanno un gol ciascuno. Le righe seguono il 4-1-2-1-2 con il trequartista come penultima riga.
- Dopo il primo deploy, `curl -I` su `/sfide/index.json` risponde 200 con un ETag. Dopo un commit del calendario, il nuovo indice contiene le nuove date.

## Ticket

| Ticket | Risultato da provare | Dipende da |
|---|---|---|
| [01 · Regole della sfida in un modulo condiviso](issues/01-regole-della-sfida-in-un-modulo.md) | Il sito si comporta come prima e i test passano | — |
| [02 · Pubblicare i file delle sfide](issues/02-pubblicare-i-file-delle-sfide.md) | Indice e file per data in `dist/sfide/` e online dopo il deploy | 01 |
