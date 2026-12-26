# 06 — Prove su telefoni veri

**Blocked by:** [04 — Condividere dal sito](04-condividere-dal-sito.md), [05 — Condividere dall'app](05-condividere-dall-app.md)  
**Status:** needs-triage

Le prove che test e simulatore non possono fare. Quello che non va si corregge qui, prima di unire il branch a `main`.

Il sito si prova sull'anteprima che Vercel crea quando il branch viene caricato, dopo un sì. Il server del Mac non basta: senza HTTPS il telefono non condivide e non copia.

- [ ] Su iPhone, dal sito e dall'app, «Condividi» arriva fino al messaggio mandato, in WhatsApp e in Messaggi. Chi lo riceve vede la figura e, toccandola, apre quella sfida.
- [ ] Su Android, dal sito, succede lo stesso con WhatsApp.
- [ ] «Copia il link», incollato in una chat, porta con sé la stessa figura.
- [ ] Chi annulla nel menu di condivisione ritrova il foglio aperto.
- [ ] Con VoiceOver, a fine sfida si sente la frase, e il foglio si legge in ordine.
