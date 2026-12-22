# 03 — Nome, marchi e licenze

**Blocked by:** nessuno  
**Status:** needs-triage

Prima della pubblicazione l'app non deve rischiare rifiuti per proprietà intellettuale né usare dati o suoni senza permesso. Vedi «Pubblicazione sull'App Store» nella [spec](../spec.md).

- [x] Nome scelto senza «Serie A»: **Gol Games**. Sottotitolo e parole chiave restano da scrivere nella scheda (ticket 05), sempre senza «Serie A».
- [ ] Nell'app e nelle schermate dello store non compaiono stemmi o loghi di club e leghe.
- [ ] I termini di StrikerAPI sono verificati per l'uso in un'app distribuita sull'App Store, ed eventualmente a pagamento. L'esito è annotato in questo ticket.

  **Esito della lettura dei termini (21 dicembre 2026)**, da [termini](https://strikerapi.com/terms) e [diritti d'uso](https://strikerapi.com/docs/usage-rights):
  - **Consentito:** uso in app commerciali, anche a pagamento, su ogni piano, gratuito compreso. Conservare i dati senza limite di tempo finché l'account resta aperto. Nessuna attribuzione obbligatoria.
  - **Da chiarire con StrikerAPI:** la sezione 7.3 vieta di ridistribuire i dati «as a standalone product, feed, file, dataset or API», e i diritti d'uso mettono «re-serve the data as a feed, file» nella fascia «Redistribution» (da 1.499 $ al mese). I file `/sfide/*.json` sono pubblici su golgames.app. Va chiesto per scritto se questo uso, solo per l'app e il sito, è ammesso.
  - **Condizioni:** tenere aperto l'account finché l'app usa i dati. Non far credere che i dati siano ufficiali o approvati da leghe, squadre o giocatori (sezione 7.6). La chiave resta privata, mai nell'app né nel sito.
- [x] Le fonti e le licenze CC0 dei file in `public/sounds/` sono raccolte in un file del repository: [`public/sounds/CREDITS.md`](../../../public/sounds/CREDITS.md).
