# Missing XI — App iPhone, versione finale

**Approvata** · 19 dicembre 2026 · le novità restano da decidere

## Obiettivo

Raccogliere quello che serve, dopo la [prima versione](../app-ios/spec.md), per pubblicare l'app sull'App Store e completarla. Le voci di «Da portare dal sito» hanno già un comportamento concordato. Le altre sono proposte: ciascuna va decisa, e quelle approvate avranno una spec di dettaglio prima di essere realizzate.

## Da portare dal sito

- **Suoni**, come nei [suoni della sfida](../suoni-sfida/spec.md):
  - stessi momenti e stesse regole: tac, flip, ding, cori, fischio e boato;
  - silenzio quando si riprende una sfida;
  - solo i cori con «Riduci movimento»;
  - pulsante 🔊/🔇 che ricorda la scelta.

  Su iPhone l'audio rispetta il silenzioso e lascia continuare la musica di altre app. Si riusano i file CC0 di `public/sounds/`. Tac, flip e ding oggi sono sintetizzati in `src/sound.ts`: chi li realizza decide se sintetizzarli anche in Swift o registrarli in file brevi.
- **Prima pagina e ola** della vittoria. A sfida conclusa compare una prima pagina con un titolo e una frase che dipendono dai titolari indovinati: 11, da 8 a 10, almeno 4, oppure meno. Con 11 su 11 i giocatori sul campo fanno l'ola, tranne con «Riduci movimento». Questo comportamento oggi esiste solo nel codice del sito (`frontPage` e `waving` in `src/Game.vue`, commit `9e633de`), non in una spec: va trascritto in una spec quando si porta.

## Novità solo iPhone (da decidere)

- **Vibrazioni** negli stessi momenti dei suoni principali: una leggera all'invio, una più marcata al titolare indovinato, una di successo alla fine della sfida. Seguono l'impostazione di sistema delle vibrazioni.
- **Tastiera della sfida**: una tastiera a schermo in stile Wordle, con le lettere colorate secondo i tentativi della maglia selezionata.
  - Pro: rende il gioco più leggibile.
  - Contro: si perdono dettatura e funzioni della tastiera di sistema, quindi va curata a parte per VoiceOver.
- **Sincronizzazione iCloud dei progressi** tra i dispositivi della stessa persona, con il key-value store di iCloud. È semplice perché i progressi sono piccoli, ma c'è un limite di 1 MB, quindi le sfide più vecchie andranno tolte.
- **Widget nella schermata Home** con la sfida di oggi e lo stato, per esempio «Milan–Inter 2009 · 3 su 11». Richiede di condividere sfide e progressi tra app e widget (App Group).
- **Condivisione del risultato** con il pannello di condivisione di iOS. Un testo senza spoiler, del tipo «Missing XI · 19 dicembre · 7 su 11 · 20 tentativi», più il link. Il sito non ce l'ha: conviene una sola spec che valga per entrambi.
- **Interruttore del promemoria** dentro l'app, per chi ha detto no alla prima richiesta e poi cambia idea.
- **Archivio delle sfide passate** oltre i sette giorni. I file ci sono già tutti, quindi lato app basta il calendario.

## Richiedono un servizio in più (da decidere più avanti)

- **Classifica giornaliera con Game Center**, usando le classifiche ricorrenti. Servono due cose:
  - un punteggio espresso in un solo numero (prima i titolari indovinati, poi meno tentativi);
  - file delle sfide che non mostrino i giorni futuri, altrimenti si può barare. Si ottiene con una piccola funzione su Vercel.
- **Statistiche globali**, del tipo «il 34% ha indovinato Totti». Serve un backend che raccolga i risultati, e l'etichetta privacy dell'App Store cambia.

## Pubblicazione sull'App Store

Necessaria per la versione finale, qualunque novità venga scelta.

- **Nome e marchi.** Niente «Serie A» nel nome, nel sottotitolo o nelle parole chiave, e nessuno stemma o logo di club e leghe. Squadre e calciatori compaiono solo come dati della partita. Si evita così un rifiuto per proprietà intellettuale.
- **Dati.** Va verificato che i termini di StrikerAPI permettano di usarne i dati in un'app distribuita sull'App Store.
- **Suoni.** Vanno conservate le fonti e le licenze CC0 dei file.
- **Dominio.** Le sfide devono passare dal dominio definitivo prima della prima versione pubblica, perché l'indirizzo resta scritto nelle versioni installate.
- **Scheda dello store.** Servono:
  - icona;
  - schermate per l'App Store;
  - descrizione e parole chiave;
  - URL di supporto;
  - URL della privacy policy, obbligatoria anche senza dati raccolti;
  - questionario sull'età.
- **Privacy.** L'etichetta resta «Nessun dato raccolto» finché non ci sono classifiche, statistiche o analytics.
- **Prezzo.** Da decidere: gratuita, a pagamento o con acquisti nell'app.
- **TestFlight esterno.** Un giro con tester esterni prima di inviare l'app in revisione.

## Ordine proposto

1. Suoni, prima pagina e ola, per arrivare alla parità con il sito.
2. Pubblicazione: le voci qui sopra, poi la prima versione pubblica.
3. Le novità solo iPhone approvate, una alla volta, come aggiornamenti.
4. Classifiche e statistiche, se e quando servono.

## Verifiche

Ogni voce approvata riceve la propria spec con le sue verifiche. Per suoni, prima pagina e ola valgono le verifiche del sito, ripetute su iPhone con il silenzioso attivo, in cuffia, con musica in riproduzione e con «Riduci movimento».

## Ticket

| Ticket | Risultato da provare | Dipende da |
|---|---|---|
| [01 · Suoni della sfida](issues/01-suoni-della-sfida.md) | Gli stessi suoni del sito, con il silenzioso dell'iPhone rispettato | [App iPhone 03](../app-ios/issues/03-formazione-risultato-e-ripresa.md) |
| [02 · Prima pagina e ola](issues/02-prima-pagina-e-ola.md) | Prima pagina per fascia di risultato e ola con 11 su 11 | [App iPhone 03](../app-ios/issues/03-formazione-risultato-e-ripresa.md) |
| [03 · Nome, marchi e licenze](issues/03-nome-marchi-e-licenze.md) | Nome senza «Serie A», termini StrikerAPI e licenze dei suoni verificati | — |
| [04 · Dominio definitivo](issues/04-dominio-definitivo.md) | Le sfide passano dal tuo dominio | — |
| [05 · Scheda dello store e privacy](issues/05-scheda-dello-store-e-privacy.md) | Scheda completa in App Store Connect | 03 |
| [06 · Prima versione pubblica](issues/06-prima-versione-pubblica.md) | TestFlight esterno, revisione e pubblicazione | 01, 02, 04, 05 |
| [07 · Scegliere le novità](issues/07-scegliere-le-novita.md) | Una decisione per ogni proposta, e per quelle approvate una spec propria | — |
