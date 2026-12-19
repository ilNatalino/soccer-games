# 04 — Calendario e offline

**Blocked by:** [03 — Formazione, risultato e ripresa](03-formazione-risultato-e-ripresa.md)  
**Status:** needs-triage

Chi gioca sceglie la sfida tra oggi e i sette giorni precedenti, anche senza rete, e trova quella nuova dopo la mezzanotte di Roma, come descritto nella [spec](../spec.md).

- [ ] Il calendario mostra «Oggi» e i sette giorni precedenti. Una data senza file mostra «Sfida non disponibile».
- [ ] A ogni apertura e a ogni ritorno in primo piano l'app scarica `index.json` e i file nuovi o cambiati, futuri compresi. Li rivalida con l'ETag e li conserva in Application Support.
- [ ] In modalità aereo, dopo almeno un'apertura con la rete, oggi e i sette giorni precedenti restano giocabili senza errori.
- [ ] Se manca la sfida scelta, il messaggio spiega che serve la connessione. Succede lo stesso al primo avvio senza rete.
- [ ] Dopo la mezzanotte di Roma «Oggi» passa al giorno nuovo: da solo se l'app è aperta, al ritorno in primo piano se era in background.
- [ ] Con un indice che ha `schema_version` 2 compare «Aggiorna l'app per giocare le nuove sfide». Le sfide già salvate restano giocabili.
