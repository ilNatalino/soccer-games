# Missing XI — App iPhone, prima versione

**Pronta per lo sviluppo** · 19 dicembre 2026

## Obiettivo

Portare Missing XI sull'App Store come gioco quotidiano nativo, più curato del sito, a cui si torna ogni giorno. La prima versione contiene il cuore del gioco e il promemoria giornaliero, e si prova su TestFlight. Suoni, ola e prima pagina arrivano con la [versione finale](../app-ios-versione-finale/spec.md).

Le regole del gioco restano quelle della [prima versione MVP](../mvp/spec.md) e delle [animazioni della sfida](../animazioni-sfida/spec.md). Questa spec descrive solo quello che cambia su iPhone. Le sfide arrivano dai [file delle sfide](../sfide-json/spec.md).

## Decisioni

- App nativa in SwiftUI, iOS 17 o successivo, solo iPhone in verticale.
- Il progetto Xcode sta in `ios/` in questo repository e usa le cartelle sincronizzate di Xcode. Il sito resta nella radice.
- Build e caricamento su TestFlight si fanno a mano da Xcode.
- Le sfide sono file statici su Vercel. L'indirizzo è il dominio definitivo, se c'è già, altrimenti `soccer-games-weld.vercel.app`, scritto in un solo punto del codice.

## Comportamento concordato

### Sfide e calendario

- Il giorno segue il fuso `Europe/Rome`, come sul sito, così tutti giocano la stessa sfida. A mezzanotte di Roma, o al ritorno dell'app in primo piano, «Oggi» passa al giorno nuovo.
- Il calendario mostra oggi e i sette giorni precedenti, come sul sito. Una data senza file mostra «Sfida non disponibile».
- A ogni apertura e a ogni ritorno in primo piano l'app scarica `index.json` e i file delle date nuove o cambiate. Li conserva sul telefono, futuri compresi.
- Senza rete l'app usa i file salvati senza mostrare errori. Se manca proprio la sfida scelta, mostra «Sfida non disponibile» e spiega che serve la connessione per scaricarla. Al primo avvio senza rete mostra lo stesso messaggio.
- Se `schema_version` supera quella che l'app conosce, al posto delle nuove sfide compare «Aggiorna l'app per giocare le nuove sfide». Le sfide già salvate restano giocabili.

### Gioco

- Valgono le stesse regole del sito:
  - sei [tentativi](../../CONTEXT.md) per maglia e feedback Wordle;
  - spazi della griglia già al loro posto e invio solo a riga completa;
  - pallone accanto alle maglie dei marcatori;
  - contatore dei tentativi sotto ogni nome visibile;
  - «Concludi» con la conferma «Vuoi rivelare i N titolari rimasti?»;
  - risultato del tipo «7 su 11 indovinati · 20 tentativi».
- La maglia usa la palette di `shirt` con il suo motivo (`stripes`, `halves`, `trim`, `sleeves`, `bands`, `cross`). Il portiere ha la maglia a tinta unita, come sul sito.
- Si scrive con la tastiera di sistema, in maiuscolo, senza correzione automatica né suggerimenti. Accenti e simboli si riducono alle lettere della griglia mentre scrivi.
- Le animazioni seguono la [spec del sito](../animazioni-sfida/spec.md):
  - le caselle girano una alla volta (70–80 ms l'una, entro circa 800 ms);
  - la maglia del [titolare indovinato](../../CONTEXT.md) riceve un accento;
  - il risultato compare dopo l'ultima casella.

  Con «Riduci movimento» attivo tutto compare subito.
- Con VoiceOver si leggono le stesse informazioni del sito. Ogni maglia indica «Marcatore» e il numero di tentativi. Ogni casella indica «posizione corretta», «presente altrove» o «assente», e a schermo compaiono anche i simboli ✓ ↔ ×.

### Progressi

- Dopo ogni invio l'app salva sul telefono i tentativi, la maglia selezionata, la conclusione anticipata e i nomi usati. Li salva per partita e squadra, come il sito (`game_id` e `team_id`).
- Una sfida in corso riprende da dove l'avevi lasciata, anche dopo la chiusura forzata dell'app. Una sfida conclusa resta definitiva.
- Se un nome viene corretto dopo che hai iniziato la sfida, continui con il nome salvato, come sul sito.
- I progressi non si sincronizzano con il sito né tra dispositivi diversi.

### Promemoria

Vale fino alla versione 1.1. Da quella dopo c'è una notifica alle 19:00 che nomina la partita e si spegne anche dall'app: la descrive la [spec della streak](../streak/spec.md).

- Quando concludi la prima sfida, l'app chiede «Vuoi un promemoria per la sfida di domani?». Solo se rispondi sì compare la richiesta di permesso di iOS.
- Il promemoria è una notifica locale che si ripete ogni giorno alle 9:00, ora del telefono, con un testo che non rivela la partita. Si spegne dalle Impostazioni di iOS.
- Se rispondi no, l'app non lo chiede più. In questa versione non c'è un altro modo per attivarlo dall'app.

## Fuori da questa versione

- Suoni, ola, prima pagina, vibrazioni, tastiera colorata, sincronizzazione iCloud e widget: sono nella [versione finale](../app-ios-versione-finale/spec.md).
- iPad, orientamento orizzontale, Android e la sfida demo del derby.
- Sfide incluse nell'app per il primo avvio. Una versione resta sullo store per mesi, mentre il calendario mostra solo gli ultimi sette giorni: le sfide incluse sarebbero già scadute. Chi scarica dall'App Store ha comunque la rete.

## Strade considerate

1. **App nativa in SwiftUI — scelta.** Offre la sensazione migliore e apre a widget, Game Center e vibrazioni. In cambio la logica di gioco va riscritta in Swift, ma i file delle sfide la riducono alla valutazione dei tentativi e alla presentazione.
2. Capacitor intorno al sito Vue. Riusa quasi tutto il codice, ma resta una pagina web dentro l'app: rende meno sul piano della sensazione, che è il motivo dell'app.
3. PWA da aggiungere alla schermata Home. Costa poche ore, ma non entra nell'App Store.
4. Expo/React Native o Flutter. Sarebbe una riscrittura come SwiftUI, utile solo per avere anche Android, che non è richiesto.

## Indicazioni per l'implementazione

- Configurare su Vercel l'«Ignored Build Step» con `git diff --quiet HEAD^ HEAD -- . ':!ios'`, così i commit che toccano solo `ios/` non rifanno il deploy del sito. Aggiungere `xcuserdata/` e `DerivedData/` a `.gitignore`.
- Prima del deploy dei file delle sfide si può puntare l'app a `npm run build && npx vite preview` sul Mac: il simulatore raggiunge `localhost`.
- Leggere i file delle sfide con `Codable`, trattando come facoltativi i campi che potranno arrivare in futuro.
- Salvare le sfide scaricate in Application Support, non in Caches, che iOS può svuotare. I progressi sono piccoli: ne basta uno per sfida in `UserDefaults` o in un file.
- Scaricare con la configurazione standard di `URLSession`, che rivalida con l'ETag e quindi non riscarica i file invariati.
- Portare in Swift `evaluateGuess` di `src/wordle.ts`. Mettere i casi di prova in un unico file in `tests/fixtures/`, letto sia da un test Playwright sia dai test Swift, così le due versioni non possono divergere.
- Prendere l'aspetto del sito come riferimento (wordmark, colori, campo), adattandolo alle convenzioni di iPhone.
- Calcolare la mezzanotte di Roma con `TimeZone(identifier: "Europe/Rome")`.

## Verifiche

- Nel simulatore e su un iPhone reale: aprire la sfida di oggi, scegliere una maglia e indovinarla. Su un'altra maglia arrivare al sesto errore. Con la griglia di Eto'o, `OOOO` e `OTTO` danno lo stesso feedback che sul sito.
- Concludere una sfida con «Concludi» e un'altra completando tutte le maglie. Chiudere l'app a metà di una terza e riaprirla.
- Aprire l'app una volta e poi mettere il telefono in modalità aereo: oggi e i sette giorni precedenti restano giocabili. Con l'app appena installata e senza rete compare il messaggio sulla connessione.
- Superare la mezzanotte di Roma con l'app in background e tornare in primo piano: «Oggi» è il giorno nuovo.
- Servire un indice con `schema_version` 2 e controllare che compaia il messaggio di aggiornamento.
- Correggere un nome in una sfida già iniziata e verificare che la sfida continui con il nome salvato.
- Concludere la prima sfida, accettare il promemoria e verificare che la notifica arrivi alle 9:00.
- Ripetere un invio e una conclusione con «Riduci movimento» e con VoiceOver attivi.

## Ticket

| Ticket | Risultato da provare | Dipende da |
|---|---|---|
| [01 · Vedere la sfida di oggi](issues/01-vedere-la-sfida-di-oggi.md) | L'app scarica la sfida e mostra squadre, risultato, campo e maglie colorate | [File delle sfide 02](../sfide-json/issues/02-pubblicare-i-file-delle-sfide.md) |
| [02 · Giocare una maglia](issues/02-giocare-una-maglia.md) | Sei tentativi con feedback e caselle che girano | 01 |
| [03 · Formazione, risultato e ripresa](issues/03-formazione-risultato-e-ripresa.md) | «Concludi», risultato e progressi salvati | 02 |
| [04 · Calendario e offline](issues/04-calendario-e-offline.md) | Sette giorni precedenti, mezzanotte di Roma, modalità aereo | 03 |
| [05 · Promemoria giornaliero](issues/05-promemoria-giornaliero.md) | Richiesta dopo la prima sfida e notifica alle 9:00 | 03 |
