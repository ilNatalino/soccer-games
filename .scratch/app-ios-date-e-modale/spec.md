# App iOS — barra delle date e modale della maglia

## Perché

- La striscia degli 8 giorni occupa spazio e scorre di lato.
- Per scrivere un nome bisogna scorrere sotto il campo, che sparisce dallo schermo.

## Barra delle date

```
   ‹        sab 19 dic        ›
```

- Al centro c'è il giorno aperto: «Oggi», oppure la data scritta come adesso.
- `‹` va al giorno prima ed è spento sul giorno più vecchio.
- `›` va al giorno dopo ed è spento su oggi.
- Le frecce sono larghe almeno 44 punti. VoiceOver le legge come «Giorno precedente» e «Giorno successivo».
- Sostituisce la striscia orizzontale (`CalendarView`).

## Modale della maglia

- Si tocca una maglia aperta e sale un pannello con:
  - in cima la maniglia da trascinare e, fissa nell'angolo in alto a destra, una X tonda («Chiudi» per VoiceOver);
  - al centro la maglia del giocatore, grande, con sotto il ruolo («Attaccante»);
  - le 6 righe dei tentativi, con caselle alte 36 punti, così tutto sta sopra la tastiera;
  - il campo e «Invia», con la tastiera già aperta;
  - tutto sta in basso, con il campo attaccato alla tastiera: lo spazio vuoto resta sopra la maglia.
- Si chiude trascinandolo giù o con la X.
- Si chiude da solo quando la maglia è chiusa (indovinata o rivelata) e le lettere hanno finito di girare. Così il nome compare sul campo, con il saltello e il coro.
- Sotto il campo resta «Concludi», largo quanto lo schermo e senza testo d'aiuto sopra. A sfida conclusa al suo posto compare il [riepilogo](../riepilogo/spec.md).
- Una maglia già chiusa apre il pannello con i suoi tentativi, senza poter scrivere, come oggi sotto il campo.
- Riaprendo l'app il pannello resta chiuso, anche se una maglia era selezionata.
- Spariscono gli scorrimenti automatici verso le righe.

## Conferma di «Concludi»

- «Concludi» apre un pannello alto quanto il suo contenuto, con la maniglia in cima e lo sfondo della pagina.
- Dentro: la domanda del sito («Vuoi rivelare i N titolari rimasti?»), poi «Rivela e concludi» (rosso pieno, lo stesso rosso di «Concludi») e sotto «Continua a giocare» (bianco con il bordo grigio). Entrambi larghi quanto il pannello e alti 48 punti.
- «Continua a giocare» o il trascinamento giù chiudono il pannello senza cambiare nulla.
- Con «Rivela e concludi» il pannello scende e solo dopo le maglie si scoprono, così si vede il campo che si riempie e la richiesta del promemoria non si perde.

## Approcci considerati

- **Modale per maglia (scelto):** tutto sta in uno schermo. Mentre si scrive, però, il campo non si vede.
- **Pannello fisso sopra la tastiera:** il campo resta visibile. Però le 6 righe non ci stanno, quindi si dovrebbe rimpicciolire il campo e ridurre i tentativi a quadratini.

## Fuori

- Scorrere con il dito tra i giorni.
- Passare da una maglia all'altra dentro il pannello.
