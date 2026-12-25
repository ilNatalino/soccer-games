# 06 — Il pallone nell'app

**Blocked by:** [05 — Fondo blu e numeri nell'app](05-fondo-blu-e-numeri-nell-app.md)  
**Status:** needs-triage

Gli indizi diventano i cinque pannelli del pallone, dentro la casella dell'icona. Su ogni iPhone il gioco è come in [stati.png](../stati.png), tranne il finale. Grandezza e disposizione sono nella [spec](../spec.md#misure), il disegno in [Le forme](../spec.md#le-forme).

- [ ] Ogni errore scopre un pannello, in senso orario dall'alto a sinistra: piede, età, nazionalità, numero di maglia, squadra. Il pannello gira, diventa azzurro e suona.
- [ ] Ogni scritta sta nel suo pannello, per tutti i valori possibili, con il pallone più piccolo e con il più grande.
- [ ] Su iPhone 17e, 18 Pro e 18 Pro Max pallone, otto numeri e una riga di nomi provati si vedono insieme, senza scorrere. Su iPhone SE i numeri stanno sopra il pallone.
- [ ] Il pallone ha la stessa misura dal primo al sesto tentativo, anche quando sale la tastiera.
- [ ] L'indizio appena scoperto si vede tutto, anche con la tastiera aperta.
- [ ] Riaprendo una sfida niente gira e niente suona. Con «Riduci movimento» i pannelli cambiano colore subito, in silenzio.
- [ ] VoiceOver legge prima i dati, poi gli indizi e i nomi provati.
- [ ] Il pallone resta fino al testo xxxL. Con le misure di accessibilità ci sono le righe.
- [ ] In «Come si gioca» il terzo passo mostra la casella col pallone.
