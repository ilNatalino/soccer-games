# Missing XI — Streak, jolly e promemoria

**Approvata** · 23 dicembre 2026 · per la versione dopo la 1.1

Sostituisce la versione approvata il 22 dicembre, quella dell'11 su 11 con l'avviso delle 20:00, realizzata nella 1.1. Il lavoro è diviso nel [piano](piano.md).

## Obiettivo

Far tornare ogni giorno chiunque giochi, non solo chi indovina tutto. Tre cose insieme:

1. la streak premia chi gioca ogni giorno;
2. un jolly la salva quando si salta un giorno;
3. un solo promemoria, alle 19:00, incuriosisce con la partita del giorno.

Il riferimento è Duolingo. Quando ha legato la streak a una sola lezione, invece che all'obiettivo giornaliero, un A/B test ha dato [+3,3% di utenti ancora attivi dopo 14 giorni e +19% di nuovi utenti con una streak](https://blog.duolingo.com/improving-the-streak). Sono numeri loro, non una previsione per noi.

## Streak

- È il numero di sfide del giorno fatte di fila.
- Una sfida è **fatta** quando tutte le maglie sono chiuse e almeno un nome è indovinato. Vale anche se si chiude con «Concludi».
- Conta solo la sfida di «Oggi», entro mezzanotte ora italiana. Vale il momento dell'ultimo invio o di «Concludi», non la fine delle animazioni.
- Un nome rivelato non azzera più niente.
- Una sfida conclusa senza nessun nome indovinato non è fatta: quel giorno vale come saltato.
- Le sfide dei sette giorni precedenti restano giocabili, ma non aggiungono né recuperano giorni.
- Un giorno senza sfida pubblicata non è un giorno saltato.
  - Limite noto, come prima: se quel giorno viene riempito in ritardo dal calendario, risulta saltato.
- Il record è la streak più lunga mai raggiunta e non scende mai.

## Jolly

- Se ne guadagna uno ogni volta che la streak arriva a un multiplo di 7: 7, 14, 21 e così via.
- Se ne tengono al massimo 2. Con 2 jolly, il settimo giorno non ne aggiunge altri.
- Si usa da solo: ogni giorno saltato consuma un jolly. La streak resta com'è, senza crescere per il giorno saltato.
- Se i giorni saltati sono più dei jolly, la streak va a zero e i jolly restano per la prossima.
- Non si comprano e non si ottengono guardando pubblicità.

| Situazione | Streak | Jolly |
|---|---|---|
| Fatta la settima sfida di fila | 7 | 1 |
| Saltato un giorno, poi si riapre l'app | 7 | 0 |
| Fatta la sfida di oggi | 8 | 0 |
| Saltati due giorni con un solo jolly | 0 | 1 |

## Promemoria

Una sola notifica al giorno, alle **19:00 ora italiana**. Sostituisce quella delle 9:00 e l'avviso delle 20:00.

- Arriva solo se la sfida di oggi non è ancora conclusa. Se è già arrivata, sparisce dal Centro Notifiche quando la concludi.
- L'ora è italiana anche all'estero, perché la sfida cambia alla mezzanotte italiana.
- È programmata sul telefono, senza server.
- Se la tocchi si apre la sfida di oggi, anche se avevi lasciato l'app su un altro giorno o nella bacheca.

### Il testo

Il titolo resta «Missing XI». Il testo nomina la partita, la squadra da indovinare e fa una domanda:

> AC Milan-Inter 2009, formazione Inter: chi c'era in porta?

La domanda ruota ogni giorno in quest'ordine, quindi non è mai la stessa per due giorni di fila:

| Giorno | Domanda | Se manca il dato |
|---|---|---|
| 1 | chi c'era in porta? | c'è sempre |
| 2 | chi ha segnato? | quanti titolari ricordi? |
| 3 | chi giocava in attacco? | quanti titolari ricordi? |
| 4 | chi aveva il 10? | quanti titolari ricordi? |

Nelle 43 sfide pubblicate finora portiere e attaccanti ci sono sempre, un marcatore della squadra da indovinare in 34 e un titolare con il 10 in 20.

Se quella sera la streak è ancora viva, contando anche i jolly, si aggiunge: «Continua la tua streak di 5 giorni.» Con 1: «di 1 giorno». Se si è persa, la notifica non ne parla. Senza rete, i giorni passati non ancora scaricati valgono come saltati: nel dubbio la streak non si nomina.

### Quali giorni copre

- A ogni apertura, all'uscita, a ogni sfida conclusa e dopo il sì al permesso, l'app riprogramma i 14 giorni successivi.
- La partita si conosce solo per le sfide già scaricate: da 2 a 8 giorni avanti, secondo quanto manca all'aggiornamento del sabato. Per gli altri giorni il testo è «La sfida di oggi ti aspetta.»
- Dopo 14 giorni senza aprire l'app le notifiche smettono. Riprendono alla prima apertura.

### Permesso e sezione «Notifiche»

- Dopo la prima sfida conclusa resta la domanda di oggi: «Vuoi un promemoria per la sfida di domani?»
- Nella bacheca c'è la sezione «Notifiche», con l'interruttore «Promemoria alle 19:00». Serve a chi cambia idea, in un senso o nell'altro:

| Permesso di iOS | L'interruttore | Se lo tocchi |
|---|---|---|
| Mai chiesto | Spento | Compare la richiesta di iOS; resta acceso solo con un sì |
| Dato | Come l'hai lasciato, acceso la prima volta | Si accende o si spegne |
| Negato | Spento | Si aprono le impostazioni delle notifiche dell'app |

## Cosa si vede

### In alto a sinistra

```
 🔥 5         MISSING XI         🔊
```

| Sfida di oggi | Fiamma | VoiceOver |
|---|---|---|
| Da concludere | Solo contorno | «Streak: 5 giorni, sfida di oggi da concludere» |
| Fatta | Piena, arancione | «Streak: 5 giorni, sfida di oggi fatta» |
| Fatta con 11 su 11 | Piena, azzurra `#8fb7ff` | «Streak: 5 giorni, sfida di oggi fatta con 11 su 11» |
| Conclusa senza nomi indovinati | Solo contorno | «Streak: 5 giorni» |

- La fiamma dell'11 su 11 non è tricolore, a differenza dei gagliardetti: la fiamma tricolore è un simbolo politico.
- Il numero e la fiamma cambiano quando le lettere dell'ultima maglia hanno finito di girare, non prima.

### Nella bacheca

Si apre ancora toccando la fiamma. In cima, prima dei club, ci sono due sezioni nuove. «Notifiche» sta in alto, così si trova senza scorrere tutti i trofei:

```
 Streak
    5            12           1 di 2
  giorni       record         jolly
 Un jolly ogni 7 giorni di fila. Salva la
 streak se salti un giorno.

 Notifiche
 Promemoria alle 19:00              ( ●)
 Solo se non hai ancora concluso la sfida.
```

Con il permesso negato, sotto l'interruttore si legge invece: «Le notifiche sono bloccate nelle impostazioni di iOS.»

### Quando un jolly si guadagna o si usa

- **Guadagnato:** nel riepilogo della sfida di oggi, sotto i numeri: «Hai un jolly in più: salva la streak se salti un giorno.»
- **Usato:** sopra la sfida di oggi, finché non la concludi: «Un jolly ha salvato la tua streak. Te ne resta 1.» Oppure «2 jolly hanno salvato la tua streak. Non te ne restano.»
- **Streak persa:** nessun messaggio, solo lo zero accanto alla fiamma. [Insistere su un fallimento recente di solito non aiuta](https://www.colorado.edu/business/news/2023/04/20/research-streaks-marketing-tech-barasch).

## Passaggio dalla 1.1

- Streak e record restano. I jolly partono da zero.
- Una sfida già conclusa oggi con la 1.1, senza 11 su 11, non viene ricontata. Quella sera la notifica non arriva.
- Alla prima apertura l'app toglie la notifica ripetuta delle 9:00 e l'avviso delle 20:00, poi programma quella delle 19:00. Senza questo passo arriverebbero tutte e tre. Fino a quell'apertura restano le vecchie.
- Chi aveva accettato il promemoria non riceve una nuova richiesta.

## Approcci considerati

**Cosa fa crescere la streak**

- **Sfida conclusa con almeno un nome (scelta).** È alla portata di tutti, ma chiede di giocare davvero.
- **11 su 11 con i jolly.** Resta un premio per pochi, e i jolly finirebbero subito.
- **Basta aprire l'app.** È la regola più facile, ma il numero non direbbe più niente.

**Come si usa il jolly**

- **Calcolato quando si apre l'app (scelta).** A mezzanotte l'app di solito è chiusa. I giorni saltati si ricavano dalle sfide salvate, come oggi, e il jolly si scala una volta sola.
- **Attivato a mano prima di saltare.** Chi si dimentica di giocare si dimentica anche del jolly.

**Come parte la notifica**

- **Una per giorno, programmata sul telefono (scelta).** Può nominare la partita e non cambia l'etichetta «Nessun dato raccolto». In cambio conosce solo le sfide già scaricate.
- **Una sola notifica ripetuta.** È quella di oggi: il testo è sempre uguale e arriva anche a chi ha già giocato.
- **Push da un server.** Il testo sarebbe sempre giusto, ma servono un server, un registro dei dispositivi e una nuova informativa.

## Cosa si tocca

- App: `Streak` (regola, jolly, salvataggio), `GameState` (quando una sfida è fatta), `Reminder` (le notifiche dei 14 giorni, le vecchie da togliere), `ChallengeView` (avviso del jolly usato), `RecapView` (jolly guadagnato), `StreakBadge` e `RootView`, `TrophiesView` (sezioni «Streak» e «Notifiche»).
- `public/privacy.html`: i jolly e la scelta del promemoria tra i dati sul dispositivo, e una sola notifica alle 19:00. Va pubblicata insieme all'aggiornamento, perché la 1.1 usa ancora le vecchie regole.
- `public/supporto.html`: come funzionano streak e jolly, e come si spegne il promemoria dall'app.
- `CONTEXT.md`: la voce «Streak» e una nuova voce «Jolly».
- Le altre spec: l'obiettivo dei [trofei](../trofei/spec.md), che dice «la streak premia solo la sfida perfetta», e il promemoria nella [prima spec dell'app](../app-ios/spec.md), che era alle 9:00 e non rivelava la partita.

Il trofeo «Record di streak» tiene le soglie 3, 7, 30 e 100, che con la nuova regola diventano più facili. L'11 su 11 ha già il suo trofeo.

Il salvataggio resta di Missing XI, non di tutta Gol Games: un secondo gioco avrà la sua streak.

## Fuori

- Streak e jolly sul sito.
- Sincronizzazione iCloud: streak e jolly si perdono eliminando l'app.
- Una streak separata per gli 11 su 11 di fila.
- Una schermata di impostazioni: per un solo interruttore basta una sezione.
- Scelta dell'ora del promemoria.
- Download delle sfide ad app chiusa, per conoscere più partite in anticipo.
- Difese contro chi sposta la data del telefono, finché non c'è una classifica.

## Verifiche

Con test automatici:

- una sfida conclusa con un solo nome indovinato conta, con zero no; un nome rivelato non azzera la streak;
- «Concludi» conta se c'è almeno un nome indovinato;
- vincere una sfida passata o riaprirne una già fatta non cambia niente;
- un giorno senza sfida non consuma jolly;
- il jolly arriva a 7 e a 14, e mai oltre 2;
- un giorno saltato con un jolly lascia la streak com'è, due giorni saltati con un jolly la azzerano e lasciano il jolly;
- riaprire l'app più volte dopo un giorno saltato consuma un solo jolly;
- i giorni saltati scoperti solo dopo il download danno lo stesso risultato;
- un salvataggio della 1.1 si legge con zero jolly;
- la notifica è alle 19:00 di Roma, d'inverno e d'estate, anche se il telefono usa un altro calendario;
- la sera di una sfida conclusa non c'è notifica, e non ce n'è mai più di una al giorno;
- la domanda non si ripete per due giorni di fila e, senza marcatori o senza il 10, usa quella di riserva;
- la frase sulla streak compare solo nei giorni in cui la streak è ancora viva;
- le notifiche della 1.1 vengono tolte, e con l'interruttore spento non se ne programma nessuna.

Nel simulatore: le quattro fiamme, la bacheca con 0, 1 e 2 jolly, i messaggi del jolly guadagnato e usato, la sezione «Notifiche» nei tre stati del permesso, il testo grande e VoiceOver.

Su un iPhone reale: l'arrivo alle 19:00, l'aggiornamento sopra la 1.1 con il promemoria già accettato, e la mezzanotte con l'app aperta.
