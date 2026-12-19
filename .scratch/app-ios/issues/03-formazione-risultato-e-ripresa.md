# 03 — Formazione, risultato e ripresa

**Blocked by:** [02 — Giocare una maglia](02-giocare-una-maglia.md)  
**Status:** done

Chi gioca completa la sfida o la conclude in anticipo, legge il punteggio e ritrova i progressi riaprendo l'app, come descritto nella [spec](../spec.md).

- [x] Ognuna delle undici maglie ha sei tentativi indipendenti. Passando a un'altra maglia e tornando indietro, righe e feedback sono ancora lì.
- [x] «Concludi» chiede «Vuoi rivelare i N titolari rimasti?»:
  - «Continua a giocare» riporta al campo;
  - «Rivela e concludi» scopre i nomi rimasti.
- [x] Quando tutte le maglie sono chiuse, il risultato compare da solo dopo l'ultima casella.
- [x] Il risultato si legge come «7 su 11 indovinati · 20 tentativi». Sotto ogni maglia ci sono il nome e il contatore dei tentativi, che vale 0 per un titolare rivelato senza tentativi.
- [x] Dopo ogni invio l'app salva tentativi, maglia selezionata, conclusione anticipata e nomi usati, per `game_id` e `team_id`.
- [x] Se l'app viene chiusa a metà, anche in modo forzato, alla riapertura si riprende da lì. Una sfida conclusa resta definitiva.
- [x] Se un nome cambia nel file dopo l'inizio della sfida, la sfida continua con il nome salvato.
