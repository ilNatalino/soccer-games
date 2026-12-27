# Gol Games — Identikit, la nuova grafica

**Approvata** · 25 dicembre 2026 · sito e app iPhone · branch `feature/identikit`

È la versione 41, «Tutti alla pari»: [il disegno scelto](disegno-41.png) e [tutti gli stati](stati.png). Regole, dati e testi restano quelli della [spec del gioco](../identikit/spec.md), tranne «Passa», che sparisce.

Il 26 dicembre 2026 abbiamo tolto bonus, media a partita e la scritta «A ogni errore un indizio» accanto al contatore. I due disegni li mostrano ancora.

Il lavoro è diviso in [otto ticket](#ticket). Da [Misure](#misure) in poi la spec serve a chi la costruisce.

## Obiettivo

Oggi Identikit è fatto di riquadri bianchi, come un modulo da compilare. La nuova grafica usa l'immagine del gioco: la casella col pallone dell'icona, vista da vicino. I cinque pannelli del pallone sono i cinque indizi.

È riuscita se:

- sui telefoni recenti il pallone e i numeri si vedono insieme, senza scorrere;
- ogni indizio si legge dentro il suo pannello, anche «Bosnia ed Erzegovina»;
- Missing XI resta identico.

## Cosa si vede

```
              IDENTIKIT              🔊
   ‹             Oggi                ›

 █  ╭────────────────────────────╮  █     la casella bianca dell'icona; ai lati
 █  │      Piede       Età       │  █     spuntano la verde e la rossa
 █  │     destro     25 anni     │  █
 █  │                (1999)      │  █     un pannello del pallone è un indizio:
 █  │  Squadra       Nazionalità │  █     bianco con «?», azzurro quando si scopre
 █  │     ?               ?      │  █
 █  │      Numero di maglia      │  █
 █  │             ?              │  █
 █  ╰────────────────────────────╯  █

  Attaccante         Stagione 2024-25
  36          32            [2] [0]
  presenze    da titolare   gialli rossi
  25          4             8
  gol         su rigore     assist

  × Moise Kean   × Ademola Lookman

  [ Chi è?                ] [ Invia ]
  Tentativo 3/6
```

- **La casella** è inclinata di 3° insieme al pallone e alle scritte, come nell'animazione iniziale dell'app. Sul computer, da 761 px di larghezza, quelle laterali non ci sono.
- **Il pallone** scopre gli indizi in senso orario, partendo in alto a sinistra: piede, età, nazionalità, numero di maglia, squadra. Il centro resta vuoto fino alla fine.
- **I dati** stanno direttamente sul fondo: ruolo e stagione, poi sette numeri tutti uguali. La prima riga dice quanto ha giocato, la seconda i gol e gli assist. Gialli e rossi sono due cartellini. I numeri ci sono sempre tutti, quindi si legge anche «0 su rigore».
- **La barra in fondo** contiene campo, «Invia» e contatore.

### A fine sfida

- I pannelli ancora coperti si scoprono insieme.
- Il nome prende il posto del ruolo.
- Al centro del pallone compare la maglia della squadra, con il numero. Durante la sfida la maglia con il «?» non c'è più.
- Una frase sola e «Condividi» prendono il posto del campo nella barra in fondo, su telefono e computer. Sono descritti nella [spec della condivisione](../identikit-condividi/spec.md#a-fine-sfida).
- La tastiera si chiude e i nomi provati restano.
- Con la barra fissa in fondo la pagina torna in cima. Dove non è fissa, cioè sul computer e nelle finestre molto basse, si ferma dove il titolo si vede, come oggi.

### Differenze dal disegno

| Nel disegno | Qui | Perché |
|---|---|---|
| La data accanto ai nomi dei giochi | La riga del calendario di oggi | È uguale a Missing XI. Occupa 52 punti, quindi su iPhone 18 Pro il pallone è il 10% più piccolo |
| Titolo da 30 | Titolo da 28 | «Centrocampista» e la stagione stanno sulla stessa riga |
| «Invia» acceso con il campo vuoto | Spento finché il nome non è valido | Come oggi |
| Centro del pallone un po' più largo | Raggio 0,37 invece di 0,40 | Più spazio ai nomi lunghi |

## Senza «Passa»

Sparisce anche «Mostra il nome», che è lo stesso pulsante all'ultimo tentativo. Quindi:

- per avere un indizio bisogna inviare un nome, anche sapendo che è sbagliato;
- la sfida finisce solo indovinando o al sesto errore: chi si arrende non può vedere subito la risposta;
- ogni tentativo è un nome. Un salvataggio di prova con dentro un «Passa» si ignora e quella sfida ricomincia. Identikit non è pubblicato, quindi non riguarda nessun giocatore.

## Scelte confermate

Il disegno non le mostrava: sono state proposte e approvate con la spec.

| Scelta | L'alternativa scartata |
|---|---|
| Il finale nella barra in fondo, al posto del campo | In cima alla pagina, come oggi sul telefono |
| La maglia al centro del pallone, solo alla fine | Nessuna maglia |
| «0 su rigore» sempre visibile | Una cella vuota |
| I numeri sopra il pallone sugli schermi bassi | Il pallone sopra, con i numeri da raggiungere scorrendo |

## Misure

Le misure sono in punti nell'app e in pixel sul sito. Tutta la scena dipende da un numero solo: **R**, il raggio del pallone. Le proporzioni esatte sono in [Le forme](#le-forme).

### Quanto è grande il pallone

1. È il più grande possibile che lascia visibili i numeri e una riga di nomi provati.
2. Non scende sotto R = 114: con un pallone più piccolo le scritte andrebbero sotto gli 11 pixel. A quel punto i nomi provati si raggiungono scorrendo.
3. Se nemmeno così i numeri si vedono, passano sopra il pallone, a 14 di distanza. Il resto si scorre: pallone, poi nomi provati.

| Dove | R, mai sotto 114 | Al massimo |
|---|---|---|
| App | (spazio − dati − 34) ÷ 2,52 | 145 e il 37,2% della larghezza |
| Sito, fino a 760 px | (100svh − 184px − 13.625rem) ÷ 2,52 | 145 e 37.2vw |
| Sito, da 761 px | (100svh − 196px) ÷ 2,52 | 200 e 19.5vw |

- **Spazio** è l'altezza tra il calendario e la barra in fondo, con la tastiera chiusa. **Dati** è l'altezza di titolo e numeri con il titolo su una riga: 170 con il testo normale, di più se il testo cresce.
- I numeri passano sopra quando lo spazio è meno di dati + 293. Sul sito vuol dire finestre larghe fino a 760 px e alte meno di 41.3rem, cioè 661 px.
- Le altezze fisse del sito tornano solo senza i margini di oggi intorno al calendario: sul telefono la sua riga, da 46 px, tocca l'intestazione e la scena. Sul computer sparisce lo spazio sopra le due colonne.
- Durante la sfida la misura non cambia: né quando sale la tastiera, né quando il nome finale manda a capo la stagione.

| Schermo | R | Numeri |
|---|---|---|
| iPhone SE | 114 | sopra |
| iPhone 13 mini | 114 | sotto |
| iPhone 17e | 125 | sotto |
| iPhone 18 Pro | 131 | sotto |
| iPhone Plus e Pro Max | 145 | sotto |
| Sito, 375×553 | 114 | sopra |
| Sito, 390×664 | 114 | sotto |
| Sito, 402×714 | 124 | sotto |
| Sito, 1280×800 | 200 | a destra |

Per l'app ho misurato le barre solo su iPhone 18 Pro; sugli altri iPhone sono stimate.

### I dati

| Colonna | Schermo | Numeri | Etichette | Titolo | Stagione |
|---|---|---|---|---|---|
| 280–319 | 320–359 | 42 | 14 | 24 | 15 |
| 320 | 360 | 42 | 14 | 24 | 16 |
| 335 | 375 | 42 | 14 | 26 | 16 |
| da 350 | da 390 | 42 | 14 | 28 | 16 |
| computer, 350–447 | 784–979 | 56 | 14 | 28–35 | 16 |
| computer, da 448 | da 980 | 56 | 17 | 35–40 | 17 |

- Da 320 in su il titolo cresce in modo continuo: con *c* la larghezza della colonna, è il minore tra 0,133*c* − 18,7 e 0,07*c* + 3,5.
- Sul sito si scrivono in `rem` e `cqw`, con le soglie in `@container`: così chi ingrandisce il testo del browser scende gli stessi gradini.
- Nell'app i numeri sono da 42. Se tre colonne non ci stanno, vanno su due, da 58. Il resto usa gli stili di sistema: titolo `.title`, stagione, nomi e contatore `.callout`, etichette `.footnote`.
- Tre colonne larghe quanto il contenuto, la prima attaccata a sinistra e l'ultima a destra. Margini laterali 20. Tra titolo e numeri, e tra le due righe, 12; sul computer 18.
- Pesi e spaziatura: numeri 800 e −0,045em, titolo 800 e −0,035em, etichette e stagione 400. La stagione sta sulla linea di base del titolo e va sotto se non ci sta.
- Cartellini, con *n* la misura dei numeri: larghi 0,68*n*, alti 0,86*n*, angoli 0,1*n*, distanti 0,18*n*. La cifra è 0,56*n*, oppure 0,46*n* se sono due.

### La barra in fondo

- Campo e «Invia» sono alti 48 con angoli da 8; «Invia» è largo almeno 80, con 10 in mezzo. Sopra c'è uno spazio di 8 (10 nell'app), poi 6 prima del contatore e 6 dopo. In tutto 88 px sul sito e 90 punti nell'app.
- Ha il blu della pagina, senza la riga sopra. Resta attaccata in fondo negli stessi casi di oggi, anche a sfida conclusa.
- «Chi è?» si legge dentro il campo, non più sopra.
- Frase del finale 23 sul telefono e 28 da 761 px, peso 800.
- I suggerimenti si aprono come oggi, sopra il campo sul telefono e sotto sul computer, con angoli da 8.
- Il contatore si scrive «Tentativo 1/6». I lettori di schermo leggono «Tentativo 1 di 6»: «1/6» sarebbe «un sesto».
- Sulla stessa riga del contatore, a destra, compare «Già provato» quando si riscrive un nome già inviato: è in grassetto, `#ff9d9d` come la × dei nomi provati, e i lettori di schermo lo annunciano. Con il testo molto grande nell'app si rimpicciolisce, così la barra non cresce mentre si scrive.
- La frase «Indovina il calciatore dai numeri di una sua stagione…» resta sul sito solo per i lettori di schermo.

### Finestre larghe

- **Da 761 px**: due colonne uguali con 36 px in mezzo, nei 1080 px di oggi. A sinistra la casella. A destra, centrati in verticale: dati, campo a 36 px, contatore, nomi provati. Ai nomi si riservano sempre due righe, così il campo non si sposta.
- **Da 520 a 760 px**: una colonna, con dati, nomi e campo larghi al massimo 480 px, al centro.

### Testo molto grande

Il pallone lascia il posto alle righe di oggi, con i colori nuovi: etichetta bianca, valore azzurro in grassetto, «?» blu notte su una casella bianca. I numeri vanno su due colonne, una per riga: così «su rigore» resta vicino a «gol».

- App: con le misure di accessibilità (`isAccessibilitySize`), come oggi. Fino alla xxxL resta il pallone. La barra in fondo smette di crescere alla `accessibility2`, come oggi, anche con il finale.
- Sito: righe quando la zona del pallone è più stretta di 19rem, due colonne quando quella dei dati è più stretta di 15rem. A 320 px con il testo normale resta il pallone.

## Colori

| Colore | Dove | Contrasto |
|---|---|---|
| Blu notte `#112238` | Pagina, pallone, scritte sui pannelli e su «Invia» | |
| Bianco | Casella, pannelli coperti, titolo, numeri, contatore, frase del finale, campo | 16 sul blu |
| Azzurro `#8fb7ff` | Pannelli scoperti, «Invia» acceso, giorno scelto, contorno per chi usa la tastiera | 7,9 con il blu |
| Grigio chiaro `#c9d5e6` | Etichette, stagione, nomi provati, collegamenti | 10,8 sul blu |
| `#ff9d9d` | La × dei nomi provati | 8,1 sul blu |
| Giallo `#ffcf33` | Cartellino, con la cifra blu notte | 10,9 |
| Rosso `#ce2b37` | Cartellino, con la cifra bianca; casella di destra | 5,2 |
| Verde `#009246` | Casella di sinistra | decorativo |
| `#c9d2de`, `#006b33`, `#9e1f29` | Spessore sotto la casella bianca, verde e rossa | decorativo |
| `#2c4060` | «Invia» spento, con la scritta grigio chiaro | 7,0 |
| `#5b7296` | Bordo dei giorni sul computer, linee tra le righe con il testo molto grande | 3,3 sul blu |
| `#53647a` | «Chi è?» nel campo | 6,1 sul bianco |

- La pagina blu è solo di Identikit. Le parti in comune con Missing XI (calendario, «Sfida non disponibile», attesa, collegamenti) prendono qui i colori chiari.
- Nell'app anche la barra in basso deve sapere che il fondo è scuro (`.toolbarColorScheme(.dark, for: .tabBar)`): l'ho provato. Senza, la voce «Identikit» si legge a fatica.
- La lista dei suggerimenti resta bianca.

## Stati

| Elemento | Stato | Aspetto |
|---|---|---|
| Pannello | Da scoprire | Bianco, etichetta e «?». Toccarlo non fa niente |
| | Scoperto | Azzurro, etichetta e valore |
| Campo, pulsanti e link | Raggiunti con la tastiera | Contorno azzurro da 3 px, a 4 px di distanza |
| «Invia» | Nome non valido | Spento |
| | Nome valido | Azzurro; con il mouse sopra `#b3ceff` |
| Freccia del calendario | Nessun giorno in quella direzione | App: bianca al 35%. Sito: nascosta, come oggi |
| Giorno sul computer | Normale | Fondo trasparente, bordo sottile, scritta bianca; con il mouse sopra `#ffffff1f` |
| | Scelto | Azzurro, scritta blu notte in grassetto |
| Nomi provati | Nessuno | La riga non c'è, ma il suo spazio è già contato |
| | Più di una riga | Vanno a capo e si scorre |
| Sfida | Non disponibile | Titolo bianco, motivo grigio chiaro, niente pallone |
| | In attesa, app | Rotella bianca |

## Movimento e suoni

| Cosa | Quando | Come |
|---|---|---|
| Pannello | Indizio scoperto | Visto di taglio, gira sul suo asse orizzontale e passa da bianco ad azzurro in 250 ms (`ease-out`), con il suono di oggi |
| Pannelli rimasti | Fine della sfida | Girano insieme, allo stesso modo |
| Maglia | Fine della sfida | Compare con i pannelli, senza un'animazione sua |

- Riaprendo una sfida niente gira e niente suona.
- Con «Riduci movimento» i pannelli cambiano colore subito e gli indizi non suonano. Il finale suona. Come oggi.
- Con la tastiera aperta la pagina scorre finché il pannello appena scoperto si vede tutto, come oggi.

## Accessibilità

- L'ordine di lettura non cambia: prima i dati, poi gli indizi e i nomi provati. Nell'app il pallone è disegnato sopra i dati, quindi l'ordine va indicato.
- I dati si leggono nella frase di oggi. Gli indizi sono una lista: «Età: da scoprire», poi «Età: 25 anni (1999)».
- Dopo un errore si sente la frase di oggi: «Non è Moise Kean. Indizio: età 25 anni, nato nel 1999.» A fine sfida la lettura passa al titolo del finale.
- Caselle, maglia e cartellini sono nascosti ai lettori di schermo: quello che dicono è già nella frase o negli indizi.
- Un indizio scoperto cambia colore e anche testo.
- Finché un indizio è coperto il suo valore non sta nella pagina del sito, nemmeno nascosto. Anche la misura del testo si calcola quando si scopre.

## Approcci considerati

1. **Pallone disegnato dal codice, grande quanto lo schermo permette — scelto.** Ogni pannello è un elemento vero: si colora, gira e si legge con VoiceOver. Costa le forme e l'adattamento delle scritte.
2. **Pallone sempre grande come nel disegno, con la pagina che scorre.** È più semplice, ma su iPhone 18 Pro i nomi provati finiscono sotto il campo, e sugli iPhone più bassi anche i numeri.
3. **Un'immagine del pallone con le scritte sopra.** Evita le forme, ma i pannelli non potrebbero girare e colorarsi uno per uno.
4. **La data nella barra del titolo, come nel disegno.** Il pallone sarebbe a grandezza piena. L'intestazione però diventerebbe diversa da quella di Missing XI.

## Cosa si tocca

**Sito**

| File | Cosa cambia |
|---|---|
| `src/PlayerBall.vue`, nuovo | Caselle, pallone, pannelli, maglia finale |
| `src/PlayerCard.vue` | Da riquadro a dati sul fondo: numeri, cartellini, niente maglia |
| `src/PlayerGame.vue` | Usa il pallone al posto della lista. Senza «Passa» i tentativi sono solo nomi. Il finale va nella barra |
| `src/PlayerApp.vue` | La frase con le regole resta solo per i lettori di schermo |
| `src/player.css` | Quasi tutto nuovo. Lo carica solo Identikit, quindi qui si cambiano anche i colori delle parti comuni |

**App**

| File | Cosa cambia |
|---|---|
| `PlayerBall.swift`, nuovo | Caselle, pallone, pannelli, maglia finale. Xcode lo aggiunge da solo |
| `PlayerCard.swift` | Come sul sito |
| `PlayerChallengeView.swift` | Ordine, misura del pallone, barra senza «Passa» e con il finale, colori |
| `PlayerGame.swift` | Tentativi solo nomi, via `pass` |
| `PlayerHowToPlayView.swift` | Il terzo passo mostra la casella col pallone (`TileBall`, già nell'app) al posto di quella grigia |
| `GameScreen.swift`, `MissingXIApp.swift` | Fondo e colori li decide il gioco; barra in basso scura per Identikit |

**Test**

- `tests/player-game.spec.ts`: via i due test su «Passa». Negli altri che lo usano, un nome sbagliato al suo posto. Cambiano quelli su figurina, posizioni e testo molto grande.
- `ios/MissingXITests`: `PlayerGameTests`, `HowToPlayTests` e `PlayerTests` per gli stessi motivi.

**Documenti**

- `CONTEXT.md`: via «Passa»; «Tentativo», «Indizio» e «Figurina» aggiornati. La figurina non è più un riquadro ma i dati sotto il pallone. Voce nuova «Pannello».
- `public/supporto.html` e `public/privacy.html`: via le frasi su «Passa».
- `.scratch/identikit/spec.md`: via «Passa»; «Cosa si vede» rimanda qui.

## Fuori

- Missing XI: pagina, colori e regole.
- Le altre regole di Identikit, i dati, i suoni e i testi del finale.
- Portieri, Android, condivisione del risultato, icona della barra in basso.

## Verifiche

**Già fatte sul prototipo**

- Tutte le nazionalità, le squadre, i piedi, le età e i numeri di maglia stanno nel loro pannello, con R a 114, 131, 145 e 200 e con due caratteri diversi. La scritta più piccola è «Repubblica Ceca», 10,9 px con R = 114. Il margine più stretto è 0,9 px.
- I dati delle 260 sfide non escono dalla colonna, da 320 a 1280 px di larghezza.
- In Safari su iOS 27.2 `svh` e la soglia d'altezza restano fermi quando le barre si ritirano, e sotto la barra in fondo non spunta niente.

**Con test automatici**

- Ogni scritta sta nel suo pannello, con R a 114 e a 200, per tutti i valori possibili.
- A 390×664 e 402×714 pallone e numeri si vedono senza scorrere. A 375×553 i numeri stanno sopra.
- Il pallone ha la stessa misura al primo tentativo, con il quinto nome sbagliato e a sfida conclusa.
- Sei nomi sbagliati chiudono la sfida. Vicino al campo c'è un solo pulsante, «Invia». Un salvataggio con `null` si ignora, su sito e app.
- Ogni indizio appena scoperto si vede tutto, anche con la tastiera aperta.
- Con il testo al 200% ci sono le righe e niente è tagliato.
- La pagina di Missing XI ha i colori di prima.

**Nel simulatore**

- Una sfida vinta, una persa e una riaperta, su iPhone 18 Pro e su uno schermo piccolo.
- Testo xxxL e con le misure di accessibilità, «Riduci movimento», VoiceOver, senza rete, sfida non disponibile.
- La barra in basso su iOS 17 e 18: qui ho solo iOS 27. Se il fondo resta chiaro, serve anche `.toolbarBackground`.

**Su telefoni reali**

- Le scritte dei pannelli si leggono a braccio teso, soprattutto con R = 114.
- In Chrome su Android i numeri non cambiano posto mentre si scorre.

## Le forme

Le lunghezze sono in raggi (R). L'origine è il centro del pallone, x va a destra e y in basso. Tutto quello che sta dentro la casella bianca gira con lei.

**Scena.** Alta 2,52 e larga quanto lo schermo, che taglia le caselle laterali.

| Pezzo | Misura |
|---|---|
| Casella | Quadrato da 2,2, angoli 0,36, a 0,06 dal bordo alto della scena |
| Spessore | La stessa forma spostata in basso di 0,19 |
| Pallone | Cerchio blu notte di raggio 1, al centro della casella |
| Casella bianca | Inclinata di 3° |
| Casella verde | Spostata di 2,4 a sinistra, inclinata di −6° |
| Casella rossa | Spostata di 2,4 a destra, inclinata di −4° |
| Maglia finale | Larga 0,4, al centro del pallone, con un contorno bianco da 1 px |

**Pannelli.** Ognuno sta in un riquadro, dato come x, y, larghezza e altezza. I punti sono percentuali del riquadro: sul sito vanno in `clip-path: polygon()`, nell'app in una `Shape`.

```
Piede             -0.757 -0.880  0.729 0.734
  54.9 100, 8.3 85, 0 49.4, 5.7 41.7, 13 33.4, 21.1 25.7, 29.9 18.8,
  39.2 12.6, 49.1 7.4, 59.4 3, 68.5 0, 100 18.9, 100 67.5

Nazionalità        0.248 -0.202  0.668 0.786
  18.8 14, 69.7 0, 100 22.4, 100 31.3, 98.9 41.6, 96.7 51.8, 93.4 61.8,
  89.1 71.6, 83.8 80.9, 77.6 89.9, 71.4 97.1, 31.4 100, 0 63.2

Numero di maglia  -0.413  0.327  0.826 0.590
  74.6 0, 100 49, 87.4 90.8, 79.3 94.5, 69.7 97.5, 59.9 99.4, 50 100,
  40.1 99.4, 30.3 97.5, 20.7 94.5, 12.6 90.8, 0 49, 25.4 0

Età      è Piede allo specchio:        riquadro da x 0.028, ogni x diventa 100 − x
Squadra  è Nazionalità allo specchio:  riquadro da x -0.916, ogni x diventa 100 − x
```

**Scritte.** In ogni pannello etichetta e valore formano un blocco, centrato su un punto. Il valore prende la misura più grande che rispetta tutti e due i limiti.

| Pannello | Centro x, y | Valore, larghezza massima | Valore, corpo massimo |
|---|---|---|---|
| Piede | −0,385, −0,54 | 0,62 | 0,165 |
| Età | 0,37, −0,50 | 0,62 | 0,155 |
| Nazionalità | 0,58, 0,18 | 0,56 | 0,15 |
| Numero di maglia | 0, 0,64 | 0,50 | 0,21 |
| Squadra | −0,58, 0,18 | 0,56 | 0,15 |

- Etichetta: corpo 0,093 ma mai sotto 11 px, peso 500. Quelle di nazionalità e squadra stanno 0,025 più in fuori. «Numero di maglia» va su due righe.
- Valore: peso 800, spaziatura −0,03em. Il «?» ha corpo 0,25.
- Nazionalità e squadre di più parole, o con un trattino, vanno su due righe, spezzate dove vengono più pari: «Bosnia ed / Erzegovina», «Guinea- / Bissau». Ogni riga è larga al massimo 0,51, con corpo al massimo 0,11.
- L'anno, «(1999)», sta sotto l'età con il corpo dell'etichetta.
- Le distanze si misurano tra le lettere, non tra le righe: 0,04 tra etichetta e valore, 0,37 del corpo tra due righe uguali.

**Per chi lo costruisce**

- Il carattere di Apple è più largo quando è piccolo: la larghezza dei valori va misurata a un corpo piccolo. Il sito lo fa già con `nameWidth` in `src/Game.vue`, a 10 px.
- In SwiftUI una riga da 42 è alta circa 50. Senza togliere 4 punti sopra e sotto ai numeri, i dati occupano circa 190 punti invece di 170 e il pallone si rimpicciolisce.

## Ticket

Dopo ogni ticket il gioco funziona su tutti gli schermi e i test passano. Finito lo 01, sito e app possono andare avanti insieme.

| Ticket | Risultato da provare | Dipende da |
|---|---|---|
| [01 · Togliere «Passa»](issues/01-togliere-passa.md) | Su sito e app si gioca solo inviando nomi | — |
| [02 · Fondo blu e numeri sul sito](issues/02-fondo-blu-e-numeri-sul-sito.md) | Pagina blu, otto numeri e barra nuova, con gli indizi ancora in righe | 01 |
| [03 · Il pallone sul sito](issues/03-il-pallone-sul-sito.md) | Gli indizi nei pannelli del pallone, su telefono e computer | 02 |
| [04 · Il finale sul sito](issues/04-il-finale-sul-sito.md) | Pallone scoperto, maglia al centro e risultato al posto del campo | 03 |
| [05 · Fondo blu e numeri nell'app](issues/05-fondo-blu-e-numeri-nell-app.md) | Come lo 02, su iPhone | 01 |
| [06 · Il pallone nell'app](issues/06-il-pallone-nell-app.md) | Come lo 03, su iPhone, con «Come si gioca» aggiornato | 05 |
| [07 · Il finale nell'app](issues/07-il-finale-nell-app.md) | Come lo 04, su iPhone | 06 |
| [08 · Prove su telefoni veri](issues/08-prove-su-telefoni-veri.md) | Leggibilità, tastiera, Android, iOS 17 e 18 | 04, 07 |
