# Barra delle date e modale della maglia — piano

**Spec:** [spec.md](spec.md)

## Vincoli

- Il bersaglio delle frecce è di almeno 44 punti.
- Le etichette di VoiceOver sono «Giorno precedente» e «Giorno successivo».
- Con «Riduci movimento» il pannello si chiude lo stesso, anche se non ci sono lettere che girano.

## Da tenere d'occhio

- Ultima maglia chiusa nel pannello: la richiesta del promemoria deve comparire dopo che il pannello si è chiuso, altrimenti iOS la scarta.
- Toccare una maglia già chiusa apre il pannello con i tentativi in sola lettura, come oggi sotto il campo, e non deve richiudersi da solo.
- Riaprendo l'app con una maglia selezionata il pannello non si apre.

## Task 1 — Barra delle date

**File:** `MissingXI/MissingXIApp.swift`, `MissingXITests/ChallengeTests.swift`

- [ ] Scrivere il test `calendarArrowsStopAtTheEnds` con i giorni `["2026-12-18", "2026-12-19", "2026-12-20"]` e oggi = `2026-12-20`. Su oggi, `next` vale nil e `previous` vale `"2026-12-19"`. Sul 18, `previous` vale nil e `next` vale `"2026-12-19"`.
- [ ] Lanciare il test e vederlo fallire: `previous` e `next` non esistono ancora.
- [ ] In `CalendarView` aggiungere `previous: String?` e `next: String?`. Il `body` diventa le due frecce più l'etichetta al centro, al posto della `ScrollView`.
- [ ] Lanciare i test e vederli passare.

## Task 2 — Modale della maglia

**File:** `MissingXI/ChallengeView.swift`, `MissingXI/GuessView.swift`, `MissingXI/PitchView.swift`

- [ ] In `PitchView` aggiungere `open: (Challenge.Player) -> Void`, da chiamare dopo `state.select`.
- [ ] `GuessView` riceve `player` invece di leggere `state.selected`. Perde il testo d'aiuto e il cambio di focus legato alla selezione.
- [ ] In `ChallengeView`:
  - aggiungere `@State editing: Challenge.Player?` e `.sheet(item: $editing)`;
  - il pannello contiene il titolo «Maglia N · ruolo», «Chiudi» e `GuessView` dentro una `ScrollView`;
  - si chiude da solo 0,6 s dopo che `visibleOutcome` passa da nil a un valore;
  - sotto il campo restano il testo d'aiuto e «Concludi»;
  - promemoria e scorrimento verso la prima pagina partono con `state.finished && editing == nil`;
  - togliere gli scorrimenti legati a `selected` e alla tastiera.
- [ ] Compilare, lanciare i test e provare nel simulatore: i tre punti qui sopra, più «Riduci movimento».
