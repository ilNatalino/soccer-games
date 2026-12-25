# Gol Games — Identikit, il secondo gioco

**In realizzazione** · 25 dicembre 2026 · sito e app iPhone · branch `feature/identikit`

Prima versione, senza media voto. Le [scelte](#scelte-da-confermare) qui sotto sono proposte mie: si possono cambiare prima di pubblicare.

## Obiettivo

Aggiungere a Gol Games un secondo gioco quotidiano a tema fantacalcio. Si vede la stagione di un calciatore in numeri e si prova a indovinare chi è. Il bello è riuscirci al primo colpo; a ogni errore arriva un indizio.

Media voto e fantamedia non ci sono: i voti di Fantacalcio.it non si possono ripubblicare senza un'autorizzazione scritta. Gol, assist e cartellini invece sono fatti.

È riuscito se:

- chi segue la Serie A ogni tanto ci arriva al primo colpo, e quasi sempre prima dell'ultimo indizio;
- la stessa sfida dà lo stesso risultato sul sito e nell'app;
- Missing XI resta com'è: regole, salvataggi, streak e promemoria.

Sarebbe un fallimento pubblicare un numero o un ruolo sbagliato: un tifoso lo nota subito.

## Cosa si vede

```
  MISSING XI   IDENTIKIT                🔊      sul sito i due giochi stanno in alto,
  ‹              Oggi                    ›      nell'app in una barra in basso

  ┌──────────────────────────────────────┐
  │ [?]  Attaccante                      │
  │      Stagione 2024-25                │
  │                                      │
  │    36            25            8     │
  │ presenze        gol          assist  │
  │              4 su rigore             │
  │    2             0            32     │
  │  gialli        rossi     da titolare │
  │ Bonus e malus    +82 · 2,28 a partita│
  └──────────────────────────────────────┘
    Piede                         destro      1° errore
    Età                   25 anni (1999)      2° errore
    Nazionalità                        ?      3° errore
    Numero di maglia                   ?      4° errore
    Squadra                            ?      5° errore

    × Moise Kean   × Ademola Lookman

  [ Chi è?                      ] [ Invia ]
    Tentativo 3 di 6                Passa
```

Il riquadro in alto è la **figurina**: maglia con il «?», ruolo, stagione e numeri. Sotto ci sono i cinque indizi, coperti finché non arriva il loro errore, e i nomi già provati.

A fine sfida la figurina si scopre: la maglia prende i colori e il numero del calciatore, al posto del ruolo c'è il nome e si leggono tutti gli indizi. Il campo di testo sparisce e compaiono titolo e frase:

| Com'è andata | Titolo | Frase |
|---|---|---|
| Al primo tentativo | Al primo colpo! | Ti sono bastati i numeri. |
| Al 2° o 3° | Occhio da osservatore | Indovinato al 2° tentativo. |
| Dal 4° al 6° | Ci sei arrivato | Indovinato al 5° tentativo. |
| Non indovinato | Ti è sfuggito | Era Mateo Retegui. |

## Come si gioca

- C'è una sfida al giorno, uguale per tutti, che cambia alla mezzanotte italiana. Si può giocare quella di oggi e quelle dei sette giorni prima, come in Missing XI. Una data senza file mostra «Sfida non disponibile».
- Si hanno sei tentativi. Ogni errore scopre un indizio, sempre in quest'ordine: piede, età con l'anno di nascita, nazionalità, numero di maglia, squadra. Vanno dal più vago al più preciso.
- Al sesto errore la sfida finisce e il nome viene rivelato.
- Il nome si sceglie da un elenco con tutti i calciatori scesi in campo in Serie A nelle stagioni del gioco, portieri compresi:
  - i suggerimenti compaiono dalla seconda lettera, al massimo cinque: prima chi ha proprio il cognome scritto, poi gli altri, in ordine alfabetico. Così `david` mostra subito Jonathan David e non cinque Davide;
  - si cerca dall'inizio di ogni parola, senza badare a maiuscole e accenti. Spazi, trattini e apostrofi separano le parole ma non contano nel confronto: `ret` trova Mateo Retegui, `de ket` Charles De Ketelaere, `savic` Sergej Milinkovic-Savic, `mbala` M'Bala Nzola;
  - sul telefono si aprono sopra il campo, così la tastiera non li copre;
  - i nomi già provati non si ripropongono;
  - toccando un suggerimento il nome va nel campo, senza inviarlo;
  - «Invia» si accende solo quando nel campo c'è il nome intero di un calciatore dell'elenco non ancora provato, con le stesse regole: `rafael leao` vale Rafael Leão. Un errore di battitura quindi non costa un tentativo;
  - con il tasto invio: se il nome è valido parte, se c'è un solo suggerimento il nome va nel campo, altrimenti non succede niente.
- «Passa» consuma un tentativo e scopre l'indizio successivo, per chi non ha un'idea. All'ultimo tentativo il pulsante si chiama «Mostra il nome» e chiude la sfida.
- I tentativi si salvano sul dispositivo dopo ogni invio. Una sfida iniziata riprende da dove era rimasta, una conclusa resta com'è. Sito e app non si scambiano i salvataggi, come per Missing XI.
- Suoni, tutti già presenti: il giro di una casella quando si scopre un indizio, l'esultanza se si indovina, il fischio con il boato al primo colpo, l'«ohhh» quando il nome viene rivelato. Il pulsante dei suoni è uno solo per i due giochi.

### I bonus e i malus

| | Peso |
|---|---|
| Gol, anche su rigore | +3 |
| Assist | +1 |
| Cartellino giallo | −0,5 |
| Cartellino rosso, anche per doppia ammonizione | −1 |

Il totale è la somma di quello che si legge sulla figurina, quindi si può rifare a mano. Retegui nel 2024-25: 25 gol, 8 assist e 2 gialli fanno 75 + 8 − 1 = **+82**, cioè 2,28 a partita su 36 presenze.

I rigori sbagliati restano fuori: Transfermarkt non li ha in questi file. Al loro posto si leggono le partite da titolare. Restano fuori anche gli autogol, che per gli attaccanti sono quasi sempre zero.

Chi viene espulso per doppia ammonizione ha un rosso e nessun giallo per quella partita.

### Perché la stagione si vede subito

Tra i primi 30 marcatori, quelli con un gol e tre presenze di differenza al massimo sono in media 3-4 nella stessa stagione e 18 su cinque stagioni. Senza la stagione il primo colpo sarebbe fortuna.

Anche così resta un dubbio vero. Nel 2024-25 Lookman ha 31 presenze, 15 gol e 5 assist, Orsolini 30 presenze, 15 gol e 5 assist: li separa il primo indizio, perché uno è destro e l'altro mancino.

## Quali calciatori

- I primi 20 di ogni stagione per bonus a partita, cioè (3 × gol + assist) ÷ presenze, con almeno 20 presenze.
- Le 13 stagioni concluse dal 2013-14, la prima con i numeri di maglia, al 2025-26: 260 sfide su 128 calciatori, più di otto mesi.
- Restano fuori i portieri, che avrebbero bisogno di altri numeri, e chi nella stagione ha giocato con due squadre di Serie A, che avrebbe due maglie.
- Lo stesso calciatore può tornare con un'altra stagione, ma non prima di 14 giorni.
- Il ruolo è uno di tre, come nel fantacalcio: difensore, centrocampista, attaccante.
- L'aggiornamento del sabato riempie anche questo calendario, senza usare crediti. Quando restano meno di 30 sfide da assegnare lo segnala. Se un giorno da oggi a otto giorni dopo resta senza sfida il comando fallisce, dopo aver salvato tutto: così il run diventa rosso prima che finiscano.

## I dati

Vengono da [transfermarkt-datasets](https://github.com/dcaribou/transfermarkt-datasets), file CSV da scaricare. La prima versione usava StrikerAPI e Wikidata, ma ogni sfida costava 17 crediti: ora i crediti servono solo a Missing XI.

| Dato | File | Regola |
|---|---|---|
| Presenze, gol, cartellini, squadra | `appearances` | Una riga per partita. Due gialli nella stessa partita sono un rosso |
| Partite da titolare, maglia | `game_lineups` | La maglia è il numero portato più spesso in quella stagione |
| Rigori segnati | `game_events` | Solo il tiro dal dischetto: il gol sulla ribattuta non è su rigore |
| Assist | `game_events` | Non contano il rigore o la punizione procurati e il tiro respinto che un altro ribatte in rete, che Transfermarkt invece conta |
| Piede, anno di nascita, nazionalità, ruolo | `players` | Tradotti in italiano. Di chi ha due nazionalità resta la prima |

L'età è quella al 31 dicembre della stagione: per il 2024-25, al 31 dicembre 2024.

**Controllo fatto.** Sui 20 calciatori del 2024-25, confrontati con StrikerAPI, coincidono presenze, gol, rigori segnati, cartellini, partite da titolare, maglia, piede ed età. Gli assist coincidono per 16 su 20: Dovbyk, Orsolini e Castellanos ne hanno uno in più, McTominay uno in meno. Il ruolo coincide per 19 su 20: Pulisic qui è un attaccante. Le altre stagioni non hanno avuto un confronto calciatore per calciatore.

**Cosa manca.** Nelle partite del 2014-15 e del 2021-22 mancano le righe di alcuni calciatori, che quindi non vengono scelti. La raccolta non si aggiorna da luglio 2026: il 2026-27 potrebbe non arrivare.

### I dubbi si risolvono a mano

L'importazione non indovina. Lascia vuoto il dato e lo segnala quando:

- mancano il piede, la nazionalità, la data di nascita o il numero di maglia, o il ruolo non è uno dei tre;
- la squadra o la nazionalità non è nelle tabelle dei nomi italiani;
- i gol delle presenze non coincidono con quelli degli eventi;
- le partite da titolare non coincidono con le presenze meno gli ingressi dalla panchina.

Una sfida con un dato vuoto non entra nel calendario. Il valore giusto si scrive in un file di correzioni, come si fa già per i nomi di Missing XI. Nelle 260 sfide i dubbi riguardavano due calciatori e sono già chiusi: la nazionalità di Quagliarella (Italia) e il piede di Luca Toni (ambidestro, come dice [FotMob](https://www.fotmob.com/it/players/30709)).

### La licenza

Chi compila la raccolta la dichiara CC0, cioè libera. Ma i dati sono presi da Transfermarkt, le cui condizioni riservano le banche dati del sito, e quel permesso non viene da Transfermarkt. Gol e presenze sono fatti; il rischio riguarda l'averli presi in blocco da lì. Va deciso prima di pubblicare.

## I file pubblicati

Il sito pubblica `/giocatore/index.json`, con lo stesso formato dell'[indice delle sfide](../sfide-json/spec.md), e un file per ogni data, `/giocatore/AAAA-MM-GG.json`:

```json
{
  "schema_version": 1,
  "date": "2027-01-04",
  "player_id": "554903",
  "name": "Mateo Retegui",
  "season": "2024-25",
  "role": "attaccante",
  "appearances": 36,
  "starts": 32,
  "goals": 25,
  "penalties_scored": 4,
  "assists": 8,
  "yellow_cards": 2,
  "red_cards": 0,
  "bonus": 82,
  "bonus_per_game": 2.28,
  "foot": "destro",
  "age": 25,
  "birth_year": 1999,
  "nationality": "Italia",
  "jersey": "32",
  "team": { "team_id": "105", "name": "Atalanta" },
  "shirt": { "color": "#1157BF", "text_color": "#FFFFFF", "accent_color": "#121212", "pattern": "stripes" },
  "names": ["Ademola Lookman", "Mateo Retegui"]
}
```

- `names` è l'elenco dei suggerimenti: chi ha almeno una presenza in Serie A dal 2013-14 al 2025-26, 2.561 nomi in tutto. Sta in ogni file, così risposta ed elenco non possono disallinearsi. Pesa circa 45 KB, meno di 20 compressi. Due nomi diversi solo per un accento, come Ederson ed Éderson, sono uno solo: scriverli è la stessa cosa.
- `shirt` ha la forma di quella di Missing XI ed è `null` per le squadre senza colori, che hanno la maglia grigia.
- `bonus` può avere mezzi punti, per esempio 48.5. La media è già arrotondata nel file, così sito e app mostrano la stessa cifra.
- Le lettere che non si riducono da sole a una lettera semplice, come la `ø` di Højlund, diventano semplici già nei dati. Altrimenti `hojlund` non troverebbe nessuno.

L'app 1.2 non chiede questi file e non se ne accorge.

Il nome tecnico, `giocatore`, è diverso da quello che si vede. Così il nome del gioco si può cambiare anche dopo la pubblicazione, senza perdere i salvataggi e senza spostare i file.

## I due giochi

### Sul sito

- Identikit ha la sua pagina, `golgames.app/identikit/`, con titolo e descrizione propri. La pagina di Missing XI resta alla radice.
- In alto, al posto del solo «MISSING XI», ci sono i nomi dei due giochi uno accanto all'altro. Quello aperto è pieno, l'altro attenuato. Entrano entrambi anche in uno schermo largo 320 punti.
- Il calendario è lo stesso componente di oggi. Dentro Identikit i giorni restano dentro Identikit.
- Sotto il calendario una riga dice le regole: «Indovina il calciatore dai numeri della sua stagione. A ogni errore arriva un indizio.»

### Nell'app

- Una barra in basso con due voci, «Missing XI» e «Identikit». Chi gioca solo a Missing XI non fa nessun tocco in più.
- L'app si riapre sull'ultimo gioco usato; la prima volta su Missing XI.
- L'animazione iniziale resta una sola e copre tutta l'app.
- Il promemoria delle 19:00 resta quello di Missing XI. Toccandolo si apre Missing XI anche se l'ultimo gioco era Identikit.
- All'apertura si scaricano i file di tutti e due i giochi, quindi entrambi funzionano senza rete.
- La prima volta che si apre Identikit compare la sua scheda «Come si gioca», che poi si riapre da un link in fondo.

```
            Come si gioca

  [?]   Ogni giorno la stagione di un calciatore
        di Serie A, raccontata dai numeri.

  [1]   Prova a indovinarlo al primo colpo.
        Hai sei tentativi.

  [↻]   A ogni errore scopri un indizio: piede,
        età, nazionalità, numero di maglia
        e squadra.

  Bonus e malus: gol +3, assist +1, giallo −0,5,
  rosso −1.

  [                 Gioca                  ]
```

## Accessibilità

- VoiceOver e gli altri lettori di schermo leggono la figurina in una frase: «Attaccante, stagione 2024-25. 36 presenze, 25 gol di cui 4 su rigore, 8 assist, 2 gialli, 0 rossi, 32 partite da titolare. Bonus e malus: più 82, 2,28 a partita.»
- Un indizio coperto si legge «Età: da scoprire». Dopo un errore si sente l'esito con il nuovo indizio: «Non è Moise Kean. Indizio: età 25 anni, nato nel 1999.»
- I nomi sbagliati hanno la ×, non solo un colore.
- Con il testo molto grande i numeri della figurina vanno in colonna.
- Con «Riduci movimento» gli indizi compaiono senza girare.
- Sul sito i suggerimenti si scorrono con le frecce, si scelgono con invio e si chiudono con esc.

## Strade considerate

**Al posto della fantamedia**

1. **Solo fatti, con il totale di bonus e malus — scelta.** Mantiene il sapore del fantacalcio, non contiene voti e chiunque può rifare il conto.
2. Una fantamedia calcolata con il 6 politico. È vicina a quella vera, ma un tifoso la confronterebbe con quella che ricorda e la direbbe sbagliata.
3. I voti di una redazione, con un accordo scritto. Si può aggiungere dopo: è una riga in più sulla figurina.

**Come si scrive il nome**

1. **Un elenco con i suggerimenti — scelta.** Ogni tentativo è un calciatore vero e un refuso non costa niente. In cambio, scorrendo l'elenco si può avere un'ispirazione.
2. La griglia di Missing XI. È già pronta, ma la lunghezza del nome e le lettere verdi direbbero più degli indizi.
3. Quattro risposte tra cui scegliere. Una su quattro si indovina a caso.

**Come si passa da un gioco all'altro nell'app**

1. **Una barra in basso — scelta.** È la soluzione standard di iOS e non aggiunge tocchi.
2. Una prima pagina con i due giochi. Aggiunge un tocco ogni giorno a chi gioca già.
3. Un menu nel titolo. Non occupa spazio, ma pochi lo scoprirebbero.

**Come si fa la pagina del sito**

1. **Una seconda pagina con lo stesso codice di base — scelta.** Ha titolo e descrizione suoi, e chi gioca a Missing XI non scarica niente in più.
2. Una sola pagina che cambia gioco secondo l'indirizzo. Un file in meno, ma stessa anteprima nei link condivisi e una regola di riscrittura su Vercel.

## Scelte da confermare

| Scelta | Perché |
|---|---|
| Il nome «Identikit» | In italiano è una parola comune, e dentro c'è «kit», la divisa. Negli Stati Uniti Identi-Kit è un marchio di [software per ritratti segnaletici](https://trademark.justia.com/866/84/identi-86684457.html): resta dentro l'app e il sito, fuori da nome, sottotitolo e parole chiave dell'App Store |
| La stagione visibile dall'inizio | Senza, il primo colpo è fortuna |
| Il ruolo sulla figurina | Nel fantacalcio si ragiona per ruoli. È quello che il calciatore ha oggi su Transfermarkt, uguale in tutte le stagioni |
| L'ordine degli indizi | Dal più vago al più preciso. Si aggiusta dopo averlo provato con qualche amico |
| «Passa» | Non era nella tua richiesta: evita di scrivere un nome a caso per avere un indizio |
| Solo i primi 20 per stagione | Sono i più riconoscibili |

## Fuori da questa versione

- Streak, jolly, trofei e promemoria di Identikit. Quelli di oggi restano di Missing XI, come deciso nelle spec della [streak](../streak/spec.md) e dei [trofei](../trofei/spec.md).
- Android, che ha una spec a parte. I file pubblicati sono già adatti.
- Portieri, stagione in corso, foto dei calciatori e stemmi.
- Condivisione del risultato, fila delle ultime sette sfide e immagine di anteprima propria per i link.

## Prima di pubblicare

Il branch non pubblica niente. Prima di unirlo a `main`, che aggiorna subito il sito:

1. Decidere se il rischio sulla licenza dei dati è accettabile: si veda [La licenza](#la-licenza).
2. Controllare a campione qualche figurina con un'altra fonte, soprattutto gli assist.
3. Provare le prime sfide con qualche amico tifoso, per capire se la difficoltà è giusta.
4. Il giorno dell'uscita svuotare il calendario di prova e riempirlo di nuovo, così le sfide usate per le prove tornano disponibili.
5. Pubblicare prima il sito e poi l'app, che scarica i file dal sito. Per l'app servono anche numero di versione, descrizione e schermate dell'App Store.

## Verifiche

Con test automatici:

- la classifica per bonus a partita; portieri, due squadre e meno di 20 presenze restano fuori;
- ogni dubbio dell'elenco qui sopra lascia il dato vuoto e lo segnala; la correzione lo riempie;
- il calendario copre da sette giorni prima a otto giorni dopo, non ripete una sfida, non riavvicina lo stesso calciatore e non usa sfide incomplete;
- presenze, gol, rigori, assist, cartellini e partite da titolare si contano giusti dai file, e una stagione incompleta resta fuori;
- l'aggiornamento del sabato non ha bisogno né dei file scaricati né della rete;
- i file pubblicati hanno tutti i campi e la risposta è sempre nell'elenco dei nomi;
- la ricerca dei nomi dà gli stessi risultati sul sito e nell'app, con un unico file di casi di prova;
- gli indizi escono nell'ordine giusto; il sesto errore e «Mostra il nome» chiudono la sfida;
- una sfida riprende dopo la chiusura, e una conclusa non si riapre;
- i salvataggi e i file di Missing XI non vengono toccati.

Sul sito, su computer e telefono, e nel simulatore: una sfida vinta al primo colpo, una al quarto, una persa, una passata, una data senza sfida, senza rete, testo molto grande, «Riduci movimento», VoiceOver.

Su un iPhone reale: l'aggiornamento sopra la 1.2 e la tastiera di sistema.

## Ticket

| Ticket | Risultato da provare | Dipende da |
|---|---|---|
| [01 · Importare i calciatori](issues/01-importare-i-calciatori.md) | Un comando riempie archivio, dubbi e calendario | — |
| [02 · Pubblicare le sfide](issues/02-pubblicare-le-sfide.md) | La build produce i file di `/giocatore/` e la ricerca trova i nomi | 01 |
| [03 · Due giochi sul sito](issues/03-due-giochi-sul-sito.md) | Si passa da Missing XI a Identikit e si vede la figurina | 02 |
| [04 · Giocare sul sito](issues/04-giocare-sul-sito.md) | Una sfida intera, dal primo tentativo alla ripresa | 03 |
| [05 · Due giochi nell'app](issues/05-due-giochi-nell-app.md) | La barra in basso e la figurina, con Missing XI identico a prima | 02 |
| [06 · Giocare nell'app](issues/06-giocare-nell-app.md) | Una sfida intera, dal primo tentativo alla ripresa | 05 |
| [07 · Come si gioca nell'app](issues/07-come-si-gioca-nell-app.md) | La scheda alla prima apertura, e poi dal link | 06 |
| [08 · Pagine e glossario](issues/08-pagine-e-glossario.md) | Privacy, Supporto, README e termini aggiornati | 04, 07 |
