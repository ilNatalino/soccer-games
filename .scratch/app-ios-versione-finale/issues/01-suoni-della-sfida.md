# 01 — Suoni della sfida su iPhone

**Blocked by:** [App iPhone 03 — Formazione, risultato e ripresa](../../app-ios/issues/03-formazione-risultato-e-ripresa.md)  
**Status:** needs-triage

Chi gioca sente gli stessi suoni del sito, negli stessi momenti, come descritto nei [suoni della sfida](../../suoni-sfida/spec.md) e nella [spec della versione finale](../spec.md).

- [ ] All'invio di un tentativo si sente un tac. Poi, insieme alla sequenza delle caselle, un flip per ogni casella e un ding su ogni lettera corretta. Un invio rifiutato non fa suoni.
- [ ] Il titolare indovinato fa partire lo «yeah!», quello rivelato l'«ohhh».
- [ ] A fine sfida suona il fischio, seguito dal boato con 11 su 11:
  - sull'ultima maglia fischio e boato prendono il posto del coro;
  - «Rivela e concludi» fa suonare solo il fischio.
- [ ] Se si cambia maglia durante la sequenza, i flip si fermano ma il coro suona comunque.
- [ ] Riprendere una sfida non fa suonare niente. Con «Riduci movimento» suonano solo cori, fischio e boato.
- [ ] Il pulsante 🔊/🔇 in alto accende e spegne i suoni e ricorda la scelta. Quando li riattivi si sente un tac.
- [ ] L'audio rispetta il silenzioso dell'iPhone e lascia continuare la musica di altre app. I file vengono da `public/sounds/`.
- [ ] Provato su un iPhone reale, in cuffia, con il silenzioso attivo e con musica in riproduzione.
