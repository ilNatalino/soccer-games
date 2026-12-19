# 01 — Regole della sfida in un modulo condiviso

**Blocked by:** nessuno  
**Status:** needs-triage

Le regole che oggi `Game.vue` applica mentre la pagina gira vengono spostate in un modulo condiviso, così si possono usare per generare i [file delle sfide](../spec.md). Chi gioca sul sito non nota differenze.

- [ ] Normalizzazione delle lettere, griglia del nome, divisione in reparti con i ruoli e scelta della palette stanno in un modulo condiviso, e `Game.vue` li importa da lì.
- [ ] Il nome da mostrare segue le regole attuali:
  - prima la correzione per `player_id`, eventualmente limitata a una squadra;
  - poi il nome breve senza iniziale puntata;
  - infine il nome intero, se il nome breve non ha lettere.
- [ ] `npm run typecheck` e `npm test` passano senza modificare i test esistenti.
