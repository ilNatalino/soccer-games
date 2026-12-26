# 04 — Giocare sul sito

**Blocked by:** [03 — Due giochi sul sito](03-due-giochi-sul-sito.md)  
**Status:** done

Sul sito si gioca una sfida di Identikit dal primo tentativo alla fine, e la si ritrova dove era rimasta. Le regole sono nella [spec](../spec.md#come-si-gioca).

- [x] I suggerimenti compaiono dalla seconda lettera, al massimo cinque. Si scorrono con le frecce, si scelgono con invio o con un tocco e si chiudono con esc.
- [x] «Invia» si accende solo con un nome dell'elenco non ancora provato.
- [x] Ogni errore aggiunge il nome ai già provati e scopre un indizio, nell'ordine della spec. «Passa» scopre l'indizio senza aggiungere nomi.
- [x] Al sesto errore, o con «Mostra il nome», la sfida finisce.
- [x] A fine sfida la figurina si scopre e compaiono titolo e frase giusti per i quattro casi: primo colpo, 2° o 3°, dal 4° al 6°, non indovinato.
- [x] Una sfida iniziata riprende e una conclusa resta conclusa. Due schede aperte sulla stessa sfida non perdono tentativi.
- [x] Se dopo una vittoria il nome viene corretto nei dati, la sfida resta vinta.
- [x] Si sentono i suoni della spec. Riprendere una sfida non fa suonare niente.
- [x] Con «Riduci movimento» gli indizi compaiono senza girare.
- [x] Si gioca con la sola tastiera, e un lettore di schermo sente l'esito di ogni tentativo.
- [x] Su un telefono i suggerimenti restano visibili sopra la tastiera.
