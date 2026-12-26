# 02 — Pubblicare le sfide

**Blocked by:** [01 — Importare i calciatori](01-importare-i-calciatori.md)  
**Status:** done

Il sito pubblica le sfide di Identikit nella forma scritta nella [spec](../spec.md#i-file-pubblicati), pronte per la pagina e per l'app. C'è anche la ricerca dei nomi, con i casi di prova che useranno sia il sito sia l'app.

- [x] `npm run build` produce `/giocatore/index.json` e un file per ogni data del calendario.
- [x] Ogni file ha tutti i campi, e il nome da indovinare è sempre nell'elenco dei suggerimenti.
- [x] Una data la cui sfida non c'è più resta fuori dall'indice, senza fermare la build.
- [x] I file di Missing XI in `/sfide/` sono identici a prima.
- [x] La ricerca segue le regole della spec: dalla seconda lettera, al massimo cinque nomi, dall'inizio di ogni parola, senza badare a maiuscole e accenti.
- [x] Il sabato si completa anche il calendario di Identikit. Se uno dei due giochi fallisce, quello che l'altro ha prodotto si salva lo stesso.
