#!/usr/bin/env python3
"""
Test: rosa del Milan 2025/26 da Wikidata, con carriere e attributi.

Solo libreria standard di Python (3.9+). Uso:

    python3 test_milan_wikidata.py --email tua@email.it

Opzioni utili:
    --club Q1543        club da interrogare (default: Milan)
    --stagione 2025     anno di inizio stagione (2025 = stagione 2025/26)
    --endpoint v2       v2 (QLever, default) oppure v1 (Blazegraph, in dismissione)

Crea due file CSV nella cartella corrente e stampa un resoconto
sulla copertura dei dati e una classifica di prova.
"""
import argparse
import csv
import json
import math
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import date

ENDPOINTS = {
    "v2": "https://query-next.wikidata.org/sparql",
    "v1": "https://query.wikidata.org/sparql",
}

PREFIXES = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
PREFIX p: <http://www.wikidata.org/prop/>
PREFIX ps: <http://www.wikidata.org/prop/statement/>
PREFIX pq: <http://www.wikidata.org/prop/qualifier/>
PREFIX pqv: <http://www.wikidata.org/prop/qualifier/value/>
PREFIX wikibase: <http://wikiba.se/ontology#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX schema: <http://schema.org/>
"""

CALCIATORE = "Q937857"        # occupazione: calciatore
NAZIONALE = "Q6979593"        # istanza di: nazionale di calcio
BLOCCO = 40                   # giocatori per query con VALUES
PAUSA = 1.0                   # secondi tra una query e l'altra


# ---------------------------------------------------------------- SPARQL

def etichetta(var):
    """Etichetta in italiano, altrimenti in inglese. SPARQL standard,
    funziona sia su v1 che su v2 senza il servizio wikibase:label."""
    return (
        f'OPTIONAL {{ ?{var} rdfs:label ?{var}_it FILTER(LANG(?{var}_it) = "it") }}\n'
        f'  OPTIONAL {{ ?{var} rdfs:label ?{var}_en FILTER(LANG(?{var}_en) = "en") }}\n'
        f'  BIND(COALESCE(?{var}_it, ?{var}_en) AS ?{var}Label)'
    )


def date_periodo(stmt):
    """Inizio, fine e presenze di un periodo P54, con la precisione delle date."""
    return f"""OPTIONAL {{ ?{stmt} pq:P580 ?start }}
  OPTIONAL {{ ?{stmt} pqv:P580 ?sv . ?sv wikibase:timePrecision ?startPrec }}
  OPTIONAL {{ ?{stmt} pq:P582 ?end }}
  OPTIONAL {{ ?{stmt} pqv:P582 ?ev . ?ev wikibase:timePrecision ?endPrec }}
  OPTIONAL {{ ?{stmt} pq:P1350 ?presenze }}"""


def q_periodi_club(club):
    return PREFIXES + f"""
SELECT ?p ?pLabel ?start ?startPrec ?end ?endPrec ?presenze WHERE {{
  ?p wdt:P106 wd:{CALCIATORE} ;
     p:P54 ?s .
  ?s ps:P54 wd:{club} .
  {date_periodo('s')}
  {etichetta('p')}
}}"""


def values(qids):
    return "VALUES ?p { " + " ".join(f"wd:{q}" for q in qids) + " }"


def q_carriere(qids):
    return PREFIXES + f"""
SELECT ?p ?club ?clubLabel ?naz ?start ?startPrec ?end ?endPrec ?presenze WHERE {{
  {values(qids)}
  ?p p:P54 ?s .
  ?s ps:P54 ?club .
  {date_periodo('s')}
  OPTIONAL {{ ?club wdt:P31 wd:{NAZIONALE} . BIND(true AS ?naz) }}
  {etichetta('club')}
}}"""


def q_proprieta(qids, prop):
    return PREFIXES + f"""
SELECT ?p ?v ?vLabel WHERE {{
  {values(qids)}
  ?p wdt:{prop} ?v .
  {etichetta('v')}
}}"""


def q_sitelinks(qids):
    # Conta le pagine Wikimedia collegate: indice di fama.
    return PREFIXES + f"""
SELECT ?p (COUNT(DISTINCT ?a) AS ?n) WHERE {{
  {values(qids)}
  ?a schema:about ?p ;
     schema:isPartOf ?sito .
}} GROUP BY ?p"""


def esegui(endpoint, query, user_agent, tentativi=5):
    """POST al servizio SPARQL con attesa crescente su 429 e 5xx.
    Se la POST viene rifiutata con un altro 4xx, riprova in GET."""
    intestazioni = {
        "Accept": "application/sparql-results+json",
        "User-Agent": user_agent,
    }
    corpo = urllib.parse.urlencode({"query": query}).encode()
    usa_get = False
    for tentativo in range(tentativi):
        if usa_get:
            req = urllib.request.Request(
                endpoint + "?" + urllib.parse.urlencode({"query": query}),
                headers=intestazioni)
        else:
            req = urllib.request.Request(
                endpoint, data=corpo,
                headers={**intestazioni,
                         "Content-Type": "application/x-www-form-urlencoded"})
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                righe = json.load(r)["results"]["bindings"]
            time.sleep(PAUSA)
            return righe
        except urllib.error.HTTPError as e:
            if e.code == 429 or e.code >= 500:
                attesa = int(e.headers.get("Retry-After") or 2 ** (tentativo + 1))
                print(f"  HTTP {e.code}, riprovo tra {attesa}s", file=sys.stderr)
                time.sleep(attesa)
            elif not usa_get:
                usa_get = True
            else:
                messaggio = e.read().decode(errors="replace")[:800]
                raise SystemExit(f"Errore HTTP {e.code}:\n{messaggio}")
        except urllib.error.URLError as e:
            raise SystemExit(f"Impossibile raggiungere {endpoint}: {e.reason}")
    raise SystemExit("Troppi tentativi falliti, riprova più tardi.")


# ---------------------------------------------------------------- parsing

def valore(riga, nome):
    """Valore di una variabile, o None se manca o è un 'valore sconosciuto'."""
    b = riga.get(nome)
    if not b:
        return None
    if b["type"] == "uri":
        v = b["value"]
        if "/.well-known/genid/" in v:
            return None
        return v.rsplit("/", 1)[-1]
    if b["type"] == "bnode":
        return None
    return b["value"]


def leggi_data(testo, precisione, ruolo):
    """Converte una data Wikidata in date.
    Con precisione all'anno (9, o data al 1° gennaio senza precisione nota)
    l'inizio cade il 1° luglio e la fine il 30 giugno: così "2019–2023"
    conta come 4 stagioni e chi parte nel 2025 non sembra in rosa nel 2025/26."""
    if not testo or testo.startswith("-"):
        return None
    try:
        a, m, g = int(testo[0:4]), int(testo[5:7]), int(testo[8:10])
    except ValueError:
        return None
    if precisione is not None:
        solo_anno = int(precisione) <= 9
    else:
        solo_anno = (m, g) == (1, 1)
    if solo_anno or m == 0 or g == 0:
        return date(a, 7, 1) if ruolo == "inizio" else date(a, 6, 30)
    return date(a, m, g)


def periodo(riga):
    return {
        "fine_sconosciuta": "end" in riga and valore(riga, "end") is None,
        "inizio": leggi_data(valore(riga, "start"), valore(riga, "startPrec"), "inizio"),
        "fine": leggi_data(valore(riga, "end"), valore(riga, "endPrec"), "fine"),
        "presenze": int(float(valore(riga, "presenze"))) if valore(riga, "presenze") else None,
    }


def a_blocchi(lista, n):
    for i in range(0, len(lista), n):
        yield lista[i:i + n]


def sovrapposizione_anni(a_inizio, a_fine, b_inizio, b_fine, oggi):
    """Anni (anche frazionari) passati insieme in due periodi."""
    if not a_inizio or not b_inizio:
        return 0.0
    fine = min(a_fine or oggi, b_fine or oggi)
    inizio = max(a_inizio, b_inizio)
    giorni = (fine - inizio).days
    return max(0.0, giorni / 365.25)


# ---------------------------------------------------------------- test

MIN_GIORNI = 30   # un periodo conta se cade nella stagione per almeno 30 giorni


def giorni_in_stagione(pr, inizio_st, fine_st):
    """Giorni del periodo dentro la stagione. Così chi lascia il 1° luglio
    o arriva il 30 giugno non viene contato nella stagione."""
    if pr["inizio"] is None or pr["fine_sconosciuta"]:
        return 0
    fine = pr["fine"] or fine_st
    return (min(fine, fine_st) - max(pr["inizio"], inizio_st)).days


def rosa_stagione(righe, anno):
    """Giocatori con un periodo al club dentro la stagione anno/anno+1."""
    inizio_st, fine_st = date(anno, 7, 1), date(anno + 1, 6, 30)
    rosa, senza_data, fine_ignota = {}, 0, 0
    for r in righe:
        pr = periodo(r)
        qid = valore(r, "p")
        if pr["inizio"] is None:
            senza_data += 1
            continue
        if pr["fine_sconosciuta"]:
            fine_ignota += 1
            continue
        if giorni_in_stagione(pr, inizio_st, fine_st) >= MIN_GIORNI:
            vecchio = rosa.get(qid)
            if not vecchio or pr["inizio"] > vecchio["inizio"]:
                rosa[qid] = {"nome": valore(r, "pLabel") or qid, **pr}
    return rosa, senza_data, fine_ignota


def punteggio(t, c, oggi):
    """Formula di vicinanza (versione Wikidata) tra bersaglio t e candidato c."""
    punti, motivi = 0.0, []
    stagioni, club_epoca_diversa = 0.0, []
    for club, pt in t["club"].items():
        if club not in c["club"]:
            continue
        insieme = sum(sovrapposizione_anni(a["inizio"], a["fine"], b["inizio"], b["fine"], oggi)
                      for a in pt for b in c["club"][club])
        if insieme > 0:
            stagioni += insieme
            motivi.append(f"{insieme:.1f} anni insieme ({t['nomi_club'][club]})")
        else:
            club_epoca_diversa.append(club)
    if stagioni:
        punti += 100 * math.log2(1 + stagioni)
    for club in club_epoca_diversa:
        punti += 30
        motivi.append(f"stesso club in epoche diverse: {t['nomi_club'][club]}")
    if t["nazionalita"] & c["nazionalita"]:
        punti += 12
        motivi.append("stessa nazionalità")
    if t["ruolo"] & c["ruolo"]:
        punti += 5
        motivi.append("stesso ruolo")
    if t["nascita"] and c["nascita"]:
        diff = abs((t["nascita"] - c["nascita"]).days) / 365.25
        punti += 10 * max(0.0, 1 - diff / 10)
    if t["citta"] & c["citta"]:
        punti += 8
        motivi.append("stessa città di nascita")
    return punti, motivi


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--email", required=True, help="contatto per lo User-Agent")
    ap.add_argument("--club", default="Q1543")
    ap.add_argument("--stagione", type=int, default=2025)
    ap.add_argument("--endpoint", choices=ENDPOINTS, default="v2")
    args = ap.parse_args()

    endpoint = ENDPOINTS[args.endpoint]
    ua = f"SerieAContextoTest/0.1 ({args.email})"
    oggi = date.today()
    etichetta_st = f"{args.stagione}/{str(args.stagione + 1)[-2:]}"

    def q(query):
        return esegui(endpoint, query, ua)

    # 1) periodi al club e rosa della stagione
    print(f"[1/4] Periodi al club {args.club} ({endpoint})")
    righe = q(q_periodi_club(args.club))
    rosa, senza_data, fine_ignota = rosa_stagione(righe, args.stagione)
    qids = sorted(rosa)
    print(f"      {len(righe)} periodi in tutto, {senza_data} senza data di inizio, "
          f"{fine_ignota} con fine 'sconosciuta', "
          f"{len(qids)} giocatori nella stagione {etichetta_st}")
    if not qids:
        raise SystemExit("Nessun giocatore trovato: controlla l'ID del club o la stagione.")

    # 2) carriere complete
    print("[2/4] Carriere complete")
    carriere = {qid: [] for qid in qids}
    nomi_club = {}
    for blocco in a_blocchi(qids, BLOCCO):
        for r in q(q_carriere(blocco)):
            club = valore(r, "club")
            if not club:
                continue
            nomi_club[club] = valore(r, "clubLabel") or club
            carriere[valore(r, "p")].append({
                "club": club,
                "nazionale": valore(r, "naz") is not None
                             or "nazionale" in nomi_club[club].lower()
                             or "national" in nomi_club[club].lower(),
                **periodo(r),
            })

    # 3) attributi
    print("[3/4] Attributi (nazionalità, ruolo, nascita, fama)")
    attr = {qid: {"P1532": [], "P27": [], "P413": [], "P569": [], "P19": [], "fama": 0}
            for qid in qids}
    for prop in ["P1532", "P27", "P413", "P569", "P19"]:
        for blocco in a_blocchi(qids, BLOCCO):
            for r in q(q_proprieta(blocco, prop)):
                v = valore(r, "v")
                if v:
                    attr[valore(r, "p")][prop].append((v, valore(r, "vLabel") or v))
    for blocco in a_blocchi(qids, BLOCCO):
        for r in q(q_sitelinks(blocco)):
            attr[valore(r, "p")]["fama"] = int(valore(r, "n"))

    # 4) controlli di qualità e file
    print("[4/4] Controlli e file CSV\n")
    inizio_st, fine_st = date(args.stagione, 7, 1), date(args.stagione + 1, 6, 30)
    giocatori = {}
    for qid in qids:
        a, g = attr[qid], rosa[qid]
        altri = [nomi_club[p["club"]] for p in carriere[qid]
                 if p["club"] != args.club and not p["nazionale"]
                 and giorni_in_stagione(p, inizio_st, fine_st) >= MIN_GIORNI]
        nascita = leggi_data(a["P569"][0][0], 11, "inizio") if a["P569"] else None
        naz = a["P1532"] or a["P27"]
        club = {}
        for p in carriere[qid]:
            if not p["nazionale"]:
                club.setdefault(p["club"], []).append(p)
        giocatori[qid] = {
            "qid": qid, "nome": g["nome"],
            "inizio": g["inizio"], "fine": g["fine"], "presenze": g["presenze"],
            "nazionalita": {v for v, _ in naz},
            "nazionalita_txt": ", ".join(l for _, l in naz),
            "fonte_naz": "P1532" if a["P1532"] else ("P27" if a["P27"] else ""),
            "ruolo": {v for v, _ in a["P413"]},
            "ruolo_txt": ", ".join(l for _, l in a["P413"]),
            "nascita": nascita,
            "citta": {v for v, _ in a["P19"]},
            "citta_txt": ", ".join(l for _, l in a["P19"]),
            "fama": a["fama"],
            "club": club, "nomi_club": nomi_club,
            "avviso": ("in un altro club nella stessa stagione: " + ", ".join(altri)) if altri else "",
        }

    file_rosa = f"rosa_{args.club}_{args.stagione}.csv"
    with open(file_rosa, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["qid", "nome", "inizio", "fine", "presenze_periodo", "nazionalita",
                    "fonte_nazionalita", "ruolo", "nascita", "citta_nascita", "sitelinks", "avviso"])
        for g in sorted(giocatori.values(), key=lambda x: -x["fama"]):
            w.writerow([g["qid"], g["nome"], g["inizio"], g["fine"] or "", g["presenze"] or "",
                        g["nazionalita_txt"], g["fonte_naz"], g["ruolo_txt"],
                        g["nascita"] or "", g["citta_txt"], g["fama"], g["avviso"]])

    file_carriere = f"carriere_{args.club}_{args.stagione}.csv"
    with open(file_carriere, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["qid", "nome", "club_qid", "club", "nazionale", "inizio", "fine", "presenze"])
        for qid in qids:
            for p in sorted(carriere[qid], key=lambda x: x["inizio"] or date.min):
                w.writerow([qid, giocatori[qid]["nome"], p["club"], nomi_club[p["club"]],
                            "sì" if p["nazionale"] else "", p["inizio"] or "",
                            p["fine"] or "", p["presenze"] or ""])

    # resoconto
    n = len(giocatori)
    periodi = [p for qid in qids for p in carriere[qid]]

    def perc(k):
        return f"{100 * k / max(n, 1):.0f}%"

    print(f"Rosa {etichetta_st}: {n} giocatori (attesi circa 25-35, prestiti compresi)\n")
    print("Copertura dei dati")
    print(f"  nazionalità sportiva (P1532) : {perc(sum(1 for g in giocatori.values() if g['fonte_naz'] == 'P1532'))}")
    print(f"  nazionalità qualsiasi        : {perc(sum(1 for g in giocatori.values() if g['nazionalita']))}")
    print(f"  ruolo (P413)                 : {perc(sum(1 for g in giocatori.values() if g['ruolo']))}")
    print(f"  data di nascita (P569)       : {perc(sum(1 for g in giocatori.values() if g['nascita']))}")
    print(f"  città di nascita (P19)       : {perc(sum(1 for g in giocatori.values() if g['citta']))}")
    print(f"  presenze nel periodo Milan   : {perc(sum(1 for g in giocatori.values() if g['presenze']))}")
    tot = max(len(periodi), 1)
    print(f"  periodi di carriera: {len(periodi)}, con inizio {100 * sum(1 for p in periodi if p['inizio']) / tot:.0f}%, "
          f"con fine {100 * sum(1 for p in periodi if p['fine']) / tot:.0f}%, "
          f"con presenze {100 * sum(1 for p in periodi if p['presenze']) / tot:.0f}%\n")

    print("Rosa (ordinata per fama)")
    for g in sorted(giocatori.values(), key=lambda x: -x["fama"]):
        fine = g["fine"].year if g["fine"] else "oggi"
        print(f"  {g['nome']:<28} {g['inizio'].year}-{fine:<5} {g['ruolo_txt'][:22]:<22} "
              f"{g['nazionalita_txt'][:18]:<18} sitelinks {g['fama']}")
    avvisi = [g for g in giocatori.values() if g["avviso"]]
    if avvisi:
        print("\nDa controllare: prestito, cessione a metà stagione o dato non aggiornato")
        for g in avvisi:
            print(f"  {g['nome']}: {g['avviso']}")

    # classifica di prova: bersaglio = il più famoso della rosa
    bersaglio = max(giocatori.values(), key=lambda x: x["fama"])
    classifica = sorted(
        ((punteggio(bersaglio, c, oggi), c["nome"]) for c in giocatori.values()
         if c["qid"] != bersaglio["qid"]),
        key=lambda x: -x[0][0])
    print(f"\nClassifica di prova, giocatore segreto: {bersaglio['nome']}")
    for i, ((punti, motivi), nome) in enumerate(classifica[:10], start=2):
        print(f"  #{i:<3} {nome:<28} {punti:6.1f}  {'; '.join(motivi)}")

    print(f"\nFile creati: {file_rosa}, {file_carriere}")


if __name__ == "__main__":
    main()
