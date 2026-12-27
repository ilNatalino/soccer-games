# Gol Games 1.3 sull'App Store: testi e passi

Versione **1.3**, build **4**. I testi della 1.2 sono stati letti dalla [pagina pubblica](https://apps.apple.com/it/app/golgames/id6849997805) il 27 dicembre 2026. Sottotitolo e parole chiave si vedono solo in App Store Connect: confrontali prima di sostituirli.

## Novità di questa versione

```
• Identikit, il secondo gioco: ogni giorno i numeri di un calciatore in una sua stagione. Hai sei tentativi per capire chi è.
• A ogni errore scopri un indizio: piede, età, nazionalità, numero di maglia e squadra.
• «Condividi» manda a un amico la sfida di Identikit, con i numeri ma senza il nome.
• Identikit ha la sua streak, con i suoi jolly.
• Si passa da un gioco all'altro con la barra in basso.
```

## Descrizione

Cambia rispetto alla 1.2: ora i giochi sono due, il risultato è un gagliardetto e non più una prima pagina, il promemoria è alle 19 e non alle 9.

```
Il calcio, a memoria.

Gol Games è una raccolta di giochi per chi ricorda le partite meglio dei compleanni. Ogni giorno trovi due sfide nuove: una formazione da ricostruire e un calciatore da riconoscere.

MISSING XI
Una partita storica del calcio italiano e la formazione di una delle due squadre. A te il compito di ricordare gli undici titolari.
• Tocca una maglia sul campo e scrivi il nome del titolare.
• Ogni lettera si colora: verde se è al posto giusto, ocra se è nel nome ma altrove, grigia se non c'è.
• Hai sei tentativi per maglia. Il pallone indica chi ha segnato.
• Quando vuoi, «Concludi» rivela i titolari che mancano.
• Alla fine ricevi un gagliardetto con i colori della maglia. Con 11 su 11 ha il bordo tricolore e la squadra ti fa l'ola.

IDENTIKIT
I numeri di un calciatore in una sua stagione: presenze, gol, assist, rigori e cartellini. Chi è?
• Scrivi un nome e sceglilo dall'elenco. Hai sei tentativi.
• A ogni errore scopri un indizio: piede, età, nazionalità, numero di maglia e squadra.
• Alla fine puoi sfidare un amico: riceve i numeri, non il nome.

OGNI GIORNO
• Le sfide cambiano a mezzanotte, ora italiana, e sono uguali per tutti.
• Nel calendario ritrovi quelle dei sette giorni precedenti.
• Le sfide già scaricate si giocano anche senza rete.
• Ogni gioco ha la sua streak, e un jolly la salva se salti un giorno.
• I trofei di Missing XI premiano i titolari indovinati, club per club.
• Se vuoi, un promemoria alle 19 ti ricorda la sfida di Missing XI che non hai ancora concluso.

DETTAGLI CHE CONTANO
• Cori, fischio e boato dello stadio, da spegnere con un tocco. L'app rispetta il silenzioso.
• Nessun account, nessuna pubblicità, nessun dato raccolto: i progressi restano sul tuo dispositivo.

Gol Games è un'app indipendente e non ufficiale. Squadre e calciatori sono citati solo come dati delle partite.
```

## Nome, sottotitolo e parole chiave

Il 27 dicembre 2026, cercando «golgames» in Italia, l'app è l'unico risultato. Con «gol games» staccato non esce nei primi 50, e nemmeno con «identikit». La pagina pubblica non mostra un sottotitolo.

| Campo | Proposta | Massimo |
|---|---|---|
| Nome | `Gol Games`, se Apple lo accetta; altrimenti resta `GolGames` | 30 |
| Sottotitolo | `Quiz di calcio ogni giorno` | 30 |
| Parole chiave | `gol,games,identikit,missing xi,formazioni,calciatori,indovina,giocatore,titolari,trivia,sport` | 100 |
| Testo promozionale | `Ora i giochi sono due: con Identikit indovini il calciatore del giorno dai numeri di una sua stagione.` | 170 |

Mai «Serie A», «Fantacalcio» o nomi di altri giochi: sono marchi.

## Schermate

Le otto immagini `app-store-1.png` … `app-store-8.png`, in quest'ordine, al posto delle cinque della 1.2. Misurano 1206 × 2622 (iPhone da 6,3 pollici). Si rifanno con `node .scratch/schermate-app-store/render.mjs`.

## Passi

1. In Xcode: Window → Organizer → **MissingXI 1.3 (4)** → Distribute App → App Store Connect → Upload.
2. Quando la build compare in TestFlight, installala sul tuo iPhone. Prende il posto di Gol Games e tiene streak e trofei. Prova una sfida intera nei due giochi e «Condividi» fino al messaggio mandato.
3. In App Store Connect crea la versione 1.3, incolla i testi, sostituisci le schermate e scegli la build 4.
4. Privacy («Nessun dato raccolto»), età e prezzo non cambiano. La crittografia è già dichiarata nell'app.
5. Invia in revisione.
6. Dopo il caricamento, unisci `release/ios-1.3` a `main` e metti il tag `v1.3` sul commit che alza la versione, come per la 1.1 e la 1.2.

## Già controllato

- L'archivio è firmato, ha versione 1.3 (4) e scarica le sfide da `https://golgames.app`.
- Nel simulatore (iOS 27.2) l'aggiornamento dalla 1.2 tiene la streak e i nomi già indovinati, e scarica Identikit.
- Il calendario di Identikit arriva al 2 gennaio 2027. Il lavoro automatico del sabato lo riempirà per la prima volta proprio quel giorno; in una copia pulita del progetto lo script funziona. Domenica 3 gennaio conviene guardare che la sfida ci sia.

## Non ancora provato

- iOS 17 e 18, che l'app dichiara di supportare: su questo Mac non c'è un simulatore con quelle versioni.
- Le altre prove su telefoni veri: [grafica](../identikit-grafica/issues/08-prove-su-telefoni-veri.md) e [condivisione](../identikit-condividi/issues/06-prove-su-telefoni-veri.md).
