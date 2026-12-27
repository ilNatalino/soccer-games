# Gol Games — Identikit, condividere la sfida

**Approvata** · 26 dicembre 2026 · sito e app iPhone

**Cambiata il 27 dicembre 2026, su richiesta di Antonio**: il foglio non ha più il titolo «Vediamo se lo sa un amico», e la barra con frase e «Condividi» è bianca. I disegni qui sotto mostrano ancora com'erano prima.

Parte dalla versione 60, [il disegno scelto](disegno-60.png), con una differenza: si manda solo un link, e la figurina con le statistiche è la sua anteprima. Qui ci sono [tutti gli stati](stati.png) e [la figura](figura.png). Le regole del gioco e i dati restano quelli della [spec di Identikit](../identikit/spec.md), l'aspetto quello della [nuova grafica](../identikit-grafica/spec.md). Da [Misure](#misure) in poi la spec serve a chi la costruisce.

## Obiettivo

Oggi la sfida finisce con un titolo e una frase, e poi non c'è altro da fare. Da qui si potrà mandare la sfida a un amico, che può provarci già dalla chat.

È riuscita se:

- con due tocchi, «Condividi» e poi l'app di chat, la sfida arriva;
- chi la riceve vede i numeri, capisce a cosa si gioca e con un tocco è dentro;
- niente di quello che si vede svela il nome.

Sarebbe un fallimento mandare la risposta, numeri sbagliati, o un link che apre un'altra sfida.

Quante volte si condivide non si potrà sapere: il gioco non raccoglie statistiche, e la privacy lo dice.

## Cosa si vede

### A fine sfida

Titolo e frase di oggi spariscono. In fondo resta una sola frase, con «Condividi» dove prima c'era «Invia»:

| Com'è andata | Oggi | Dopo |
|---|---|---|
| Al primo tentativo | Al primo colpo! Ti sono bastati i numeri. | **Indovinato al 1° tentativo** |
| Dal 2° al 6° | Occhio da osservatore, o Ci sei arrivato. Indovinato al 3° tentativo. | **Indovinato al 3° tentativo** |
| Non indovinato | Ti è sfuggito. Era Mateo Retegui. | **Non indovinato** |

Il resto non cambia: pallone con tutti gli indizi, maglia, nome sopra i numeri, nomi provati, suoni. «Condividi» c'è anche riaprendo una sfida già conclusa, compresa una dei giorni passati.

### Il foglio

Si apre solo toccando «Condividi»: da solo coprirebbe gli indizi appena scoperti. Sul telefono sale dal basso, sul computer sta al centro. Contiene:

1. la figura, la stessa che l'amico vedrà in chat;
2. «Condividi», che apre il menu di condivisione del telefono o del computer, e «Copia il link».

### La figura

È la figurina senza nome: ruolo, stagione e numeri, più il logo dell'app, cioè le tre caselle G, pallone e L, e «Chi è?». Non dice com'è andata, quindi è uguale per tutti.

È larga e bassa perché le chat mostrano così le anteprime. Per questo logo e domanda stanno a destra dei numeri e non sotto, come nel disegno 60.

### Il link

Ogni sfida ha il suo indirizzo, per esempio `golgames.app/identikit/2026-11-22/`. La chat ci trova la figura di quella sfida; chi lo tocca apre quella sfida, anche il giorno dopo.

Dopo sette giorni la sfida esce dal calendario: in chat si vede ancora la vecchia figura, ma il link apre la sfida del giorno, senza avvisare. Per ora resta così.

`golgames.app/identikit/`, senza data, oggi arriva in chat senza figura. Ne riceve una fissa, con [logo e «Chi è?»](anteprima-generica.png): la sfida lì cambia ogni giorno, mentre le chat possono conservare l'anteprima già scaricata.

## Scelte confermate

| Scelta | Perché | L'alternativa |
|---|---|---|
| Si manda solo il link | Figura e link insieme su iPhone rischiano di non arrivare | Mandare anche l'immagine |
| «Copia il link» al posto di «Copia il testo» | I numeri sono già nella figura, e il link incollato la porta con sé | Tenere anche il testo |
| Il foglio si apre solo toccando «Condividi» | Gli indizi appena scoperti restano visibili | Si apre da solo a fine sfida |
| «Non indovinato», senza ripetere il nome | Il nome giusto è già sopra i numeri | «Era Mateo Retegui» |
| Anche al primo colpo la frase è quella normale | Hai chiesto una frase sola. Restano fischio e boato | Tenere «Al primo colpo!» |

## Cosa resta da provare

**Quanto grande la mostra ogni chat.** WhatsApp [chiede](https://developers.facebook.com/documentation/business-messaging/whatsapp/link-previews/) un'immagine larga almeno 300 pixel, non più di quattro volte più larga che alta e sotto i 600 KB. La nostra ci sta: 1200×630 e circa 80 KB. Ma se mostrarla grande o come miniatura lo decide la chat, e alcune persone tengono le anteprime spente. In ogni caso il link arriva e si può toccare.

Si prova presto e senza rischi: figure e pagine si possono mettere online prima dei tasti, senza che nel gioco cambi niente. Poi si incolla un link in WhatsApp, Messaggi e Telegram.

Provata il 27 dicembre 2026, con figure e pagine online:

| Chat | Come si vede |
|---|---|
| WhatsApp | I numeri si leggono: si manda il link, come deciso |
| Messaggi, Telegram, WhatsApp sull'altro telefono | Da segnare |

## Misure

In pixel sul sito e in punti nell'app.

### La barra in fondo

- Conserva l'altezza minima di oggi, così a fine sfida niente si sposta: 88 sul sito fino a 760 px, 74 da 761 px, 90 nell'app.
- Bianca, con la frase in `#172333`. Sul telefono è larga quanto lo schermo. Nell'app si ferma sopra la barra dei due giochi, che sul bianco non si leggerebbe. Da 761 px è un riquadro con angoli da 12.
- Frase a sinistra e «Condividi» a destra, centrati in verticale, con almeno 14 in mezzo. Se non stanno affiancati, il tasto va sotto.
- Frase: peso 800, corpo 23 e, dove sta su una riga accanto al tasto (da 78 `rem`), 28, in `rem`. Tra «al», il numero e «tentativo» ci sono spazi che non si spezzano, quindi su due righe si legge «Indovinato / al 3° tentativo».
- «Condividi»: come «Invia» acceso, cioè azzurro `#8fb7ff`, scritta blu notte, alto 48, angoli da 8. Davanti ha l'icona di condivisione, da 20.

### Il foglio

| | Telefono | Computer, da 761 px |
|---|---|---|
| Posto | In basso, largo quanto lo schermo e al massimo 480 | Al centro, largo 440 |
| Angoli | 20 in alto | 20 |
| Margini | 20 | 24 |

- Fondo bianco. Dietro, il gioco è scurito con `#0a1626` al 70%.
- Tra la × e la figura 8, tra figura e tasti 14. La figura è larga quanto il foglio, con angoli da 12, e il suo posto è già riservato mentre si carica.
- I due tasti sono larghi uguali, alti 48, con 10 in mezzo. «Copia il link» è bianco con il bordo `#8898ac`.
- Sul sito si chiude con una ×, `#53647a`, in un'area di 44×44: la lineetta del disegno 60 lì non servirebbe, perché il foglio non si trascina.
- È alto circa 340 sul sito e 300 nell'app. Se non ci sta, scorre dentro.
- Nell'app è un `.sheet` alto quanto il contenuto, con la lineetta, come «Come si gioca».

### La figura

Un PNG da 1200×630, cioè 400×210 al triplo, con gli angoli vivi. Fondo `#112238`, margini 20 ai lati. Le posizioni sono in 400×210:

| Elemento | Posto | Aspetto |
|---|---|---|
| Ruolo | x 20, in alto a 18 | 28, peso 800, bianco |
| Stagione | Allineata a destra a 380, sulla stessa linea di base | 16, `#c9d5e6` |
| Numeri | Tre colonne in 226, da x 20; righe in alto a 62 e a 132 | 42, peso 800, bianchi; etichette da 14, `#c9d5e6`. Ordine e cartellini della figurina |
| Logo | Allineato a destra a 380, in alto a 66, largo 118 | Le tre caselle, senza il fondo dell'icona |
| «Chi è?» | Allineato a destra a 380, in alto a 134 | 44, peso 800, bianco |

Il disegno è già stato provato con tutte le 260 sfide: niente si taglia o si sovrappone, nemmeno «Centrocampista» con dieci gialli.

## Stati

| Situazione | Cosa succede |
|---|---|
| Il browser non sa condividere | «Condividi» nel foglio non c'è, e «Copia il link» diventa azzurro e largo tutto |
| La figura non si carica | Il suo posto resta blu, i tasti funzionano |
| Si chiude il menu di condivisione senza mandare | Il foglio resta aperto, nessun messaggio |
| Si manda | Il foglio resta aperto |
| «Copia il link» riuscito | Il tasto dice «Copiato» per 2 secondi |
| «Copia il link» non riuscito | Il tasto dice «Copia non riuscita» per 2 secondi |
| Si chiude il foglio | Con ×, toccando fuori o con Esc; nell'app trascinandolo giù. Si torna su «Condividi» |

Il foglio sale in 250 ms. Con «Riduci movimento» compare subito. Non ha suoni.

## Accessibilità

- A fine sfida la lettura passa alla frase, come oggi. Dopo «Non indovinato» il lettore di schermo dice anche «Era Mateo Retegui», che non si vede: altrimenti chi ascolta dovrebbe tornare indietro a cercare il nome.
- Il foglio è una finestra di dialogo che si chiama «Condividi la sfida», anche se il nome non si vede. Il resto della pagina non si raggiunge finché è aperto.
- Il testo alternativo della figura, nel foglio e nell'anteprima, è la frase della figurina con il ruolo, più «Chi è?».
- «Copiato» viene annunciato.
- Con il testo molto grande i due tasti vanno uno sotto l'altro. Nell'app la barra in fondo smette di crescere alla `accessibility2`, come oggi.

## Approcci considerati

**Cosa si manda**

1. **Solo il link, con la figurina come anteprima — scelto.** Arriva sempre e si tocca per giocare. Quanto grande si vede lo decide la chat.
2. **Figura e link insieme.** La figura si vedrebbe sempre grande, ma su iPhone uno dei due potrebbe perdersi: ci sono una [segnalazione su Safari](https://bugs.webkit.org/show_bug.cgi?id=251500), del 2023 e ancora aperta, e [una su WhatsApp](https://gist.github.com/christianselig/b272af7bb329e1db7d9d74b940f08900), del 2020. Senza link non si saprebbe dove giocare.

**Come nasce la figura**

1. **Già pronta, una per sfida — scelto.** Le 260 sfide sono già tutte nel progetto, quindi le figure si preparano una volta su questo Mac. Sito, app e chat usano lo stesso file. Pesano circa 20 MB in tutto, più del repository di oggi, che ne occupa 14.
2. **Creata da un server quando serve.** Niente file da conservare, ma il sito oggi non ha server: servirebbero una funzione su Vercel e una dipendenza.
3. **Disegnata dal dispositivo.** Va bene per mandare un'immagine, ma una chat non la vedrebbe come anteprima di un link.

## Cosa si tocca

**Figure e pagine**

| File | Cosa cambia |
|---|---|
| `scripts/draw_player_pictures.mjs`, nuovo | Disegna tutte le figure con Chrome, tramite Playwright che c'è già. Va usato su un Mac, per il carattere |
| `public/identikit/figure/<player_id>-<stagione>.png`, nuovi | Le 260 figure. Nel nome c'è il codice, non il calciatore |
| `src/players/pictures.json`, nuovo | I valori scritti su ogni figura, per accorgersi se una è rimasta indietro rispetto ai dati |
| `vite.config.ts` | Per ogni data del calendario pubblica `identikit/AAAA-MM-GG/index.html` |
| `identikit/index.html`, `public/identikit.jpg` | L'anteprima fissa del link senza data |

- La pagina di una data è una copia di `identikit/index.html` con le righe `og:` di quella sfida: `og:url`, `og:image` con indirizzo completo, larghezza, altezza e testo alternativo.
- Prima di avviare il gioco, la copia cambia il proprio indirizzo in `/identikit/?giorno=AAAA-MM-GG` con `history.replaceState`. Così calendario e gioco restano come sono. L'ho provato su una copia del sito: si apre la sfida della data, il calendario funziona e una data vecchia apre quella del giorno.
- Niente rinvio a un'altra pagina: alcune chat potrebbero seguirlo e leggere l'anteprima sbagliata.
- Il calendario si riempie il sabato, e ogni pubblicazione crea da sola le pagine delle date nuove. Le figure invece vanno rifatte a mano dopo `import_players.py --rebuild`, e lo dice il README.

**Sito**

| File | Cosa cambia |
|---|---|
| `src/PlayerGame.vue` | La frase unica e «Condividi» al posto di titolo e frase. Riceve anche la data della sfida |
| `src/PlayerApp.vue` | Passa la data |
| `src/ShareSheet.vue`, nuovo | Il foglio, con `<dialog>` come in Missing XI |
| `src/player.css` | Barra e foglio |

- Si passa solo il link: `navigator.share({ url })`. Con un testo accanto, alcune chat lo metterebbero nel messaggio.
- Il link parte sempre da `https://golgames.app`, anche nelle prove.

**App**

| File | Cosa cambia |
|---|---|
| `PlayerGame.swift` | `ending` diventa una frase sola |
| `PlayerChallengeView.swift` | La barra con «Condividi» |
| `ShareSheet.swift`, nuovo | Il foglio, con `ShareLink` per il link e la figura scaricata dal sito |

- L'app va pubblicata dopo il sito, da cui prende le figure.

**Test**

- `tests/player-game.spec.ts`, `PlayerGameTests.swift` e `PlayerTests.swift` controllano i titoli di oggi: vanno cambiati.

**Documenti**

- `CONTEXT.md`: voce nuova «Figura», cioè l'immagine nell'anteprima del link, da non chiamare figurina.
- `README.md`: quando e come rifare le figure.
- `.scratch/identikit/spec.md`: la tabella del finale rimanda qui.
- `public/supporto.html`: una frase su come si condivide.
- `public/privacy.html`: una frase per dire che parte solo un link e che Gol Games non sa a chi lo mandi. Va aggiornata anche la data.

## Fuori

- Missing XI: finale e condivisione restano come sono.
- Mandare il risultato, classifiche, conteggi delle condivisioni.
- Aprire l'app toccando il link: si apre il sito, come oggi.
- Un avviso quando il link è più vecchio di sette giorni.
- Android come app.

## Verifiche

**Con test automatici**

- Le tre frasi: 1° tentativo, un altro, non indovinato. I vecchi titoli non ci sono più.
- Ogni sfida ha la sua figura, e i valori scritti sulla figura sono quelli dei dati.
- Ogni data del calendario ha la sua pagina, con l'indirizzo e la figura giusti. Il nome del calciatore non c'è nelle righe `og:`, nel link né nel nome del file.
- La pagina di una data apre quella sfida, anche quella di oggi. Da lì il calendario porta agli altri giorni.
- Una data vecchia apre la sfida del giorno.
- A 402×714 pallone, numeri e barra stanno dove sono oggi. A 375×553 il foglio sta tutto nello schermo.
- Se il browser non può condividere c'è un solo tasto. Annullando la condivisione il foglio resta aperto e senza errori.
- Il foglio si chiude nei tre modi e si torna su «Condividi».
- Con il testo al 200% niente è tagliato.

**Su telefoni veri**

- L'anteprima in WhatsApp, Messaggi e Telegram, su iPhone, e in WhatsApp su Android.
- «Condividi» dal sito e dall'app fino al messaggio mandato.

**Nel simulatore**

- VoiceOver, «Riduci movimento», testo xxxL e con le misure di accessibilità, senza rete.

## Ticket

Dopo ogni ticket i due giochi funzionano e i test passano. Finito lo 02 sito e app possono andare avanti insieme, ma si pubblicano solo dopo lo 03: se in chat la figura non si legge, si ridecide cosa mandare. I dettagli tecnici sono nel [piano](piano.md), con gli stessi numeri.

| Ticket | Risultato da provare | Dipende da |
|---|---|---|
| [01 · Le figure delle sfide](issues/01-le-figure-delle-sfide.md) | Un comando disegna le 260 figure, e un test segnala quelle rimaste indietro | — |
| [02 · Un link per ogni sfida](issues/02-un-link-per-ogni-sfida.md) | Ogni data ha la sua pagina, con l'anteprima giusta, che apre quella sfida | 01 |
| [03 · La prova nelle chat](issues/03-la-prova-nelle-chat.md) | Figure e pagine online, e quanto grandi si vedono in ogni chat | 02 |
| [04 · Condividere dal sito](issues/04-condividere-dal-sito.md) | La frase sola, «Condividi» e il foglio | 02; per andare online, 03 |
| [05 · Condividere dall'app](issues/05-condividere-dall-app.md) | Come lo 04, su iPhone | 02; per l'App Store, 03 |
| [06 · Prove su telefoni veri](issues/06-prove-su-telefoni-veri.md) | Da «Condividi» al messaggio ricevuto | 04, 05 |

I documenti si aggiornano insieme al ticket che li riguarda. `main` va online da solo: ogni push si fa solo dopo un sì.
