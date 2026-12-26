# 02 — Un link per ogni sfida

**Blocked by:** [01 — Le figure delle sfide](01-le-figure-delle-sfide.md)  
**Status:** needs-triage

Ogni sfida ha il suo indirizzo da mandare, per esempio `golgames.app/identikit/2026-11-22/`. La chat ci trova la figura, chi lo tocca apre quella sfida. Il comportamento è nella [spec](../spec.md#il-link), i dettagli tecnici nel [piano](../piano.md#task-2--un-link-per-ogni-sfida). Nel gioco non cambia niente.

- [ ] Ogni data del calendario ha la sua pagina, con l'indirizzo e la figura di quella sfida, descritta anche a parole. Le date che si aggiungono il sabato la ricevono da sole.
- [ ] Nell'HTML della pagina il nome del calciatore non c'è.
- [ ] Il link apre la sfida della sua data, compresa quella di oggi, anche se la chat ci aggiunge qualcosa in fondo. Da lì il calendario porta agli altri giorni.
- [ ] Una data più vecchia di sette giorni apre la sfida del giorno.
- [ ] `golgames.app/identikit/`, senza data, ha l'anteprima fissa con [logo e «Chi è?»](../anteprima-generica.png).
- [ ] Se una pagina non può ricevere l'anteprima della sua sfida, la build si ferma.
- [ ] I due giochi si vedono e si giocano come prima. Un lettore di schermo sente la figurina con le parole di oggi.
