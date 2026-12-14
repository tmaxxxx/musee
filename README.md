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

Il faut un Mac sous **macOS 26 (Tahoe)** ou plus récent.

### Le plus simple : une ligne à copier-coller

1. Ouvrez l'app **Terminal** (⌘ Espace, tapez « Terminal », Entrée).
2. Collez cette ligne puis appuyez sur **Entrée** :

```sh
curl -fsSL https://raw.githubusercontent.com/tmaxxxx/tableau/main/installer.sh | zsh
```

C'est tout : le widget apparaît en haut à gauche du bureau et s'ouvrira à chaque démarrage du Mac.

### Ou en téléchargeant l'app

1. Téléchargez **[Tableau.zip](https://github.com/tmaxxxx/tableau/releases/latest/download/Tableau.zip)** et ouvrez-le.
2. Glissez **Tableau** dans le dossier **Applications**, puis ouvrez-le.
3. La première fois, macOS dit qu'il ne peut pas vérifier l'app (elle n'est pas signée par Apple) : allez dans **Réglages Système → Confidentialité et sécurité**, tout en bas cliquez **Ouvrir quand même**.
4. Pour qu'il s'ouvre à chaque démarrage : clic droit sur le widget → **Ouvrir au démarrage**.

### Désinstaller

Clic droit sur le widget → **Quitter**, puis mettez **Tableau** (dossier Applications) à la corbeille.

### Pour les développeurs

```sh
git clone https://github.com/tmaxxxx/tableau.git && cd tableau && ./construire.sh
```
(il faut les outils d'Apple : `xcode-select --install`)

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
