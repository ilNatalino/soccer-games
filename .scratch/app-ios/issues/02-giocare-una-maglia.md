# 02 — Giocare una maglia

**Blocked by:** [01 — Vedere la sfida di oggi](01-vedere-la-sfida-di-oggi.md)  
**Status:** needs-triage

Chi gioca tocca una maglia, scrive il nome con la tastiera di sistema e riceve il feedback Wordle, con le stesse regole del sito descritte nella [spec](../spec.md).

- [ ] Toccando una maglia compare la griglia, con gli spazi già al loro posto.
- [ ] Si scrive in maiuscolo, senza correzione automatica né suggerimenti, e accenti e simboli si riducono alle lettere della griglia.
- [ ] Si può inviare solo una riga completa, e prima dell'invio si può correggere.
- [ ] `evaluateGuess` è portata in Swift. I casi di prova stanno in un file in `tests/fixtures/`, letto sia da un test Playwright su `src/wordle.ts` sia dai test Swift. Con la risposta `ETOO`:
  - `OOOO` dà assente, assente, corretta, corretta;
  - `OTTO` dà presente altrove, corretta, assente, corretta.
- [ ] Ogni maglia ha sei tentativi:
  - con la risposta corretta il titolare è indovinato;
  - al sesto errore il titolare viene rivelato;
  - in entrambi i casi compare il nome originale e la maglia non accetta altri tentativi.
- [ ] Le caselle del tentativo appena inviato girano una alla volta: 70–80 ms l'una, entro circa 800 ms in tutto. La maglia indovinata riceve un accento.
- [ ] Durante la sequenza si può passare a un'altra maglia.
- [ ] Con «Riduci movimento» tutto compare subito.
- [ ] Con VoiceOver ogni casella si legge come «posizione corretta», «presente altrove» o «assente». A schermo ogni casella mostra anche il simbolo ✓, ↔ o ×.
