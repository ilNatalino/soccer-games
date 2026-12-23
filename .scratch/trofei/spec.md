# Missing XI — Trofei

**Approvata** · 22 dicembre 2026 · realizzata sul branch `feature/trofei`, soglie da provare su un iPhone reale

## Obiettivo

Dare un motivo per tornare ogni giorno anche a chi non fa 11 su 11. La [streak](../streak/spec.md) premia chi gioca ogni giorno; i trofei crescono con ogni nome indovinato.

## I trofei

A livelli:

| Trofeo | Livelli |
|---|---|
| Titolari indovinati | 11 · 100 · 500 · 1000 |
| Indovinati al primo colpo | 1 · 10 · 50 · 200 |
| Sfide da 11 su 11 | 1 · 5 · 25 · 100 |
| Record di streak | 3 · 7 · 30 · 100 giorni |
| Portieri indovinati | 5 · 25 · 100 |
| Difensori indovinati | 10 · 50 · 200 |
| Centrocampisti indovinati | 10 · 50 · 200 |
| Attaccanti indovinati | 10 · 50 · 200 |
| Giocatori dello stesso club, uno per ogni club | 10 · 20 · 50 |

Unici:

| Trofeo | Come si sblocca |
|---|---|
| Giramondo | Indovina lo stesso giocatore con due club diversi |
| Fedelissimo | Indovina lo stesso giocatore in tre sfide |
| Saracinesca | Indovina un portiere al primo colpo |
| Zona Cesarini | Indovina un nome al sesto tentativo |
| Manita | Indovina cinque nomi al primo colpo nella stessa sfida |
| Occhio di falco | Fai 11 su 11 in 30 tentativi al massimo |

Le soglie sono stime: l'app non raccoglie statistiche. Vanno provate su salvataggi veri prima di pubblicare.

## Regole

- Conta ogni titolare indovinato, anche in una sfida non ancora conclusa o di un giorno passato. I titolari rivelati non contano.
- «Titolari indovinati», «al primo colpo» e i trofei per reparto contano le maglie: lo stesso giocatore in due sfide vale due.
- Il trofeo di un club conta i giocatori diversi: lo stesso giocatore in due sfide di quel club vale uno. Compaiono solo i club con almeno un giocatore indovinato.
- Un club si riconosce dal suo codice (`team_id`), non dal nome: i file scaricati prima del 22 dicembre 2026 chiamano ancora «Internazionale» l'Inter. Nome e maglia sono quelli della sfida più recente.
- I trequartisti contano tra i centrocampisti.
- Valgono anche le sfide giocate prima dell'aggiornamento. Il record di streak parte invece da quando la streak esiste.
- I trofei sono di Missing XI, non di tutta Gol Games, ed esistono solo nell'app.

## Cosa si vede

### La bacheca

Si apre toccando la fiamma in alto a sinistra. È la variante 8A, «Frange di metallo»: [immagine](gagliardetti-8a.png), [originale](https://claude.ai/artifact/Migr4mMzkvjPBCUJqUzPHv#artboard-GagliardettiA). Fondo verde `#10403d`, sotto la barra blu dell'app. Dall'alto:

1. **Ci sei quasi**, con il gagliardetto del trofeo più vicino: «AS Roma: ne mancano 3», e sotto «e la frangia diventa d'oro». Al singolare: «ne manca 1».
2. **Livelli**: i quattro contorni con il loro nome.
3. **Club**, quattro per riga, dal più indovinato. Finché è vuota: «Qui arrivano i club dei giocatori che indovini.»
4. **Traguardi**, tre per riga: gli altri otto trofei a livelli.
5. **Imprese**, tre per riga: i sei trofei unici.

Il contorno dice il livello:

| Livello | Bordo e frangia | In più |
|---|---|---|
| Ancora chiuso | Tratteggio, senza frangia | Solo il numero o il disegno |
| Bronzo | Bronzo, frangia corta | Una stella |
| Argento | Argento, frangia media | Due stelle |
| Oro | Oro, frangia lunga | Tre stelle e due nappe |
| Tricolore | Verde, bianco e rosso, frangia lunga | Quattro stelle e due nappe |

- Il tricolore esiste solo per i trofei a quattro livelli. Gli altri finiscono con l'oro.
- Le stelle restano perché il livello non dipenda solo dal colore.
- I club hanno i colori e il motivo della maglia della sfida; senza palette, il grigio della maglia neutra. Nessuno stemma.
- Le Imprese hanno il contorno azzurro. Quelle ancora chiuse dicono come si sbloccano.
- Sotto ogni gagliardetto: il nome e «47 di 50», oppure «52, completo» all'ultimo livello.
- I gagliardetti sono disegnati nel codice, come le maglie.

### Il pop-up

Appena un nome giusto sblocca un trofeo, il gagliardetto esce dall'alto dello schermo come i trofei delle console:

- arriva quando le lettere hanno finito di girare, così non anticipa l'esito, e sta sopra anche al pannello del tentativo;
- un cerchio con il gagliardetto che oscilla si allarga in «Nuovo gagliardetto» e «Portieri, argento», resta circa tre secondi e si richiude;
- quando si allarga suonano tre note brevi in salita, anche con «Riduci movimento»; seguono il pulsante 🔊/🔇 e il silenzioso;
- più trofei insieme escono uno dopo l'altro, ognuno con il suo suono;
- non ferma il gioco: i tocchi passano sotto;
- i trofei già vinti prima dell'aggiornamento non vengono annunciati;
- con «Riduci movimento» sfuma soltanto; VoiceOver legge «Nuovo gagliardetto: Portieri, argento».

### A sfida conclusa

Nel [riepilogo della sfida](../riepilogo/spec.md) non compaiono né i trofei vinti né «Ci sei quasi»: stanno nel pop-up e nella bacheca. Il gagliardetto del riepilogo usa gli stessi bordi ma non è un trofeo.

### Come si sceglie «Ci sei quasi»

- È il trofeo a livelli con la parte più grande già fatta verso il prossimo livello. A parità vince quello a cui manca meno.
- Il record di streak è escluso: per batterlo bisogna ripartire da zero, quindi «ne mancano 9» sarebbe falso.
- Se tutti i trofei sono completi, o non c'è ancora nessun nome indovinato, la riga non compare.

### VoiceOver

- La fiamma diventa un pulsante: legge la streak come oggi, poi «Apre streak, notifiche e trofei».
- Ogni gagliardetto si legge intero: «AS Roma, livello argento, 47 di 50». Quelli chiusi: «Occhio di falco, da sbloccare, 11 su 11 in 30 tentativi al massimo».

## Approcci considerati

- **Calcolati dalle sfide salvate (scelta).** L'app rilegge le sfide giocate e ricalcola i trofei. Contano le partite passate, non c'è un secondo salvataggio da tenere allineato e una soglia cambiata vale subito. Chi elimina l'app perde i trofei, come la streak.
- **Contatori aggiornati mentre si gioca.** Evitano di rileggere le sfide, ma partono da zero o richiedono un recupero, e possono sbagliarsi.
- **Game Center.** I trofei restano anche senza l'app e gli amici li vedono. Apple però accetta 100 obiettivi per app, e i soli club sarebbero 41 × 3 = 123. Serve anche un'immagine per ognuno.

## Cosa si tocca

- App: un calcolo nuovo che legge i file delle sfide e i tentativi salvati, la schermata della bacheca, il pop-up, `GuessView`, `StreakBadge` in `RootView`.
- `public/supporto.html`: come funzionano i trofei.
- `public/privacy.html`: nessun dato nuovo viene salvato; va solo riletta.
- `CONTEXT.md`: le voci «Trofeo» e «Bacheca».

## Fuori

- Obiettivo del giorno.
- Trofei legati all'orario: l'app non salva quando si gioca.
- Trofei sul sito, iCloud e Game Center.
- Notifiche sui trofei.

## Verifiche

Con test automatici:

- ogni trofeo si sblocca alla sua soglia e non prima;
- un titolare rivelato non conta;
- lo stesso giocatore in due sfide dello stesso club vale uno per il club e due per il totale;
- Giramondo richiede due club diversi, Fedelissimo tre sfide;
- due file con lo stesso `team_id` e nomi diversi danno un solo club;
- «Ci sei quasi» sceglie il trofeo più vicino e mai il record di streak;
- ogni nome sblocca solo i suoi trofei, un nome sbagliato nessuno, e un record di streak eguagliato non si annuncia.

Nel simulatore: la bacheca vuota, a metà e piena, l'apertura dalla fiamma, il pop-up sopra il pannello e i tocchi sotto, il testo grande e VoiceOver.
