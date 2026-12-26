# Identikit, condividere la sfida — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Obiettivo:** a fine sfida «Condividi» manda un link che in chat mostra la figurina senza nome e che, toccato, apre quella sfida.

**Architettura:** le 260 figure si disegnano una volta con Chrome e stanno in `public/`. La build pubblica una copia di `identikit/index.html` per ogni data, con la propria anteprima. Sito e app mostrano la stessa figura in un foglio e condividono solo l'indirizzo.

**Tecnologie:** Vue 3 con TypeScript e Vite 8, Playwright, SwiftUI, Swift Testing.

**Spec:** [spec.md](spec.md) · **Ticket:** [issues/](issues/), uno per task con lo stesso numero · **Disegni:** [stati.png](stati.png), [figura.png](figura.png), [figura.html](figura.html) · **Branch:** `feature/identikit-condividi`, da `main`, in un worktree suo: altre sessioni lavorano nella cartella principale

## Global Constraints

- Nessuna dipendenza nuova. iOS 17, solo iPhone. Nessun permesso nuovo nell'app.
- Missing XI non cambia.
- Il link è sempre `https://golgames.app/identikit/AAAA-MM-GG/`, con la barra finale, anche nelle prove. La data è quella della sfida, non quella di oggi.
- Il nome del calciatore non compare mai nella figura, nel suo testo alternativo, nel nome del file, nel link o nelle righe `og:`.
- Testi visibili, esatti: «Indovinato al 3° tentativo», «Non indovinato», «Condividi», «Vediamo se lo sa un amico», «Copia il link», «Copiato», «Copia non riuscita». Senza punto finale.
- Misure e colori sono nella spec, in [Misure](spec.md#misure). I commenti nel codice sono in inglese e spiegano solo un perché che il codice non mostra.
- Commit in inglese come quelli del repository, con la riga `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. `git add` solo dei propri file, per nome. Niente push o merge senza un sì: `main` va online da solo.
- Finito un task, nello stesso commit si spuntano le righe del suo ticket e lo stato diventa `done`.

## Review Focus

Casi che la spec non spiega; ognuno ha la sua prova nel task indicato.

1. Una chat aggiunge un parametro al link, come `?fbclid=…`: si apre comunque la sfida giusta. (Task 2)
2. Si condivide una sfida dei giorni passati: il link porta la sua data. (Task 4 e 5)
3. «Condividi» premuto due volte, o rifiutato dal browser per un motivo diverso dall'annullamento: nessun errore, il foglio resta aperto. (Task 4)
4. Mezzanotte con il foglio aperto: arriva la sfida nuova e il foglio della vecchia sparisce. (Task 4)
5. Un'importazione futura porta numeri più larghi di quelli di oggi: lo script si ferma e dice quale figura non ci sta. (Task 1)

## Comandi

```bash
npm run typecheck
CI=1 npx playwright test
xcodebuild test -quiet -project ios/MissingXI.xcodeproj -scheme MissingXI -destination 'platform=iOS Simulator,name=iPhone 17e'
```

---

## Task 1 — Le figure delle sfide

**File**

- Crea: `scripts/draw_player_pictures.mjs`, `public/identikit/figure/*.png` (260), `src/players/pictures.json`
- Modifica: `README.md`, `CONTEXT.md`
- Test: `tests/player-files.spec.ts`

**Produce:** `/identikit/figure/<player_id>-<season>.png`, per esempio `/identikit/figure/554903-2024-25.png`, 1200×630. `pictures.json` ha le stesse chiavi di `challenges.json`; ogni valore è la lista `[role, season, appearances, starts, goals, penalties_scored, assists, yellow_cards, red_cards]`.

- [ ] **1. Branch e documenti.** Crea il worktree e il branch, copia dentro `.scratch/identikit-condividi/`, che in `main` non c'è ancora, e fai il commit: `docs: spec and plan for sharing Identikit`.
- [ ] **2. Test.** In `tests/player-files.spec.ts`:

```ts
test('ogni sfida di Identikit ha la sua figura, con i numeri di adesso', async ({ isMobile }) => {
  test.skip(isMobile, 'I file non dipendono dal dispositivo')
  const drawn = ['role', 'season', 'appearances', 'starts', 'goals', 'penalties_scored', 'assists', 'yellow_cards', 'red_cards'] as const
  expect(pictures).toEqual(Object.fromEntries(Object.entries(challenges).map(([key, challenge]) => [key, drawn.map(field => challenge[field])])))
  const files = Object.values(challenges).map(({ player_id, season }) => `${player_id}-${season}.png`)
  expect(readdirSync('public/identikit/figure').filter(file => file.endsWith('.png')).sort()).toEqual(files.sort())
  for (const file of files) {
    const png = readFileSync(`public/identikit/figure/${file}`)
    // Width and height, in the first chunk of a PNG.
    expect([png.readUInt32BE(16), png.readUInt32BE(20)]).toEqual([1200, 630])
    // What WhatsApp accepts.
    expect(png.length).toBeLessThan(600 * 1024)
  }
})
```

- [ ] **3. Lancialo:** `CI=1 npx playwright test player-files --project desktop`. Deve fallire perché `pictures.json` non esiste.
- [ ] **4. Script.** `node scripts/draw_player_pictures.mjs`, senza argomenti:
  - usa `chromium` di `@playwright/test` con `channel: 'chrome'`, finestra 400×210 e `deviceScaleFactor: 3`;
  - il disegno è quello di [figura.html](figura.html), da portare dentro lo script. L'icona va inserita come `data:`; il ruolo ha l'iniziale maiuscola;
  - prima controlla tutte le sfide e poi scrive. Si ferma con un errore che dice sfida e stagione se il titolo va a capo (alto più di 36), se i numeri arrivano a meno di 8 dal logo o oltre 200 in basso, o se la larghezza supera 400;
  - svuota la cartella, scrive le figure e per ultimo `pictures.json`, così un'interruzione si vede dal test;
  - su un sistema diverso da macOS si ferma: il carattere sarebbe un altro.
- [ ] **5. Prova che il controllo scatti:** metti per un momento `appearances: 88888` a una sfida, lancia lo script e verifica che si fermi senza scrivere figure. Rimetti il valore giusto.
- [ ] **6. Genera le figure** e rilancia il test del passo 2: deve passare. Confronta a occhio `554903-2024-25.png` con [figura.png](figura.png), e guarda anche un centrocampista con dieci gialli o più.
- [ ] **7. Documenti.** Nel README, sotto l'importazione di Identikit: dopo `--rebuild` si lancia `node scripts/draw_player_pictures.mjs`, su un Mac con Chrome, e si salvano insieme figure e dati. In `CONTEXT.md`, sotto Identikit:

```markdown
**Figura**:
L'immagine di una sfida che si vede condividendola: i dati della figurina senza il nome, il logo e «Chi è?». È l'anteprima del link.
_Avoid_: Figurina, che è quella del gioco.
```

- [ ] **8. Commit:** `feat: draw a picture for every Identikit challenge`.

---

## Task 2 — Un link per ogni sfida

**File**

- Modifica: `src/player-challenge.ts`, `src/PlayerCard.vue`, `src/challenge-files.ts`, `vite.config.ts`, `identikit/index.html`
- Crea: `public/identikit.jpg`
- Test: `tests/player-files.spec.ts`

**Usa:** l'indirizzo delle figure del task 1.

**Produce**

- In `src/player-challenge.ts`: `cardTitle(challenge: PlayerChallenge, revealed: boolean): string`, `spokenCard(challenge: PlayerChallenge, revealed: boolean): string` e `picturePath(challenge: PlayerChallenge): string`. Le prime due sono la logica che oggi sta in `PlayerCard.vue`, spostata e non copiata, con i nomi che ha già nell'app (`title`, `spokenCard`).
- In `src/challenge-files.ts`: `playerPages(page: string): Record<string, string>`, da data a HTML.

- [ ] **1. Test dei file.** In `tests/player-files.spec.ts`, con lo stesso `build` in memoria degli altri test, un test «ogni data ha la sua pagina, con la figura della sfida e senza il nome». Le pagine `identikit/<data>/index.html` devono avere esattamente le date di `giocatore/`, e per ognuna:

```ts
const meta = (property: string) => page.match(new RegExp(`<meta property="${property}" content="([^"]*)"`))?.[1]
const picture = `/identikit/figure/${expected.player_id}-${expected.season}.png`
expect(meta('og:url')).toBe(`https://golgames.app/identikit/${date}/`)
expect(meta('og:image')).toBe(`https://golgames.app${picture}`)
expect(existsSync(`public${picture}`)).toBe(true)
expect([meta('og:image:width'), meta('og:image:height')]).toEqual(['1200', '630'])
expect(meta('og:image:alt')).toMatch(new RegExp(`^${expected.role}, stagione ${expected.season}\\. .+\\. Chi è\\?$`, 'i'))
expect(page).not.toContain(expected.name)
```

  La pagina senza data ha `og:image` uguale a `https://golgames.app/identikit.jpg`, e il file esiste.

- [ ] **2. Test nel browser.** «il link di una data apre quella sfida, e una data vecchia quella del giorno». `page.route('https://golgames.app/**')` risponde con i file della build in memoria; l'orologio è fermo alle 12 UTC dell'ultima data del calendario:

| Indirizzo | Giorno acceso nel calendario | Indirizzo dopo l'apertura |
|---|---|---|
| `/identikit/<terzultima>/?fbclid=prova` | terzultima | `/identikit/?giorno=<terzultima>` |
| `/identikit/<ultima>/` | «Oggi» | `/identikit/?giorno=<ultima>` |
| `/identikit/<prima>/`, più vecchia di sette giorni | «Oggi» | `/identikit/?giorno=<prima>` |

  Dalla terzultima, «Giorno precedente» porta alla sfida del giorno prima. Nessun `pageerror`.

- [ ] **3. Lancia i due test:** falliscono perché le pagine non ci sono.
- [ ] **4. Anteprima senza data.** Le quattro righe `og:image` in `identikit/index.html`, come in `index.html`, con testo alternativo «Il logo di Gol Games e la domanda «Chi è?»». L'immagine:

```bash
sips -s format jpeg -s formatOptions 90 .scratch/identikit-condividi/anteprima-generica.png --out public/identikit.jpg
```

- [ ] **5. `playerPages`.** Parte dall'HTML già costruito, e per ogni data con una sfida cambia `og:url`, `og:image` e `og:image:alt`, che è `spokenCard(challenge, false)` seguito da ` Chi è?`. Nel `<head>` aggiunge:

```html
<script>history.replaceState(null, '', '/identikit/?giorno=2026-11-22')</script>
```

  Se una delle righe da cambiare non c'è, la build si ferma: altrimenti in chat arriverebbe la figura sbagliata senza che nessuno se ne accorga.

- [ ] **6. `vite.config.ts`.** `generateBundle` diventa `{ order: 'post', async handler(_, bundle) { … } }`. Senza `post` la pagina `identikit/index.html` non è ancora nel bundle: l'ho provato.
- [ ] **7. Rilancia** `CI=1 npx playwright test player-files` e `npm run typecheck`: passano. Passano anche i test della figurina in `player-game`, che confermano lo spostamento di `spokenCard`.
- [ ] **8. Commit:** `feat: give every Identikit challenge its own address and preview`.

---

## Task 3 — La prova nelle chat

Serve il proprietario del gioco. I task 1 e 2 non cambiano niente di quello che si vede giocando. Vanno pubblicati per forza: le righe `og:` puntano a `golgames.app`, e le chat leggono solo pagine aperte a tutti.

- [ ] Con un sì esplicito, merge in `main` e push.
- [ ] Da un computer, `curl` di `https://golgames.app/identikit/<oggi>/`, con e senza barra finale: risponde 200 con le righe `og:` giuste. La figura risponde 200 con `image/png`.
- [ ] Il link di oggi e quello di ieri, incollati a mano in WhatsApp, Messaggi e Telegram su iPhone e in WhatsApp su Android. Si segna nella spec quanto grande appare la figura in ognuna.

Se WhatsApp mostra solo una miniatura illeggibile, ci si ferma e si riparla di cosa mandare. Altrimenti si continua. I task 4 e 5 si possono costruire anche prima della prova, e insieme tra loro, ma non pubblicare.

---

## Task 4 — Condividere dal sito

**File**

- Crea: `src/ShareSheet.vue`
- Modifica: `src/PlayerApp.vue`, `src/PlayerGame.vue`, `src/player.css`, `public/supporto.html`, `public/privacy.html`, `.scratch/identikit/spec.md`
- Test: `tests/player-game.spec.ts`

**Usa:** `spokenCard` e `picturePath` del task 2.

**Produce:** `PlayerGame` riceve `{ challenge: PlayerChallenge; date: string }`. `ShareSheet` riceve le stesse due e con `defineExpose` offre `open(): void`.

- [ ] **1. Adatta i test di oggi** che cercano titoli e frasi vecchi (`grep -n "Occhio da\|Ci sei arrivato\|Al primo colpo\|Ti è sfuggito\|Era Mateo\|° tentativo\."`):
  - la tabella dei sei tentativi ha solo errori e suono. Il titolo è `Indovinato al ${errors + 1}° tentativo` e ha il focus;
  - dopo sei errori il titolo si legge «Non indovinato» e il suo nome accessibile è `Non indovinato. Era Mateo Retegui`;
  - dove si contava che in `main` non restassero campi o bottoni, ora non resta il `form`;
  - i test sulle misure guardano titolo e «Condividi» al posto di titolo e frase. Il confronto fra riquadro del campo e riquadro del finale resta com'è.
- [ ] **2. Test nuovi.** `navigator.share` e `navigator.clipboard.writeText` si sostituiscono con `addInitScript`, annotando quello che ricevono.

| Test | Cosa controlla |
|---|---|
| «Condividi» apre il foglio con la figura della sfida | Prima il dialogo non si vede. Poi ha nome «Vediamo se lo sa un amico», l'immagine `/identikit/figure/554903-2024-25.png` e il testo alternativo che comincia con `Attaccante, stagione 2024-25.` e finisce con `Chi è?`. Il nome Retegui non c'è |
| parte solo il link, con la data della sfida | `share` riceve `{ url: 'https://golgames.app/identikit/2026-11-22/' }` e nient'altro. Da `?giorno=2026-11-21`, giocata con `oneOfEach`, l'indirizzo finisce con `2026-11-21/` |
| riaprendo una sfida conclusa si può condividere | Dopo `reload` «Condividi» apre il foglio |
| se la condivisione non va, il foglio resta aperto | `share` che rifiuta con `AbortError`, poi con `InvalidStateError`, premuto due volte: dialogo visibile, nessun `pageerror` |
| senza condivisione resta solo «Copia il link» | Con `navigator.share` assente il foglio ha «Copia il link» e la ×, non «Condividi» |
| «Copia il link» dice com'è andata | Il testo copiato è l'indirizzo. Il tasto dice «Copiato» e poi torna «Copia il link»; se `writeText` rifiuta o `clipboard` non esiste dice «Copia non riuscita». Un'area `aria-live` ripete l'esito |
| il foglio si chiude nei tre modi | ×, clic fuori, Esc: il focus torna su «Condividi». Un clic dentro non lo chiude |
| senza figura il foglio funziona lo stesso | Con la figura che risponde 404 il suo riquadro ha la stessa altezza e «Copia il link» copia |
| a mezzanotte il foglio della vecchia sfida sparisce | Come il test di oggi su mezzanotte, con il foglio aperto: dopo c'è la sfida nuova e nessun dialogo |
| il foglio sta nello schermo | A 375×553 il dialogo è tutto visibile; a 1280×800 è largo 440 e centrato; a 320×640 con il testo al 200% i due tasti stanno uno sotto l'altro e niente è tagliato in larghezza |
| con «Riduci movimento» il foglio compare subito | `animation-name` è `none` |

- [ ] **3. Lancia** `CI=1 npx playwright test player-game`: falliscono solo i test toccati.
- [ ] **4. Il finale.** `ending` diventa una stringa, con spazi che non si spezzano tra «al», il numero e «tentativo». Dopo «Non indovinato» uno `<span class="visually-hidden">` dice «. Era {nome}». Il paragrafo `#ending` sparisce. «Condividi» è un `<button type="button">` con l'icona nascosta ai lettori di schermo.
- [ ] **5. La barra.** Provata a 320, 375, 402 e 1280, anche con il testo al 200%:

```css
/* The button goes below only when not even the longest piece of the sentence fits beside it. */
.player-ending { display: flex; flex-wrap: wrap; align-items: center; gap: 10px 14px; }
.player-ending h2 { flex: 1 1 auto; width: min-content; font-size: min(1.4375rem, 12vw); }
```

  Da 761 px il corpo è `1.75rem`. Le altezze minime restano quelle di oggi. «Condividi» prende lo stile di «Invia», estendendo i selettori che ci sono.
- [ ] **6. `ShareSheet.vue`.** Un `<dialog>` con `showModal()`, accanto a `.player-layout` e non dentro, dove prenderebbe le regole dei suoi figli. Esc e ritorno del focus li dà il browser. Il clic fuori si riconosce perché arriva sul `<dialog>` stesso: il contenuto sta in un `div` che lo riempie. All'apertura il focus va sul primo dei due tasti, con `autofocus`. Il foglio sale in 250 ms. Il riquadro della figura ha `aspect-ratio: 1200 / 630` e il fondo blu. Ogni rifiuto di `share` si ignora: chi annulla non ha fatto un errore, e il link si può sempre copiare.
- [ ] **7. `PlayerApp.vue`** passa `:date="selectedDate"`.
- [ ] **8. Rilancia** tutti i test e `npm run typecheck`: passano.
- [ ] **9. Guarda la pagina** a 402×714, 375×553 e 1280×800, accanto a [stati.png](stati.png).
- [ ] **10. Documenti.**
  - `public/supporto.html`, in fondo alla parte su Identikit: «A sfida conclusa puoi mandarla a un amico con «Condividi»: riceve un link con il ruolo e i numeri, senza il nome. Dopo sette giorni il link apre la sfida del giorno.»
  - `public/privacy.html`, prima di «Promemoria», un titolo «Condivisione» e: «Se condividi una sfida di Identikit, parte solo il suo indirizzo, uguale per tutti, con l'app che scegli tu. Gol Games non sa a chi lo mandi. Per mostrare l'anteprima, l'app di chat può chiedere la pagina a questo sito, come in una visita qualunque.» La data in alto è quella della pubblicazione.
  - `.scratch/identikit/spec.md`: al posto della tabella del finale, una riga che rimanda alla [spec](spec.md#a-fine-sfida).
- [ ] **11. Commit:** `feat: share an Identikit challenge from the site`.

---

## Task 5 — Condividere dall'app

**File**

- Crea: `ios/MissingXI/ShareSheet.swift`
- Modifica: `ios/MissingXI/PlayerChallenge.swift`, `ios/MissingXI/PlayerGame.swift`, `ios/MissingXI/PlayerChallengeView.swift`
- Test: `ios/MissingXITests/PlayerGameTests.swift`, `ios/MissingXITests/PlayerTests.swift`

**Usa:** le figure del task 1, scaricate dal sito.

**Produce:** in `PlayerChallenge`, `var link: URL` e `var picture: URL`. In `PlayerGame`, `var ending: String`. `struct ShareSheet: View` con `let challenge: PlayerChallenge`.

- [ ] **1. Test degli indirizzi**, in `decodesAPublishedPlayerFile`:

```swift
#expect(challenge.link.absoluteString == "https://golgames.app/identikit/2026-12-31/")
#expect(challenge.picture.path() == "/identikit/figure/554903-2024-25.png")
```

- [ ] **2. Test del finale.** In `PlayerGameTests` `ending` è «Indovinato al N° tentativo» per N da 1 a 6 e «Non indovinato» dopo sei errori; i suoni non cambiano. In `PlayerTests`:
  - gli ultimi due elementi letti sono la frase e «Condividi». Dopo sei errori la frase letta è «Non indovinato. Era Sergej Milinković-Savić»;
  - tutti e due stanno negli ultimi 90 punti a 375×458 e a 402×623, e il pallone non cambia misura;
  - con `accessibility5` a 375×458 stanno tutti e due nello schermo, il tasto sotto la frase;
  - la pagina completa ora ha almeno 11 elementi, non 10: la soglia in `open` va alzata.
- [ ] **3. Test del foglio.** Estrai da `open` la parte che mette una vista in una finestra. Il foglio, letto con VoiceOver, ha nell'ordine: «Vediamo se lo sa un amico», la descrizione della figura (`spokenCard(revealed: false)` e ` Chi è?`), «Condividi», «Copia il link». La descrizione c'è anche se la figura non si scarica.
- [ ] **4. Lancia i test:** non compilano, perché `link` e `picture` non esistono.
- [ ] **5. `PlayerChallenge` e `PlayerGame`.** `link` parte sempre da `https://golgames.app`; `picture` da `ChallengeFiles.baseURL`, così in prova arriva da `vite preview`.
- [ ] **6. La barra.** `ViewThatFits(in: .horizontal)`: prima frase e tasto affiancati, poi uno sotto l'altra. La frase va a capo prima di «al» con un a capo vero: con il solo spazio `ViewThatFits` la misurerebbe su una riga e metterebbe sempre il tasto sotto. Corpo 23 con `@ScaledMetric`, altezza minima 74 come oggi. `endingFocused` resta sulla frase.
- [ ] **7. `ShareSheet.swift`.** Alto quanto il contenuto e con la lineetta, come `HowToPlayPanel`, ma bianco e con le misure della spec. `AsyncImage` con fondo blu finché non arriva; `ShareLink(item: challenge.link)`; «Copia il link» scrive in `UIPasteboard.general.url`, dice «Copiato» per 2 secondi e lo annuncia a VoiceOver. Con testo molto grande i tasti vanno uno sotto l'altro, e il foglio scorre se non ci sta.
- [ ] **8. Lancia tutti i test dell'app:** passano.
- [ ] **9. Nel simulatore**, con `vite preview` del branch: vittoria, sconfitta, sfida riaperta, sfida di ieri; foglio aperto e chiuso; «Condividi» fino al menu di sistema; senza rete; testo xxxL e accessibilità; VoiceOver; «Riduci movimento». Confronta con [stati.png](stati.png).
- [ ] **10. Commit:** `feat: share an Identikit challenge from the app`.

---

## Task 6 — Prove su telefoni veri

- [ ] **1. Revisione** di tutto il branch.
- [ ] **2. Il sito sul telefono.** Con un sì, push del branch, che non va online: Vercel ne crea un'anteprima in HTTPS, e per aprirla può chiedere l'accesso a Vercel. Il server del Mac non basta: dal suo indirizzo di rete `navigator.share` e `navigator.clipboard` non esistono, l'ho provato con Chrome.
- [ ] **3. L'app sul telefono,** installata da Xcode sopra quella che c'è, senza cancellarla: dentro ci sono i progressi.
- [ ] **4. Le prove del [ticket 06](issues/06-prove-su-telefoni-veri.md).** Quello che non va si corregge qui.
- [ ] **5. Si chiede** se unire e pubblicare il sito. L'app esce dopo.

## Più avanti

- L'app Android, in lavorazione in `feature/app-android`, non ha ancora Identikit: quando l'avrà, userà le stesse figure e gli stessi indirizzi.
