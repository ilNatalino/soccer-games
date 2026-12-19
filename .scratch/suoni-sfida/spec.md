# Missing XI — Suoni della sfida

## Comportamento concordato

- Un tentativo accettato produce un «tac» secco e basso. Un invio rifiutato, per esempio con un nome incompleto, non produce suoni.
- Durante la sequenza delle caselle, ogni casella che gira fa lo stesso «flip», con un volume molto basso. Sopra il flip di una lettera corretta si sente un «ding» più presente. Le lettere presenti o assenti fanno solo il flip.
- Al termine della sequenza, un [titolare indovinato](../../CONTEXT.md) fa partire un «yeah!» della curva insieme all’accento sulla maglia. Un titolare rivelato al sesto errore fa partire un «ohhh» deluso.
- Quando la sfida si conclude suona il fischio finale. Con 11 titolari indovinati su 11, dopo il fischio parte un boato insieme alla ola. Sull’ultima maglia, il fischio e l’eventuale boato sostituiscono il coro del titolare. «Rivela e concludi» fa suonare solo il fischio.
- Se a sequenza iniziata scegli un’altra maglia, i flip si fermano, ma il coro dell’esito suona comunque.
- Con la preferenza di sistema per il movimento ridotto non ci sono tac, flip e ding: suonano solo i cori, il fischio e il boato.
- Quando riprendi o ricarichi una sfida non senti niente: i suoni accompagnano solo le azioni appena compiute.
- I suoni sono attivi di default. In fondo a destra della barra superiore, su ogni pagina, un pulsante 🔊/🔇 («Disattiva suoni»/«Attiva suoni») li accende o li spegne e ricorda la scelta. Quando lo riattivi senti un «tac». Il volume dipende solo dal dispositivo e la modalità silenziosa dell’iPhone viene rispettata.

## Indicazioni per l’implementazione

- Sintetizzare con Web Audio il tac, i flip e i ding, e sincronizzarli con il ritardo di ciascuna casella. Per il fischio, i cori e il boato usare piccoli file con licenza CC0, da approvare dopo averli ascoltati.
- Portare l’intervallo tra le caselle a circa 70–80 ms, con una sequenza complessiva massima di circa 800 ms per i nomi lunghi. Il ritmo vale anche con i suoni spenti.
- Collegare i suoni agli eventi che esistono già: invio, sequenza, `celebrating`, fine della sfida e ola. Non far dipendere dall’audio la valutazione, il salvataggio o il focus.
- Creare il contesto audio solo dopo un gesto di chi gioca. Se l’audio non è disponibile o viene bloccato, il gioco continua in silenzio.

## Verifiche

- Su desktop e telefono, inviare un nome con lettere corrette, presenti e assenti. Verificare che i flip siano distinguibili, che i ding cadano sulle caselle corrette e che il volume sia equilibrato anche in cuffia.
- Inviare un nome incompleto e verificare che non si senta niente.
- Indovinare un titolare, poi arrivare al sesto errore su un’altra maglia. Verificare il «yeah» e l’«ohhh». Cambiare maglia a metà sequenza e verificare che i flip si fermino e che il coro suoni.
- Concludere con 11 su 11, con un risultato parziale e con «Rivela e concludi». Verificare che il coro dell’ultima maglia non si senta e che fischio e boato seguano l’ordine concordato.
- Spegnere i suoni, ricaricare la pagina e verificare che restino spenti. Riattivarli e sentire il tac. Riaprire una sfida conclusa o ricaricarla a metà, verificando il silenzio. Ripetere con il movimento ridotto attivo e con l’iPhone in silenzioso.
