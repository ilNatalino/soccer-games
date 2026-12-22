# Missing XI — Riepilogo della sfida

**Approvata** · 22 dicembre 2026 · realizzata sul branch `feature/trofei`, da provare su un iPhone reale

## Obiettivo

Il giornale che compare a sfida conclusa non è nello stile dell'app. Al suo posto arriva un riepilogo con il gagliardetto della sfida, più numeri e le ultime sette sfide.

## Cosa si vede

È la variante 6D, «Al centro con le ultime sette»: [immagine](gagliardetto-6d.png), [originale](https://claude.ai/artifact/KzgdAMJ1ZVv8NJ78YQyMDu#artboard-GagliardettoD). Sta sotto il campo, dove stava il giornale, sul verde della bacheca `#10403d`. Dall'alto:

1. **Il gagliardetto della sfida** al centro, con «8» e «su 11». A sinistra i tentativi e i nomi al primo colpo, a destra streak e record.
2. **Titolo e frase**, gli stessi di prima.
3. **Ultime sette sfide**, in fila.

### Il gagliardetto

Ha i colori e il motivo della maglia della sfida; senza palette, il grigio della maglia neutra. Il bordo dice com'è andata, con le stesse fasce del titolo:

| Indovinati | Titolo | Bordo e frangia |
|---|---|---|
| 11 | Una memoria da scudetto | Tricolore, frangia lunga e due nappe |
| da 8 a 10 | Quasi un en plein | Argento, frangia media |
| almeno un terzo, cioè 4 | Una partita a metà | Bronzo, frangia corta |
| meno | Una serata da dimenticare | Semplice `#a9c4bf`, senza frangia |

Non è un trofeo: non ha stelle e non finisce nella bacheca.

### I numeri

- **Tentativi**: tutti quelli inviati, anche sui titolari poi rivelati. Con uno solo si legge «tentativo».
- **Primo colpo**: i titolari indovinati al primo tentativo.
- **Streak e record**: quelli di adesso, anche quando si riapre una sfida passata.

### Le ultime sette sfide

- Sono gli ultimi sette giorni del calendario e finiscono sempre con oggi. Sotto ognuna c'è il giorno, «mar» o «oggi»; quella che si sta guardando è in grassetto.
- Ogni sfida conclusa ha un gagliardetto piccolo con il numero di indovinati e lo stesso bordo, senza asta, cordino e nappe.
- Una sfida non giocata o lasciata a metà ha solo il contorno tratteggiato, senza numero. Vale anche per un giorno senza sfida.
- Il calendario ha otto giorni: la sfida di sette giorni fa resta fuori dalla fila, e riaprendola nessun giorno è in grassetto.
- Se cambia il giorno mentre l'app è aperta, cambia anche la fila.

### Ingresso, testo grande e VoiceOver

- Nel momento dell'11 su 11 il riepilogo atterra come la prima pagina del sito, ma dopo che il pannello del tentativo è sceso: prima l'ingresso finiva mentre il pannello lo copriva. Riaprendo la sfida, o con «Riduci movimento», è già al suo posto.
- Con il testo ingrandito il gagliardetto si stringe per lasciare posto ai numeri; quando diventerebbe troppo piccolo, i numeri scendono sotto. La fila resta una fila.
- A fine sfida la pagina scorre fino al riepilogo. Se è più alto dello schermo, si parte dal gagliardetto.
- VoiceOver legge prima «Sfida conclusa: Quasi un en plein» e la frase, poi «8 su 11 indovinati, 33 tentativi, 4 al primo colpo. Streak: 0 giorni. Record: 12 giorni.», infine le sfide una per una: «martedì: 7 su 11», «mercoledì: non conclusa».

## Approcci considerati

- **Un solo disegno per trofei e riepilogo (scelta).** `PennantView` impara a disegnare anche un risultato. Bordi, frange e maglie restano uguali ovunque.
- **Un disegno a parte.** Non tocca la bacheca, ma copia bordi e frange, che poi possono divergere.

Per la fila:

- **Riletta dalle sfide salvate (scelta).** Vale subito anche per le sfide già giocate, e non c'è un secondo salvataggio da tenere allineato.
- **Un registro dei risultati.** Evita di rileggere sette file, ma parte vuoto.

## Cosa si tocca

- App: `RecapView` al posto di `FrontPageView`, `PennantView`, `GameState`, `ChallengeView`, e `RootView`, che passa i giorni del calendario.
- `public/supporto.html`: come si legge il risultato nell'app.
- `CONTEXT.md`: le voci «Riepilogo» e «Gagliardetto della sfida».
- Le altre spec che descrivono il giornale nell'app.

## Fuori

- Il sito, che tiene il giornale.
- «Ci sei quasi», che resta solo nella bacheca.
- Aprire una sfida toccando il suo gagliardetto nella fila.
- Condividere il risultato.

## Verifiche

Con test automatici:

- titolo, frase e bordo per ogni fascia, ai confini 11, 10, 8, 7, 4 e 3;
- un nome rivelato dopo un solo tentativo sbagliato non è «al primo colpo»;
- la fila ha sette giorni, dal più vecchio a oggi, secondo la mezzanotte italiana;
- solo una sfida conclusa ha il suo numero: non una mai aperta, una a metà, un file mancante o rovinato.

Nel simulatore: le quattro fasce, la prima sfida in assoluto, un giorno saltato, una sfida passata, una squadra senza palette, lo scorrimento a fine sfida, il testo grande, uno schermo stretto e le etichette di VoiceOver.
