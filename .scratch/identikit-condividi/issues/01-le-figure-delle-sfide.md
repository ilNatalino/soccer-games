# 01 — Le figure delle sfide

**Blocked by:** nessuno  
**Status:** needs-triage

Ogni sfida di Identikit ha la sua immagine, quella che si vedrà in chat: ruolo, stagione, numeri, logo e «Chi è?», senza il nome. L'aspetto è in [figura.png](../figura.png), le misure nella [spec](../spec.md#la-figura-1), i dettagli tecnici nel [piano](../piano.md#task-1--le-figure-delle-sfide). Nel gioco non cambia niente.

- [ ] Un comando disegna le 260 figure, da 1200×630, uguali al disegno. Rilanciato le rifà tutte, e toglie quelle delle sfide che non ci sono più.
- [ ] Nessuna scritta è tagliata o sovrapposta, nemmeno «Centrocampista» con dieci gialli. Se i numeri di una sfida non ci stanno, il comando si ferma prima di scrivere e dice quale.
- [ ] Il comando va usato su un Mac, per il carattere: altrove si ferma.
- [ ] Il nome del calciatore non c'è né sulla figura né nel nome del file, che ha il suo codice e la stagione.
- [ ] Ogni figura pesa meno di 600 KB, il limite di WhatsApp.
- [ ] Se i numeri di una sfida cambiano e la sua figura no, un test lo segnala.
- [ ] Il README dice quando e come rifare le figure. `CONTEXT.md` ha la voce «Figura».
