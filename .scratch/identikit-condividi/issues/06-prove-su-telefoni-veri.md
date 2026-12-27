# 06 — Prove su telefoni veri

**Blocked by:** [04 — Condividere dal sito](04-condividere-dal-sito.md), [05 — Condividere dall'app](05-condividere-dall-app.md)  
**Status:** needs-triage

Le prove che test e simulatore non possono fare. Quello che non va si corregge qui, prima di unire il branch a `main`.

Il sito si prova sull'anteprima che Vercel crea quando il branch viene caricato, dopo un sì. Il server del Mac non basta: senza HTTPS il telefono non condivide e non copia.

Il 27 dicembre 2026 il proprietario del gioco ha provato barra, invio, annullamento e «Copia il link», prima della pubblicazione: funziona tutto. Dal sito, sul telefono, si può provare solo da quando i tasti sono online.

- [ ] Su iPhone, dal sito e dall'app, «Condividi» arriva fino al messaggio mandato, in WhatsApp e in Messaggi. Chi lo riceve vede la figura e, toccandola, apre quella sfida.
- [ ] Su Android, dal sito, succede lo stesso con WhatsApp.
- [x] «Copia il link», incollato in una chat, porta con sé la stessa figura.
- [x] Chi annulla nel menu di condivisione ritrova il foglio aperto.
- [ ] Con VoiceOver, a fine sfida si sente la frase, e il foglio si legge in ordine.
- [ ] Con VoiceOver si sente anche «Copiato», e chiudendo il foglio si torna su «Condividi», sul sito e nell'app.
- [ ] In Safari su iPhone, aprendo il foglio con un dito, intorno al tasto non compare nessun contorno.
- [ ] Su un iPad, o in una finestra larga almeno 761 px su uno schermo touch, due tocchi veloci su «Condividi» lasciano il foglio aperto.
- [ ] Se c'è a portata di mano un iPhone con iOS 17 o 18, il foglio dell'app si vede bene anche lì. Finora non l'abbiamo visto, perché questo Mac non ha un simulatore con quelle versioni.
- [x] Il giorno della pubblicazione, in Privacy la data in alto è quella di quel giorno.
