# 01 — Importare i calciatori

**Blocked by:** nessuno  
**Status:** done, con dati di StrikerAPI. Il 25 dicembre 2026 la fonte è diventata Transfermarkt: crediti, chiave e `--seasons` non servono più. Valgono la [spec](../spec.md#i-dati) e il README.

Un comando prepara le sfide di una stagione: sceglie i 20 calciatori, ne raccoglie i numeri e mette da parte quello che va confermato a mano. Le regole sono nella [spec](../spec.md#quali-calciatori), i dettagli tecnici nel [piano](../piano.md).

- [x] `python3 scripts/import_players.py --seasons 2024` importa la stagione 2024-25. Rilanciato non spende altri crediti, interrotto riprende da dove era.
- [x] Non comincia una stagione se il saldo rischia di scendere sotto i 500 crediti.
- [x] Portieri, chi in stagione ha giocato con due squadre e chi ha meno di 20 presenze restano fuori.
- [x] Ogni dubbio elencato nella spec lascia il dato vuoto e compare nel file dei dubbi con il motivo. Una correzione a mano lo chiude.
- [x] Una correzione sbagliata, per esempio un ruolo che non esiste, ferma il comando e dice quale.
- [x] Senza `--seasons` il comando non usa né la rete né la chiave: applica le correzioni e completa il calendario, da sette giorni prima di oggi a otto dopo.
- [x] Nel calendario non ci sono sfide ripetute, né lo stesso calciatore a meno di 14 giorni. Le date già assegnate non cambiano.
- [x] Quando restano meno di 30 sfide da assegnare il comando lo segnala.
- [x] L'importazione di Missing XI funziona come prima.
