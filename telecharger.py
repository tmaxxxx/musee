# Télécharge l'image de chaque tableau (Wikipédia) et écrit tableaux.json
import json, os, re, time, urllib.parse, urllib.request, urllib.error
from catalogue import T
UA = {"User-Agent": "PaintingWidget/1.0 (personal desktop widget)"}
def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30).read()
sortie, manquants = [], []
for i, (titre, artiste, date, style, epoque, musee, wiki) in enumerate(T):
    nom = f"{i:03d}.jpg"; chemin = "images/" + nom
    for essai in range(5):
        if os.path.exists(chemin): break
        q = urllib.parse.urlencode({"action": "query", "titles": wiki, "prop": "pageimages", "pithumbsize": 1200, "redirects": 1, "format": "json"})
        try:
            pages = json.loads(get("https://en.wikipedia.org/w/api.php?" + q))["query"]["pages"]
            src = next(iter(pages.values())).get("thumbnail", {}).get("source")
            if not src: raise Exception("pas d'image")
            time.sleep(2)
            open(chemin, "wb").write(get(src)); time.sleep(3)
        except urllib.error.HTTPError as e:
            if e.code == 429 and essai < 4: time.sleep(30 * (essai + 1)); continue
            manquants.append((wiki, str(e))); break
        except Exception as e:
            manquants.append((wiki, str(e))); break
    if not os.path.exists(chemin): continue
    sortie.append(dict(titre=titre, artiste=artiste, date=date, style=style, epoque=epoque, musee=musee, image=nom))
json.dump(sortie, open("base.json", "w"), ensure_ascii=False, indent=1)
print(len(sortie), "tableaux ;", "manquants :", manquants)
