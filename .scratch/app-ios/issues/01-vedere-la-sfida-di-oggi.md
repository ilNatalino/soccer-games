# 01 — Vedere la sfida di oggi

**Blocked by:** [File delle sfide 02 — Pubblicare i file delle sfide](../../sfide-json/issues/02-pubblicare-i-file-delle-sfide.md)  
**Status:** needs-triage

Chi apre l'app vede la sfida di oggi scaricata dal sito: squadre, data, risultato e le undici maglie sul campo. In questo ticket nasce anche il progetto Xcode in `ios/`, come descritto nella [spec](../spec.md).

- [ ] Il progetto SwiftUI sta in `ios/`, usa le cartelle sincronizzate di Xcode ed è per iPhone (iOS 17 o successivo, solo verticale).
- [ ] `.gitignore` esclude `xcuserdata/` e `DerivedData/`.
- [ ] Su Vercel l'«Ignored Build Step» salta il deploy dei commit che toccano solo `ios/`.
- [ ] L'indirizzo dei file delle sfide è scritto in un solo punto. In sviluppo l'app funziona anche con `vite preview` in esecuzione sul Mac.
- [ ] La sfida di oggi segue il fuso di Roma. L'app scarica `index.json` e il file del giorno, poi mostra squadre, data della partita storica e risultato. Una data senza file mostra «Sfida non disponibile».
- [ ] La lettura dei file con `Codable` non si blocca se un file contiene campi in più.
- [ ] Il campo mostra le undici maglie disposte per reparti secondo `lines`:
  - ogni maglia ha il numero, i colori e il motivo di `shirt`;
  - il portiere ha la maglia a tinta unita;
  - senza palette compare la maglia neutra;
  - accanto alle maglie dei marcatori c'è il pallone.
- [ ] Con VoiceOver ogni maglia ha un'etichetta leggibile, che include «Marcatore» quando serve.
