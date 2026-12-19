# 02 — Prima pagina e ola

**Blocked by:** [App iPhone 03 — Formazione, risultato e ripresa](../../app-ios/issues/03-formazione-risultato-e-ripresa.md)  
**Status:** needs-triage

A sfida conclusa, chi gioca vede una prima pagina con titolo e frase che dipendono dal risultato. Con 11 su 11 vede anche l'ola dei giocatori sul campo, come sul sito.

- [ ] Prima di realizzarla, il comportamento di `frontPage` e `waving` in `src/Game.vue` è descritto per iscritto nella [spec della versione finale](../spec.md).
- [ ] La prima pagina mostra lo stesso titolo e la stessa frase del sito per ciascuna fascia: 11, da 8 a 10, almeno 4, oppure meno di 4 titolari indovinati.
- [ ] Con 11 su 11 i giocatori fanno l'ola. Riaprendo una sfida vinta l'ola continua, mentre la prima pagina non rifà l'ingresso.
- [ ] Con «Riduci movimento» l'ola non c'è.
