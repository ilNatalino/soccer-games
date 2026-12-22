# Missing XI — Streak giornaliera

**Approvata** · 22 dicembre 2026

## Obiettivo

Dare un motivo per tornare ogni giorno: un numero che cresce a ogni sfida del giorno vinta, e che si perde se si salta o si sbaglia.

## Regole

- La streak è il numero di sfide del giorno vinte di fila con **11 su 11**.
- Conta solo la sfida di «Oggi», vinta entro mezzanotte ora italiana. Vale il momento in cui si invia l'ultimo nome.
- Le sfide dei sette giorni precedenti restano giocabili, ma non aggiungono né recuperano giorni.
- Un giorno senza sfida pubblicata non spezza la streak.
  - Limite noto: se quel giorno viene riempito in ritardo dal calendario, risulta saltato. Succede se l'aggiornamento del sabato fallisce e non viene rilanciato a mano entro la domenica della settimana dopo, ultimo giorno già coperto.
- La streak va a zero:
  - se passa un giorno con una sfida non vinta;
  - appena nella sfida di oggi un nome viene rivelato, al sesto errore o con «Concludi». Da quel momento 11 su 11 non è più possibile.
- Il record è la streak più lunga mai raggiunta e non scende mai.
- Si parte da zero con l'aggiornamento: le vittorie precedenti non contano, perché i salvataggi non dicono in che giorno si è giocato.

## Cosa si vede

In alto a sinistra, di fronte al pulsante dei suoni, su ogni giorno del calendario:

```
 🔥 5         MISSING XI         🔊
   ‹            Oggi             ›
```

- La fiamma è solo un contorno finché la sfida di oggi non è vinta, piena quando è vinta. Con streak zero si vede «0».
- Il numero cambia quando le lettere dell'ultima maglia hanno finito di girare, non prima.
- VoiceOver legge «Streak: 5 giorni, sfida di oggi da vincere» oppure «Streak: 5 giorni, sfida di oggi vinta». Con streak zero legge solo «Streak: 0 giorni», perché oggi potrebbe essere già persa.

Nella prima pagina, sotto la riga del risultato e solo per la sfida di oggi. Dal 22 dicembre 2026 al posto della prima pagina c'è il [riepilogo della sfida](../riepilogo/spec.md), che mostra streak e record anche per le sfide passate.

```
 UNA MEMORIA DA SCUDETTO
 di Missing XI · 11 su 11 indovinati · 20 tentativi
 Streak 5 giorni · Record 12
```

## Avviso serale

- Alle 20:00 ora italiana, solo se la streak è almeno 1 e la sfida di quel giorno non è ancora vinta: «Hai 4 ore per salvare la tua streak di 5 giorni.»
- L'ora è italiana anche all'estero, così le quattro ore sono sempre vere.
- Lo riceve solo chi ha accettato il promemoria delle 9:00, che resta com'è. Non c'è una nuova richiesta di permesso.
- È un solo avviso alla volta. A ogni vittoria si sposta alla sfida successiva; quando la streak va a zero si toglie.
- Si spegne insieme al promemoria, dalle Impostazioni di iOS.

## Approcci considerati

- **Calcolata dai salvataggi:** nessun dato nuovo, ma si potrebbero recuperare sette giorni in una volta sola. Non sarebbe più giornaliera.
- **Registrata alla vittoria (scelta):** sul telefono restano streak, record e ultimo giorno vinto. Poco codice, ma si perde disinstallando l'app.
- **Registrata e sincronizzata con iCloud:** sopravvive alla reinstallazione. Arriva dopo, sopra lo stesso salvataggio.

## Cosa si tocca

- App: un nuovo salvataggio accanto a quelli dei progressi, la vittoria e la rivelazione in `GameState`, la barra in alto in `RootView`, `FrontPageView` e `Reminder`.
- `public/privacy.html`: streak, record e ultimo giorno vinto tra i dati sul dispositivo, e l'avviso delle 20:00 tra i promemoria. Va pubblicata prima dell'aggiornamento dell'app.
- `public/supporto.html`: come funziona la streak, e l'avviso serale nella risposta su come spegnere il promemoria.
- `CONTEXT.md`: la voce «Streak».

Il salvataggio è di Missing XI, non di tutta Gol Games: un secondo gioco avrà la sua streak.

## Fuori

- Streak sul sito.
- Sincronizzazione iCloud, che avrà una spec propria.
- Giorni «jolly» che perdonano un errore.
- Difese contro chi sposta la data del telefono, finché non c'è una classifica.

## Verifiche

Con test automatici:

- due vittorie in giorni consecutivi danno 2; con un giorno saltato si riparte da 1;
- un giorno senza sfida in mezzo non spezza la streak;
- vincere una sfida passata non cambia niente;
- un nome rivelato oggi porta a zero e lascia intatto il record;
- riaprire una sfida già vinta non la conta due volte;
- l'avviso si programma alla vittoria e si toglie quando la streak va a zero.

Nel simulatore: la fiamma prima e dopo la vittoria, la riga nella prima pagina, il passaggio della mezzanotte ad app aperta. L'arrivo dell'avviso delle 20:00 va provato su un iPhone reale.
