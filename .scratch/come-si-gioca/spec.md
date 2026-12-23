# Missing XI — Scheda «Come si gioca»

**Approvata** · 23 dicembre 2026 · solo app, realizzata sul branch `feature/come-si-gioca`, da provare su un iPhone reale

## Perché

Chi apre l'app per la prima volta trova il campo e undici maglie, ma nessuna scritta dice che cosa fare. L'unico pulsante con un testo è «Concludi», che chiude la sfida. Le regole stanno solo nella pagina Supporto, che si apre nel browser.

Una scheda dice lo scopo, che cosa toccare e che cosa significano i colori. Si legge in pochi secondi e si chiude con un tocco.

## Cosa si vede

```
                 ──
            Come si gioca

  [?]   Ogni giorno una partita storica.
        Indovina gli undici titolari
        di una delle due squadre.

  [☝]   Tocca una maglia e scrivi il nome
        del titolare, di solito il cognome.
        Hai sei tentativi per maglia.

  Se il titolare è RUSSO e scrivi ROSSI:

  [ R ✓ ] [ O ↔ ] [ S ✓ ] [ S ✓ ] [ I × ]

  ✓  al posto giusto
  ↔  nel nome, ma altrove
  ×  non c'è

  [               Gioca                ]
```

- È un pannello alto quanto il suo contenuto, come quello di «Concludi»: sale dal basso, ha la maniglia in cima e lo sfondo della pagina. Dietro si vede la sfida di oggi.
- La maglia con il «?» e le caselle dell'esempio sono quelle del gioco, con gli stessi colori e simboli.
- «Gioca» resta fermo in basso. Con il testo ingrandito il resto scorre.
- Lo chiudono «Gioca» o il trascinamento verso il basso.
- VoiceOver legge le caselle come nel gioco («R: posizione corretta», «O: presente altrove») e salta la legenda, che direbbe le stesse cose.

I testi usano le parole della pagina Supporto. «Di solito il cognome» vale per 453 delle 473 risposte pubblicate; le altre sono nomi come Maicon o Jorginho. Rossi e Russo sono cognomi comuni: squadre e calciatori veri compaiono solo come dati delle partite, come deciso per la [pubblicazione](../app-ios-versione-finale/spec.md).

## Quando compare

- Da sola una volta, appena finisce l'animazione iniziale. Intanto le sfide si scaricano.
- Risulta vista quando si chiude, anche trascinandola giù. Se iOS chiude l'app con la scheda aperta, all'apertura dopo ricompare.
- Non compare a chi aggiorna l'app e ha già giocato.
- Si riapre quando si vuole dal link «Come si gioca» in fondo alla sfida, prima di «Supporto» e «Privacy».
- Si legge anche senza rete. Sotto, come oggi, c'è «Sfida non disponibile».
- Eliminando e reinstallando l'app ricompare, come si azzerano streak e trofei.

## Approcci considerati

- **Scheda unica (scelta).** Dice subito lo scopo del gioco, costa un tocco e si può rileggere. In cambio è testo, e chi ha fretta la chiude senza leggere.
- **Suggerimenti sul campo.** Arrivano al momento giusto, ma lo scopo resta meno chiaro, nel pannello della maglia c'è poco spazio sopra la tastiera e una volta spariti non si rileggono. Si possono aggiungere dopo.
- **Prova guidata su una maglia finta.** Si impara facendo, ma ritarda la prima sfida vera ed è il lavoro più grande.

Scartati le pagine da scorrere, che dicono le stesse cose in più tocchi, e il video, da rifare a ogni modifica.

Per riconoscere la prima volta:

- **Sul telefono non c'è ancora nessun salvataggio di Missing XI (scelta).** Una regola sola vale per chi è nuovo e per chi aggiorna.
- **Solo un segno «già vista».** Anche chi gioca da settimane si troverebbe la spiegazione dopo l'aggiornamento.

## Cosa si tocca

- App: una vista nuova per la scheda, `RootView` che la mostra a fine animazione, `ChallengeView` per il link, `GuessView` che le presta le caselle e i loro colori.
- `public/privacy.html`: l'elenco di quello che l'app salva sul dispositivo dice «soltanto», quindi va aggiunto se la spiegazione è già stata mostrata. Nella stessa riga va l'altezza della tastiera, che l'app salva già e l'elenco non cita.

## Fuori

- Streak, jolly, trofei, promemoria e pallone dei marcatori: si scoprono giocando e sono spiegati nella pagina Supporto.
- Il sito.
- Una presentazione di Gol Games: la scheda è di Missing XI, e un secondo gioco avrà la sua.

## Verifiche

Con test automatici:

- su un telefono senza salvataggi la scheda compare, e dopo averla chiusa non più;
- con una sfida iniziata o una streak salvata dalla 1.1 non compare.

Nel simulatore:

- app appena installata: animazione, scheda, «Gioca», campo. Riaprendo l'app la scheda non torna;
- chiusura con il trascinamento, e chiusura forzata dell'app con la scheda aperta;
- primo avvio senza rete;
- il link in fondo alla sfida;
- iPhone piccolo, testo più grande, VoiceOver e «Riduci movimento».

Su un iPhone reale: l'aggiornamento sopra la versione già giocata.
