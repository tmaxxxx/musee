# Tableau

Un widget de bureau pour macOS, en verre **Liquid Glass** : chaque jour, un tableau célèbre, avec le titre, l'artiste, la date, le style et l'époque. Sobre et discret, posé sur le bureau sous vos fenêtres.

*A Liquid Glass desktop widget for macOS: one famous painting a day, with its title, artist, date, style and century (in French).*

<img src="apercu.png" width="280" alt="Le widget Tableau sur le bureau">

## Ce qu'il fait

- **Un tableau par jour**, parmi **1 445 chefs-d'œuvre** (de Van Eyck à Mondrian) : environ 4 ans sans revoir le même.
- En dessous : **titre**, **artiste · date**, **style · siècle**. Survolez pour voir le musée.
- **Clic** : le tableau en grand dans Aperçu.
- **Glisser** : on le place où on veut ; il garde sa place.
- **Clic droit** : tableau précédent / suivant / du jour, remettre en haut à gauche, ouvrir au démarrage, quitter.
- 66 tableaux sont livrés avec l'app et marchent hors ligne ; les autres sont téléchargés le jour où ils s'affichent (et celui du lendemain à l'avance), puis gardés en cache.

## Installer

Il faut **macOS 26 (Tahoe)** ou plus récent, et les outils de développement d'Apple (gratuits).

1. Ouvrez le **Terminal** et installez les outils d'Apple si ce n'est pas déjà fait :
   ```sh
   xcode-select --install
   ```
2. Téléchargez le projet et construisez l'app :
   ```sh
   git clone https://github.com/tmaxxxx/tableau.git
   cd tableau
   ./construire.sh
   ```
   L'app est copiée dans **/Applications**. Lancez **Tableau** (Spotlight ou dossier Applications).
3. Pour qu'il s'ouvre à chaque démarrage : clic droit sur le widget → **Ouvrir au démarrage**.

Pour le désinstaller : clic droit → Quitter, puis supprimez `/Applications/Tableau.app` (et, si vous voulez, le cache `~/Library/Application Support/Tableau`).

## Comment c'est fait

- `main.swift` : toute l'app (SwiftUI, `glassEffect` de macOS 26). Une fenêtre sans bord au niveau du bureau, pas un widget WidgetKit (qui demanderait un compte développeur Apple pour être signé).
- `tableaux.json` : le catalogue final, utilisé par l'app.
- Pour le refaire :
  - `catalogue.py` + `telecharger.py` → les 66 tableaux de base (`base.json` + `images/`), images via l'API Wikipédia ;
  - `q2.rq` (requête Wikidata → `q2.csv`) + `wikidata.py` → `wikidata.json` : les tableaux présents sur au moins 10 Wikipédias, avec les détails en français ;
  - `fusion.py` → `tableaux.json` (base + Wikidata, sans doublons).

Le tableau du jour ne dépend que de la date : tout le monde voit le même tableau le même jour.

## Crédits

Les reproductions viennent de **Wikipédia** et **Wikimedia Commons**, et les informations de **Wikidata**. Les œuvres sont dans le domaine public. Le code est sous licence MIT.
