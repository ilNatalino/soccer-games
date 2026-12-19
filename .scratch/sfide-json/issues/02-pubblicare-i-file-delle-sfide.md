# 02 — Pubblicare i file delle sfide

**Blocked by:** [01 — Regole della sfida in un modulo condiviso](01-regole-della-sfida-in-un-modulo.md)  
**Status:** manca la verifica dopo il deploy

A ogni deploy Vercel pubblica l'indice e un file per ogni data del calendario, come descritto nella [spec](../spec.md). L'app iPhone li scarica senza bisogno di nuove versioni.

- [x] `npm run build` crea:
  - `dist/sfide/index.json`, con `schema_version` 1 e tutte le date di `src/calendar.json` che puntano a una partita importata;
  - un file `dist/sfide/AAAA-MM-GG.json` per ognuna di quelle date.

  La sfida demo non compare.
- [x] Ogni file contiene `schema_version`, `date`, `game_id`, `match_date`, `home`, `away`, `quiz_side`, `formation`, `shirt` e `lines`, nel formato della spec.
  - `quiz_side` vale `away` quando il JSON importato non lo indica.
  - `shirt` vale `null` quando non c'è una palette.
- [x] Un test automatico controlla `2026-11-22.json`:
  - si indovina l'Internazionale;
  - il portiere è «Júlio César» con griglia `JULIO CESAR`;
  - Eto'o ha griglia `ETOO` e zero gol;
  - Stankovic, Milito, Maicon e Motta hanno un gol ciascuno;
  - le righe seguono il 4-1-2-1-2, con il trequartista nella penultima.
- [x] I file si generano passando da Vite con il modulo del ticket 01. Nessuna regola viene riscritta altrove.
- [x] Una correzione in `src/strikerapi-name-overrides.json` cambia il file corrispondente alla build successiva.
- [ ] Dopo il deploy, `curl -I` su `/sfide/index.json` risponde 200 con un ETag. Dopo il commit del calendario del sabato, l'indice pubblicato contiene le nuove date.
