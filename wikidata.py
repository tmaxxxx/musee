# Catalogue étendu : détails des tableaux de q2.csv (≥ 10 articles Wikipédia) via l API Wikidata wbgetentities, en français
import csv, json, re, time, urllib.parse, urllib.request, urllib.error, sys
UA = {"User-Agent": "PaintingWidget/1.0 (personal desktop widget)"}
def api(ids, props):
    q = urllib.parse.urlencode({"action": "wbgetentities", "ids": "|".join(ids), "props": props, "languages": "fr|en", "format": "json"})
    for essai in range(6):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request("https://www.wikidata.org/w/api.php?" + q, headers=UA), timeout=60))["entities"]
        except urllib.error.HTTPError as e:
            print("attente", e.code, flush=True); time.sleep(20 * (essai + 1))
    return {}
lab = lambda e: (e.get("labels", {}).get("fr") or e.get("labels", {}).get("en") or {}).get("value", "")
ids = sorted(((int(r["liens"]), r["p"].rsplit("/", 1)[1]) for r in csv.DictReader(open("q2.csv")) if (r.get("liens") or "").isdigit()), reverse=True)
liens = {q: n for n, q in ids}
ent = {}
for i in range(0, len(ids), 50):
    ent.update(api([q for _, q in ids[i:i + 50]], "labels|claims")); print("tableaux", len(ent), flush=True); time.sleep(1)
def val(e, p):
    out = []
    for c in e.get("claims", {}).get(p, []):
        v = c.get("mainsnak", {}).get("datavalue", {}).get("value")
        if v is not None: out.append(v)
    return out
autres = set()
for e in ent.values():
    for p in ("P170", "P135", "P195"):
        autres.update(v["id"] for v in val(e, p) if isinstance(v, dict) and "id" in v)
autres = sorted(autres); noms = {}
for i in range(0, len(autres), 50):
    for k, e in api(autres[i:i + 50], "labels").items(): noms[k] = lab(e)
    print("noms", len(noms), flush=True); time.sleep(1)
rom = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX", "XXI"]
cap = lambda s: s[:1].upper() + s[1:]
sortie = []
for qid, e in ent.items():
    titre = lab(e); imgs = val(e, "P18")
    if not titre or not imgs: continue
    an = None
    for t in val(e, "P571"):
        m = re.match(r"[+-]?(\d{1,4})", t.get("time", "")) if isinstance(t, dict) else None
        if m: an = int(m.group(1)); break
    premier = lambda p: next((noms.get(v["id"], "") for v in val(e, p) if isinstance(v, dict) and noms.get(v.get("id"), "")), "")
    s = (an - 1) // 100 + 1 if an else 0
    sortie.append(dict(titre=cap(titre), artiste=premier("P170"), date=str(an) if an else "", style=cap(premier("P135")),
                       epoque=f"{rom[s]}ᵉ siècle" if 0 < s < len(rom) else "", musee=premier("P195"),
                       url="https://commons.wikimedia.org/wiki/Special:FilePath/" + urllib.parse.quote(imgs[0].replace(" ", "_")) + "?width=1200",
                       liens=liens.get(qid, 0), id=qid))
sortie.sort(key=lambda o: -o["liens"])
json.dump(sortie, open("wikidata.json", "w"), ensure_ascii=False, indent=0)
print(len(sortie), "tableaux")
