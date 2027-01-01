# Gol Games — App Android, allineamento all'ultima versione

**Bozza, da approvare** · 1 gennaio 2027 · app Android · branch `feature/app-android`

Il riferimento è l'app iPhone su `main` al 28 dicembre 2026 (`f55a38e`): la versione 1.3 più la richiesta di recensione, che su iPhone uscirà con il prossimo aggiornamento.

> **Cosa manca a questa bozza.** Il branch `feature/app-android` e la spec Android citata in quella di [Identikit](../identikit/spec.md) non sono su GitHub, quindi non li ho letti. Il punto d'arrivo qui sotto è verificato sul codice iPhone. Il punto di partenza è quasi tutto da controllare: lo fa il [ticket 01](#ticket), prima di scrivere codice.

## Obiettivo

Chi gioca su Android trova gli stessi due giochi, le stesse regole e gli stessi testi di chi gioca su iPhone. Dove i due telefoni funzionano in modo diverso si segue Android.

È riuscita se:

- la stessa sfida, giocata con gli stessi tentativi, dà lo stesso risultato, la stessa streak e gli stessi trofei sui due telefoni;
- le pagine Supporto e Privacy sono vere per tutti e due;
- su un telefono da 360×800 il pallone e i numeri di Identikit si vedono insieme, senza scorrere.

Sarebbe un fallimento portare su Android cose che su iPhone abbiamo già tolto: sono elencate in [Cosa non portare](#cosa-non-portare).

## Da dove si parte

Quello che si sa oggi:

| Cosa | Fonte |
|---|---|
| L'app Android è in lavorazione in `feature/app-android` | [Piano della condivisione](../identikit-condividi/piano.md#più-avanti), 26 dicembre |
| Non ha ancora Identikit | Lo stesso piano |
| Non è pubblicata e nessuno la sta provando | Antonio, 1° gennaio 2027 |

`git merge-base main feature/app-android` dice da quale commit di `main` è partito il branch. È un indizio su che cosa manca, non una prova: la colonna «Su Android» si riempie guardando l'app.

| Area | Arrivata su iPhone con | Su Android | Come si controlla |
|---|---|---|---|
| Campo, pannello della maglia, «Concludi» | 1.0 | da controllare | Una sfida intera |
| Calendario, mezzanotte di Roma, senza rete | 1.0 | da controllare | Modalità aereo con le sfide già scaricate |
| Suoni, ola | 1.0 | da controllare | 11 su 11 |
| Animazione iniziale con le tre caselle che girano | 1.1 | da controllare | Avvio a freddo |
| Trofei, bacheca e pop-up | 1.1 | da controllare | Un portiere al primo colpo sblocca «Saracinesca» |
| Riepilogo con il gagliardetto | 1.1 | da controllare | «Concludi»: compare un gagliardetto, non un giornale |
| Streak con almeno un nome, e jolly | 1.2 | da controllare | Una sfida di oggi con un solo nome indovinato alza la streak |
| Promemoria alle 19:00 che nomina la partita | 1.2 | da controllare | Il testo della notifica |
| «Come si gioca» di Missing XI | 1.2 | da controllare | App appena installata |
| Identikit: barra dei giochi, gioco, «Come si gioca» | 1.3 | **manca** | — |
| Identikit: «Condividi» | 1.3 | **manca** | — |
| Identikit: streak e jolly | 1.3 | **manca** | — |
| Richiesta di recensione dopo una vittoria | dopo la 1.3 | da controllare | — |

Le aree che risultano già a posto chiudono subito il loro ticket.

## Cosa deve fare

Ogni riga rimanda alla spec che descrive il comportamento. Valgono anche per Android, con le differenze scritte in [Dove Android è diverso](#dove-android-è-diverso). Se una spec e il codice iPhone non dicono la stessa cosa, vale il codice.

| Area | Spec | Codice iPhone |
|---|---|---|
| File delle sfide, download, calendario | [File delle sfide](../sfide-json/spec.md), [Identikit, i file pubblicati](../identikit/spec.md#i-file-pubblicati) | `Challenge`, `PlayerChallenge`, `GameScreen` |
| Regole e salvataggi di Missing XI | [App iPhone](../app-ios/spec.md#comportamento-concordato) | `Wordle`, `GameState` |
| Date, pannello della maglia, «Concludi» | [Date e modale](../app-ios-date-e-modale/spec.md) | `PitchView`, `GuessView`, `ChallengeView` |
| Suoni e ola | [Versione finale](../app-ios-versione-finale/spec.md#da-portare-dal-sito), senza la prima pagina | `Sounds`, `PitchView` |
| Streak, jolly, promemoria | [Streak](../streak/spec.md), senza «Passaggio dalla 1.1» | `Streak`, `Reminder` |
| Trofei | [Trofei](../trofei/spec.md) | `Trophies`, `TrophiesView`, `TrophyPopup` |
| Riepilogo | [Riepilogo](../riepilogo/spec.md) | `RecapView` |
| «Come si gioca» | [Come si gioca](../come-si-gioca/spec.md), [Identikit nell'app](../identikit/spec.md#nellapp) | `HowToPlayView`, `PlayerHowToPlayView` |
| Identikit: regole | [Identikit](../identikit/spec.md#come-si-gioca) | `PlayerGame`, `NameSearch` |
| Identikit: aspetto | [Grafica](../identikit-grafica/spec.md) | `PlayerBall`, `PlayerCard`, `PlayerChallengeView` |
| Identikit: finale e condivisione | [Condividere](../identikit-condividi/spec.md) | `PlayerChallengeView`, `ShareSheet` |
| Identikit: streak | [Streak, Identikit](../streak/spec.md#identikit) | `Streak` |

### Quello che sta solo nel codice

Le spec non lo dicono, ma l'app iPhone lo fa:

- **Vibrazione.** In Missing XI ogni casella che gira dà un colpetto, più forte sulle lettere al posto giusto. Con le animazioni ridotte non vibra.
- **Tastiera.** In Missing XI resta aperta dopo ogni invio. «Invia» è una freccia in un quadrato alto quanto il campo.
- **Chiusura del pannello.** Quando la maglia si chiude il pannello resta ancora 0,6 secondi, per vedere l'ultima riga.
- **Pop-up dei trofei.** Resta aperto 3 secondi, 1,8 se ce n'è un altro in coda.
- **Salvataggi rovinati.** Se non tornano con la sfida si ignorano per intero, senza errori.
- **Nomi corretti dopo.** In Missing XI la sfida continua con il nome salvato. In Identikit si salva anche se si è indovinato: una correzione nei file non toglie una vittoria.
- **Download separati.** I due giochi si scaricano ognuno per conto suo: se uno fallisce l'altro funziona. Un file rovinato lascia al suo posto la copia già salvata.
- **Tocco sulla notifica.** Apre Missing XI sulla sfida di oggi e chiude quello che era aperto sopra: bacheca, «Come si gioca», foglio di condivisione.
- **Recensione.** Si chiede 3 secondi dopo aver indovinato in Identikit, se il foglio di condivisione è chiuso, o dopo un 11 su 11 in Missing XI, se non si sta già chiedendo del promemoria. Mai riaprendo una sfida vinta.

### Cosa non portare

Alcune spec e alcuni disegni mostrano ancora cose tolte o cambiate:

| Tolto | Al suo posto |
|---|---|
| La prima pagina del giornale nell'app | Il riepilogo |
| Il promemoria delle 9:00 e l'avviso delle 20:00 | Una notifica alle 19:00 |
| L'interruttore del promemoria nella bacheca | Le impostazioni del telefono |
| La streak che cresce solo con 11 su 11 | Almeno un nome indovinato |
| «Passa» e «Mostra il nome» in Identikit | Si gioca solo inviando nomi |
| Bonus, media a partita e «A ogni errore un indizio» accanto al contatore | Sette numeri, cartellini compresi, e «Tentativo 1/6» |
| «Al primo colpo!», «Occhio da osservatore», «Ti è sfuggito» | «Indovinato al 3° tentativo» o «Non indovinato» |
| Il titolo «Vediamo se lo sa un amico» e la barra finale blu | Nessun titolo, e barra bianca |

[stati.png](../identikit-grafica/stati.png) è quindi utile per la disposizione e i colori, non per numeri e testi del finale.

## Dove Android è diverso

I nomi tra parentesi sono funzioni di Android: valgono con qualunque tecnologia sia fatta l'app.

### Il promemoria

Su iPhone si programmano 15 notifiche con il testo già scritto. Su Android l'app può lavorare un istante alle 19:00, quindi basta una sveglia sola: quando scatta controlla se la sfida è conclusa, scrive il testo con quello che sa in quel momento e programma la sera dopo.

- Regole, domande e testi sono quelli della [spec della streak](../streak/spec.md#promemoria). Dopo 14 giorni senza aprire l'app si ferma.
- **L'ora è circa le 19:00.** Le sveglie esatte chiedono un permesso che [da Android 14 è spento in partenza](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms); quello sempre acceso [Google Play lo riserva](https://support.google.com/googleplay/android-developer/answer/16558241) a sveglie e calendari. Si usa quella approssimata che funziona anche a telefono fermo (`setAndAllowWhileIdle`), e la notifica può arrivare un po' dopo.
- Se scatta quando a Roma è già il giorno dopo, non mostra niente.
- [Spegnendo il telefono le sveglie si perdono](https://developer.android.com/develop/background-work/services/alarms): si riprogramma all'accensione, oltre che nei momenti già previsti.
- **La risposta alla domanda va salvata.** Su iPhone chi dice «No» non riceve niente perché iOS blocca le notifiche. Fino ad Android 12 invece sono permesse da subito: senza salvare il «No» arriverebbero lo stesso, anche a chi non ha ancora risposto.
- Dopo il «Sì», da Android 13 compare la [richiesta di permesso](https://developer.android.com/develop/ui/compose/notifications/notification-permission); prima non serve.
- La notifica sta in un canale che si chiama «Promemoria», così nelle impostazioni si capisce che cosa si spegne. Sparisce quando si conclude la sfida.

### Lo spazio per il pallone

La regola di [quanto è grande il pallone](../identikit-grafica/spec.md#quanto-è-grande-il-pallone) resta la stessa, con i dp al posto dei punti. Le barre standard di Android però sono più alte di quelle di iPhone, e su uno schermo da 360×800 lo spazio basta appena o non basta:

| Barre, su 360×800 | Navigazione a gesti | Navigazione a tre tasti |
|---|---|---|
| Standard: titolo 64, giochi 80 | 466, al limite | 442, i numeri passano sopra |
| **Proposte: titolo 48, giochi 56** | 506, raggio 120 | 482, raggio 114 |

Servono almeno 463 dp tra calendario e barra in fondo perché i numeri restino sotto il pallone. Sono conti miei, con la barra di stato a 24 dp: vanno ripetuti sul telefono.

- Tutto quello che si tocca è alto almeno 48 dp, non 44. La riga del calendario resta alta 52.
- Il carattere di Android ha larghezze diverse da quello di Apple. La [misura delle scritte nei pannelli](../identikit-grafica/spec.md#le-forme) si calcola sul carattere vero, e la prova con tutti i valori possibili va rifatta.

### Il resto

| Cosa | Su Android |
|---|---|
| Tasto o gesto «Indietro» | Chiude prima la lista dei nomi, poi il pannello o il foglio aperto, poi la bacheca. Da uno dei due giochi esce dall'app, senza passare dall'altro |
| Silenzioso | Su iPhone i suoni del gioco lo rispettano da soli. Qui l'app controlla: con silenzioso o vibrazione non suona. La musica delle altre app continua |
| «Riduci movimento» | È «Rimuovi animazioni» (`ANIMATOR_DURATION_SCALE` a zero). Le regole sono le stesse |
| VoiceOver | È TalkBack, con le stesse frasi e lo stesso ordine di lettura |
| Testo molto grande | Identikit passa dal pallone alle righe oltre il 130%. Android [arriva al 200%](https://developer.android.com/about/versions/14/features), quindi non serve un limite per la barra in fondo |
| Animazione iniziale | Da Android 12 [il sistema mostra già l'icona](https://developer.android.com/develop/ui/views/launch/splash-screen/migrate) all'avvio. Si lascia solo il fondo blu `#112238`, poi partono le tre caselle: altrimenti l'icona si vedrebbe due volte |
| «Condividi» | Il menu di sistema, con dentro solo il link |
| «Copia il link» | Il tasto dice «Copiato» come su iPhone. Nessun altro avviso: [da Android 13 lo dà il sistema](https://developer.android.com/develop/ui/views/touch-and-input/copy-paste) |
| Recensione | La [finestra di Google Play](https://developer.android.com/guide/playcore/in-app-review), negli stessi momenti di iPhone. Se mostrarla lo decide Google |
| Backup | Spento (`allowBackup` a falso): i progressi non vanno su Google Drive. Da Android 12 il passaggio diretto da un telefono all'altro può copiarli lo stesso, secondo la marca: va bene, perché restano sui telefoni di chi gioca |
| Date | Sempre in italiano, «sab 19 dic», anche con il telefono in un'altra lingua |
| Schermi grandi | Il blocco in verticale [non vale più](https://developer.android.com/about/versions/16/behavior-changes-16) su tablet e pieghevoli per le app che puntano ad Android 16. Niente disposizione dedicata, ma il gioco deve restare usabile: contenuto al centro, largo al massimo 480 dp |

## Scelte confermate

Da Antonio, il 1° gennaio 2027.

| Scelta | Perché | L'alternativa scartata |
|---|---|---|
| Progressi fuori dal backup su Google | [Di norma Android li copia](https://developer.android.com/identity/data/autobackup) su Google Drive, ma la pagina Privacy dice che non vengono inviati a nessuno. In cambio, chi cambia telefono o reinstalla l'app può perdere streak e trofei | Tenere il backup e correggere la pagina |
| Nessun passaggio dalle versioni vecchie | L'app non è pubblicata e nessuno la sta provando: non ci sono progressi da salvare. I salvataggi di prova si possono buttare | Leggere anche i salvataggi vecchi |

## Scelte da confermare

| Scelta | Perché | L'alternativa |
|---|---|---|
| Si arriva a `main` del 28 dicembre, con la recensione | È l'ultima versione unita | Fermarsi alla 1.3 pubblicata |
| Promemoria verso le 19:00, non in punto | Nessun permesso in più da chiedere | Chiedere le sveglie esatte, passando dalle impostazioni |
| Barre più basse di quelle standard | Pallone e numeri insieme anche su 360×800 | Barre standard, e numeri sopra il pallone su molti telefoni |

## Approcci considerati

1. **Portare ogni area dal codice iPhone, con gli stessi casi di prova — proposta.** Le regole sono già scritte e provate: si traducono, e i test dicono se coincidono. Il costo è tenere due versioni delle regole, come già succede tra sito e iPhone.
2. **Prima solo Missing XI, e Identikit in un secondo momento.** Si finisce prima, ma Supporto e Privacy descriverebbero due app diverse. I ticket sono comunque in quest'ordine, quindi ci si può fermare a metà.
3. **Mettere il sito dentro l'app.** Costa poco, ma sul sito non ci sono streak, jolly, trofei, riepilogo e promemoria.

## Cosa si tocca

- **App Android**: le aree dell'elenco qui sopra che risultano mancanti.
- **Immagini e suoni**: si riusano quelli che ci sono. Le tre caselle sono in `ios/MissingXI/Assets.xcassets`, i suoni in `public/sounds`.
- **`vercel.json`**: oggi salta il deploy solo se cambia `ios/`. Va aggiunta la cartella dell'app Android, altrimenti ogni suo commit su `main` ripubblica il sito.
- **`public/privacy.html`**: dice «app Gol Games per iPhone».
- **`public/supporto.html`**: cita App Store, interruttore del silenzioso, «Riduci movimento» e il percorso di iOS per le notifiche.
- **`README.md`**: come si avvia e si prova l'app Android.

Le due pagine vanno online con `main`, quindi si uniscono solo quando l'app Android è pubblica. I file delle sfide, le figure e gli indirizzi non cambiano: Android usa quelli che ci sono.

## Fuori

- Pubblicazione su Google Play: scheda, schermate, prezzo e prove richieste da Google.
- Aprire l'app toccando un link del sito: su iPhone è in un branch non ancora unito, `feature/link-app`.
- Widget, sincronizzazione tra telefoni, classifiche, trofei e promemoria di Identikit: non ci sono nemmeno su iPhone.
- Una disposizione per i tablet.
- Modifiche all'app iPhone e alle regole dei giochi.

## Verifiche

**Con test automatici**

- I casi in comune danno gli stessi risultati di sito e iPhone: [evaluate-guess.json](../../tests/fixtures/evaluate-guess.json) e [name-search.json](../../tests/fixtures/name-search.json), letti da lì e non copiati.
- I due file di esempio dei test iPhone, `2026-11-22.json` e `giocatore.json`, si leggono per intero.
- I test iPhone su regole, streak, trofei e promemoria hanno il loro corrispondente. In `ios/MissingXITests` i test sono 126, compresi quelli sull'aspetto, che qui si riscrivono.
- In più, solo per Android: chi ha risposto «No» o non ha ancora risposto non riceve notifiche; una sveglia arrivata dopo mezzanotte non mostra niente; dopo 14 giorni senza aprire l'app si ferma.
- Ogni scritta sta nel suo pannello, con il pallone di raggio 114 e 145, per tutti i valori possibili.

**Nell'emulatore**

- Su 360×800 con i tre tasti e su 412×915: una sfida vinta, una persa e una riaperta nei due giochi, con pallone e numeri visibili insieme.
- Android 12 e una versione dalla 13 in su, per la domanda del promemoria.
- Testo al 130% e al 200%, «Rimuovi animazioni», senza rete, sfida non disponibile, tasto «Indietro» da ogni schermata.

**Su un telefono vero**

- La notifica la sera, anche dopo un riavvio e dopo un aggiornamento senza riaprire l'app.
- Silenzioso, vibrazione, musica di un'altra app, TalkBack.
- Eliminando e reinstallando l'app si riparte da zero, e «Come si gioca» ricompare.
- «Condividi» fino al messaggio ricevuto in WhatsApp.
- La recensione si prova solo con l'app scaricata dal [canale di test interno](https://developer.android.com/guide/playcore/in-app-review/test) di Google Play.

**A confronto**

- La stessa sfida con gli stessi tentativi su iPhone e Android: stesso risultato, stessa streak, stessi trofei.

## Ticket

Dopo ogni ticket l'app funziona e i test passano. Il dettaglio tecnico si scrive dopo lo 01, quando si sa che cosa manca davvero.

| Ticket | Risultato da provare | Dipende da |
|---|---|---|
| 01 · Da dove si parte | La colonna «Su Android» è piena, i ticket già a posto sono chiusi, e qui c'è scritto con che tecnologia è fatta l'app e da quale Android funziona | — |
| 02 · Regole e file in comune | I casi di prova in comune passano, le sfide si scaricano e restano senza rete, e il backup è spento | 01 |
| 03 · Missing XI, il gioco | Una sfida intera come su iPhone, con animazione iniziale, suoni, vibrazione, ola e «Come si gioca» | 02 |
| 04 · Streak e jolly | La fiamma e i jolly seguono le regole della 1.2 | 03 |
| 05 · Trofei e riepilogo | Bacheca, pop-up, gagliardetto della sfida e ultime sette | 04 |
| 06 · Promemoria | Una notifica verso le 19:00 che nomina la partita, solo a chi ha detto «Sì» | 04 |
| 07 · Due giochi | La barra in basso, il pallone e i numeri di Identikit, con Missing XI come prima | 02 |
| 08 · Giocare a Identikit | Una sfida intera, dal primo nome alla ripresa, con la sua streak | 04, 07 |
| 09 · Condividere | Dal finale al link ricevuto in chat | 08 |
| 10 · Recensione | La finestra di Google Play dopo una vittoria | 03, 08 |
| 11 · Pagine e deploy | Supporto e Privacy veri per i due telefoni, `vercel.json` aggiornato | 06, 09 |
| 12 · Prove su telefoni veri | L'elenco qui sopra, su almeno due telefoni | 05, 10, 11 |
