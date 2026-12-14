# tableaux.json = base (images livrées avec l'app) + Wikidata (images téléchargées au besoin), sans doublons
import json, re, unicodedata
def norm(s):
    s = unicodedata.normalize("NFD", s.lower()); s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    s = re.sub(r"\b(le|la|les|l|un|une|des|de|du|the|a)\b", " ", re.sub(r"[^a-z0-9 ]", " ", s))
    return " ".join(s.split())
nom = lambda a: norm(a).split()[-1] if norm(a) else ""
base = json.load(open("base.json"))
wd = json.load(open("wikidata.json"))
vus = {(norm(o["titre"]), nom(o["artiste"])) for o in base}
titres = {norm(o["titre"]) for o in base}
sortie = list(base)
for o in wd:
    k = (norm(o["titre"]), nom(o["artiste"]))
    if k in vus or (k[0] in titres and len(k[0]) > 8): continue
    if not o["artiste"] or o["artiste"].lower() in ("anonyme", "inconnu"): o["artiste"] = o["artiste"] or "Artiste inconnu"
    vus.add(k)
    sortie.append({c: o[c] for c in ("titre", "artiste", "date", "style", "epoque", "musee", "url", "id")})
json.dump(sortie, open("tableaux.json", "w"), ensure_ascii=False, indent=0)
print(len(base), "livrés +", len(sortie) - len(base), "Wikidata =", len(sortie))
