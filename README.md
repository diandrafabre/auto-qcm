# QCM papier corrigé automatiquement avec Auto Multiple Choice

Un modèle de QCM et un script pour créer, imprimer et corriger automatiquement des QCM papier avec [Auto Multiple Choice](https://www.auto-multiple-choice.net) (AMC), entièrement en ligne de commande.

- **Avant l'épreuve** : génération des copies (questions et réponses mélangées, en plusieurs versions) et des corrigés.
- **Après l'épreuve** : lecture des copies scannées, calcul des notes, copies annotées.

```bash
./amc.sh prepare qcm_modele.tex --copies 30 --versions 3   # avant l'épreuve
./amc.sh correct qcm_modele.tex scans.pdf                  # après l'épreuve
```

---

## Sommaire

1. [Contenu](#contenu)
2. [Installation](#installation)
3. [Démarrage rapide](#démarrage-rapide)
4. [Écrire son QCM](#écrire-son-qcm)
5. [Préparer l'épreuve](#préparer-lépreuve)
6. [Imprimer](#imprimer)
7. [Corriger](#corriger)
8. [Barème](#barème)
9. [Versions](#versions)
10. [Le dossier `work/`](#le-dossier-work)
11. [Dépannage](#dépannage)
12. [Fonctionnement interne](#fonctionnement-interne)

---

## Contenu

| Fichier | Rôle |
|---|---|
| `qcm_modele.tex` | Modèle de sujet : 4 questions d'exemple, barème, consignes et mise en page. À copier et adapter. |
| `amc.sh` | Script bash qui enchaîne les commandes AMC pour préparer et corriger. |
| `README.md` | Ce fichier. |
| `.gitignore` | Exclut les dossiers de travail (`work/`) du dépôt. |

Le modèle contient 4 questions d'exemple, dont une à deux bonnes réponses :

| Identifiant | Question | Bonne(s) réponse(s) |
|---|---|---|
| `capitale` | Quelle est la capitale de la France ? | Paris |
| `addition` | Combien font 2 + 2 ? | 4 |
| `pairs` | Parmi ces nombres, lesquels sont pairs ? | 2 **et** 8 |
| `ocean` | Quel est le plus grand océan du monde ? | Pacifique |

---

## Installation

AMC fonctionne sous **Linux** et **macOS** ; le script `amc.sh` a été testé sous Linux. Sous **Windows**, il faut passer par WSL : lancez `wsl --install`, puis suivez les instructions Linux dans le terminal Ubuntu.

### Ubuntu / Debian et dérivées

```bash
sudo apt update
sudo apt install auto-multiple-choice texlive-latex-extra texlive-fonts-recommended lmodern
```

`auto-multiple-choice` installe aussi LaTeX. Les trois autres paquets fournissent ce dont le modèle a besoin.

Vérification (les deux commandes doivent afficher un chemin) :

```bash
which auto-multiple-choice
kpsewhich automultiplechoice.sty
```

Puis, dans le dossier du dépôt :

```bash
chmod +x amc.sh
```

### macOS

Installez AMC en suivant les instructions du site officiel : <https://www.auto-multiple-choice.net>. Le script utilise des options des versions GNU de `realpath` (`-m`) et de `sed`, que les outils fournis avec macOS n'ont pas. Installez les versions GNU (par exemple `brew install coreutils gnu-sed`) et placez-les en tête du `PATH`, ou utilisez l'interface graphique d'AMC.

### Versions testées

AMC 1.6.0 sous Ubuntu 24.04 et Ubuntu 22.04. AMC 1.7.0 utilise la même syntaxe.

---

## Démarrage rapide

```bash
# 1. Créer son sujet à partir du modèle
cp qcm_modele.tex mon_qcm.tex
#    ... puis modifier le titre, les questions et les consignes

# 2. Générer les copies
./amc.sh prepare mon_qcm.tex --copies 30 --versions 3

# 3. Vérifier work/subject.pdf et work/answers-versions/, puis imprimer
#    work/subject.pdf en recto-verso

# 4. Après l'épreuve : scanner les copies (PDF, 300 dpi), puis
./amc.sh correct mon_qcm.tex scans.pdf

# 5. Notes dans work/marks.csv, copies annotées dans work/annotated/
```

---

## Écrire son QCM

### Réglages en haut du fichier

```latex
\providecommand{\nbcopies}{10}       % nombre de copies par défaut
\providecommand{\nbversions}{2}      % nombre de versions par défaut (0 à 26)
\newcommand{\examtitle}{Titre de l'épreuve}
\newcommand{\examdate}{}             % par exemple : 1er décembre 2026
```

Les options `--copies` et `--versions` de `amc.sh` sont prioritaires sur `\nbcopies` et `\nbversions`.

### Une question

```latex
\element{general}{
\begin{questionmult}{capitale}
  Quelle est la capitale de la France ?
  \begin{reponses}
    \bonne{Paris}
    \mauvaise{Lyon}
    \mauvaise{Marseille}
    \mauvaise{Bordeaux}
  \end{reponses}
\end{questionmult}
}
```

| Élément | Rôle |
|---|---|
| `\element{general}{…}` | Range la question dans le bloc `general`. |
| `questionmult` | Question à réponses multiples. Toutes les questions du modèle sont déclarées ainsi, même celles qui n'ont qu'une bonne réponse, pour que la forme de la question ne révèle pas le nombre de bonnes réponses. |
| `{capitale}` | **Identifiant unique** de la question. Il nomme la colonne de la question dans le tableau des notes. |
| `\bonne{…}` | Une bonne réponse. **Au moins une par question** (voir [Barème](#barème)). Il peut y en avoir plusieurs. |
| `\mauvaise{…}` | Une mauvaise réponse. |

- L'ordre des réponses dans le fichier n'a pas d'importance : elles sont mélangées sur chaque copie.
- AMC ajoute automatiquement une dernière case, *Aucune de ces réponses n'est correcte*, à chaque question (option `completemulti`).
- Le texte est du LaTeX : `\emph{…}` pour l'italique, `\textbf{…}` pour le gras, `\texttt{…}` pour du code, `$…$` pour les formules. Les caractères `# $ % & _ { }` doivent être précédés d'une barre oblique inverse (`\%`, `\&`…). Pour `<` et `>` hors formules, utilisez `\textless` et `\textgreater`.

### Une question à plusieurs bonnes réponses

Il suffit de mettre plusieurs `\bonne{…}` :

```latex
\element{general}{
\begin{questionmult}{pairs}
  Parmi ces nombres, lesquels sont pairs ?
  \begin{reponses}
    \bonne{2}
    \bonne{8}
    \mauvaise{3}
    \mauvaise{7}
  \end{reponses}
\end{questionmult}
}
```

### Plusieurs blocs dans un ordre fixe

Les questions d'un même bloc sont mélangées entre elles, mais les blocs restent dans l'ordre où ils sont insérés. Pour faire plusieurs parties :

1. Rangez les questions dans des blocs différents : `\element{partie1}{…}`, `\element{partie2}{…}`.
2. Dans le corps du document (dans `\onecopy{…}{…}`), remplacez les trois lignes du bloc `general` par :

```latex
\begin{center}\textbf{Partie 1}\end{center}
\cleargroup{partie1copie}\copygroup{partie1}{partie1copie}
\shufflegroup{partie1copie}
\insertgroup{partie1copie}

\begin{center}\textbf{Partie 2}\end{center}
\cleargroup{partie2copie}\copygroup{partie2}{partie2copie}
\shufflegroup{partie2copie}
\insertgroup{partie2copie}
```

- La ligne `\cleargroup… \copygroup…` est **nécessaire** : `\shufflegroup` mélange l'ordre laissé par la copie précédente. Sans une copie fraîche du bloc à chaque copie, deux copies de la même version ne seraient pas identiques.
- Pour ne pas mélanger les questions d'un bloc, supprimez sa ligne `\shufflegroup{…}`.

### Langue

Le modèle est en français : l'option `francais` du paquet `automultiplechoice` met en français les textes ajoutés par AMC (« Aucune de ces réponses n'est correcte », « Question 1 »…). Pour un QCM en anglais, retirez l'option `francais` et traduisez l'en-tête et les consignes.

Le corps du document utilise `\onecopy`, l'équivalent anglais de `\exemplaire`. Ne le remplacez pas par `\exemplaire`, qui impose le français quelles que soient les options.

### Ce qu'il ne faut pas modifier

- Le bloc **Versions** (`\startversion` et ce qui l'entoure) et l'appel `\startversion` au début de chaque copie : c'est ce qui applique les versions.
- **`\AMCcleardoublepage`** à la fin de chaque copie : il garantit un nombre pair de pages pour l'impression recto-verso. Ne le retirez que si vous imprimez en recto seul.

---

## Préparer l'épreuve

```bash
./amc.sh prepare mon_qcm.tex [--copies N] [--versions K]
```

| Option | Rôle | Défaut |
|---|---|---|
| `--copies N`, `-c N` | Nombre de copies | `\nbcopies` dans le `.tex` |
| `--versions K`, `-v K` | Nombre de versions (0 à 26). `0` = toutes les copies différentes | `\nbversions` dans le `.tex` |

Le script ne modifie pas le `.tex` : il écrit un petit fichier `work/source.tex` qui fixe ces deux valeurs, puis charge le sujet.

### Ce qui est produit

| Fichier | Contenu |
|---|---|
| `work/subject.pdf` | **Toutes les copies, à imprimer en recto-verso.** |
| `work/print/copy-0001.pdf`… | Les mêmes copies, une par fichier. |
| `work/answers.pdf` | Le corrigé de la copie 1. |
| `work/answers-versions/version-A.pdf`… | Un corrigé par version (si `--versions` > 0). |
| `work/versions.csv` | La version de chaque numéro de copie (si `--versions` > 0). |
| `work/data/` | **La base AMC indispensable à la correction** : position des cases sur chaque page, ordre des réponses de chaque copie, barème. |
| `work/prepare.log` | Journal de compilation, à consulter en cas d'erreur. |

> ⚠️ **Ne relancez jamais `prepare` entre l'impression et la correction** : les copies ne correspondraient plus aux scans. Relancez-le à chaque modification du `.tex`, **avant** d'imprimer.

---

## Imprimer

Imprimez `work/subject.pdf`, ou les fichiers de `work/print/` si vous préférez un travail d'impression par copie.

| Réglage | Valeur |
|---|---|
| Taille | **Taille réelle / 100 %**, pas « Ajuster à la page » |
| Recto-verso | Oui, **reliure bord long** |
| Couleur | Noir et blanc suffit |

- **Imprimez d'abord une copie de test** (`work/print/copy-0001.pdf`) pour vérifier le sens du verso.
- **Imprimer copie par copie** (`work/print/`) limite les dégâts d'un bourrage : il ne touche qu'une copie au lieu de décaler toutes les suivantes.
- **Agrafez chaque copie** à la sortie de l'imprimante.

Chaque copie a un nombre pair de pages (une page blanche est ajoutée si besoin) : la copie suivante commence toujours sur une nouvelle feuille.

Les carrés noirs et blancs en haut de chaque page codent le **numéro de copie et de page** (la même information que le texte `+1/2/59+` à côté : copie 1, page 2, contrôle 59). Les ronds noirs dans les coins servent à redresser l'image au scan. Ces repères ne contiennent **aucune information sur les bonnes réponses**, qui ne sont stockées que dans `work/data/`.

---

## Corriger

### 1. Scanner

Scannez toutes les copies en **PDF, 300 dpi**, en noir et blanc ou en niveaux de gris. Un copieur avec chargeur automatique suffit. L'ordre des feuilles, leur sens et le nombre de fichiers n'ont pas d'importance : AMC reconnaît chaque page grâce à son code.

### 2. Lancer la correction

```bash
./amc.sh correct mon_qcm.tex scans.pdf
./amc.sh correct mon_qcm.tex scans1.pdf scans2.pdf   # plusieurs fichiers
```

Lancez-la depuis le dossier qui contient le `work/` créé par `prepare` (ou avec la même variable `WORK`, voir [plus bas](#le-dossier-work)).

### 3. Résultats

| Fichier | Contenu |
|---|---|
| `work/marks.csv` | Une ligne par copie : numéro de copie (`Exam`), note (`Mark`), puis le score de chaque question, une colonne par identifiant. |
| `work/annotated/copy-0001.pdf`… | Chaque copie scannée et annotée : note en haut, cases cochées entourées, bonnes réponses indiquées, score par question dans la marge. |
| `work/correct.log` | Journal de la correction. |

Les nombres du CSV utilisent la **virgule décimale** (`17,5`).

### 4. Associer les copies aux étudiants

Le modèle demande aux étudiants d'écrire leur nom à la main, et AMC ne lit pas l'écriture manuscrite. Dans `marks.csv`, la colonne `Name` contient donc `?`. Pour faire le lien, ouvrez les copies annotées de `work/annotated/`, où le nom est visible, et reportez les noms dans le tableur.

### Réglages de la correction

En variables d'environnement, devant la commande :

| Variable | Rôle | Défaut |
|---|---|---|
| `NOTE_MAX` | Note maximale | `20` |
| `GRAIN` | Pas d'arrondi des notes | `0.25` |
| `THRESHOLD` | Taux de noircissement au-delà duquel une case est considérée comme cochée | `0.15` (défaut d'AMC) |
| `WORK` | Dossier de travail | `./work` |

```bash
NOTE_MAX=10 GRAIN=0.5 ./amc.sh correct mon_qcm.tex scans.pdf
```

- Augmentez `THRESHOLD` (par exemple `0.2`) si des traces de correcteur blanc ou des marques légères sont lues comme des cases cochées.
- Diminuez-le si des cases cochées légèrement ne sont pas détectées.

La correction peut être relancée autant de fois que nécessaire : elle ne modifie pas ce qu'a produit `prepare`.

---

## Barème

Chaque question vaut **1 point** :

```
score = (bonnes cases cochées / nombre de bonnes réponses)
      − (mauvaises cases cochées / nombre de mauvaises réponses)
plancher à 0 par question
```

Exemples, pour une question à 1 bonne réponse et 3 mauvaises :

| Cases cochées | Score |
|---|---|
| La bonne réponse seule | 1 |
| La bonne réponse + 1 mauvaise | 0,67 |
| La bonne réponse + les 3 mauvaises | 0 |
| Seulement des mauvaises réponses | 0 (plancher) |
| Aucune case | 0 |
| *Aucune de ces réponses* + une autre case (incohérent) | 0 |

Pour une question à 2 bonnes réponses et 2 mauvaises (comme `pairs`) :

| Cases cochées | Score |
|---|---|
| Les 2 bonnes réponses | 1 |
| 1 seule des 2 bonnes réponses | 0,5 |
| Les 2 bonnes réponses + 1 mauvaise | 0,5 |

La note finale est la somme des points, ramenée sur `NOTE_MAX` (20 par défaut) et arrondie au `GRAIN` (0,25 par défaut).

Le barème est défini dans le `.tex` par :

```latex
\scoringDefaultM{formula=NBC/NB-NMC/NM,p=0,v=0,e=0}
```

| Variable | Sens |
|---|---|
| `NB` / `NM` | Nombre de bonnes / mauvaises réponses de la question |
| `NBC` / `NMC` | Nombre de bonnes / mauvaises réponses cochées |
| `p` | Plancher (score minimal) d'une question |
| `v` | Score d'une question sans aucune case cochée |
| `e` | Score d'une réponse incohérente |

> ⚠️ Avec ce barème, **chaque question doit avoir au moins une `\bonne{…}`**. Sinon `NB` vaut 0 et la formule divise par zéro.

Pour un barème **tout ou rien** (1 point si la question est parfaitement juste, 0 sinon), remplacez la ligne par :

```latex
\scoringDefaultM{mz=1}
```

---

## Versions

Avec `--versions K`, la copie numéro *n* reçoit la version ((*n* − 1) mod *K*) : avec 3 versions, les copies 1, 4, 7… sont la version A, les copies 2, 5, 8… la version B, les copies 3, 6, 9… la version C. La lettre est imprimée en haut de chaque copie.

- Deux copies de la même version sont **identiques** : même ordre des questions et des réponses.
- Chaque copie garde **son propre numéro**, qu'AMC lit au scan. La correction se fait copie par copie, quelle que soit la version.
- `work/answers-versions/` contient un corrigé par version, et `work/versions.csv` la version de chaque copie.
- Avec `--versions 0`, toutes les copies sont mélangées différemment, sans lettre de version.

Le mélange est **reproductible** : il dépend de la graine `\AMCrandomseed{…}` du `.tex` et, avec les versions, de graines calculées à partir du numéro de version. Le même `.tex` avec les mêmes options donne toujours les mêmes copies. Changez la graine pour obtenir un autre mélange.

---

## Le dossier `work/`

Tout ce que produit le script est dans `work/`, ou dans le dossier donné par la variable `WORK`.

- **`work/` n'est pas versionné** (voir `.gitignore`) : il est volumineux, il contient les réponses de chaque copie, et il se régénère avec `prepare`.
- **Entre l'impression et la correction, `work/` est indispensable** : sans `work/data/`, les scans ne peuvent pas être lus. Sauvegardez-le dès que les copies sont imprimées.
- Pour corriger sur un autre ordinateur, copiez-y `work/` en entier avec `amc.sh` et le `.tex`, et ne relancez pas `prepare`.
- Pour plusieurs épreuves dans le même dépôt, utilisez un dossier par épreuve :

```bash
WORK=work-groupeA ./amc.sh prepare mon_qcm.tex -c 30 -v 3
WORK=work-groupeA ./amc.sh correct mon_qcm.tex scans-groupeA.pdf
```

---

## Dépannage

### `LaTeX error, see work/prepare.log`

Erreur dans le `.tex` : accolade manquante, commande inconnue, caractère spécial non protégé (`%`, `&`, `_`, `#`…). Cherchez la première ligne qui commence par `!` dans `work/prepare.log` : elle donne l'erreur et le numéro de ligne.

### L'installation échoue sur `tex-common` : `fmtutil failed`

```
fmtutil failed. Output has been stored in /tmp/fmtutil.XXXXXXXX
dpkg: erreur de traitement du paquet tex-common (--configure)
```

Lisez le journal indiqué (il appartient à root) :

```bash
sudo grep -iE 'error|fatal|^!|failed' /tmp/fmtutil.XXXXXXXX | head -30
```

- **`zlib library version does not match`** : un dépôt externe (PPA) a remplacé la zlib du système par une autre version, et LuaTeX refuse de démarrer. AMC n'utilise pas LuaTeX mais `pdflatex`. Le plus sûr est de désactiver les formats LuaTeX, sans toucher à la zlib, dont dépendent d'autres logiciels :

  ```bash
  for f in luatex/luatex luahbtex/luahbtex dvilualatex/luatex dviluatex/luatex lualatex-dev/luahbtex dvilualatex-dev/luatex lualatex/luahbtex; do sudo fmtutil-sys --disablefmt $f; done
  sudo dpkg --configure -a
  ```

  `lualatex` ne fonctionnera plus sur cette machine (il plantait déjà). Pour revenir en arrière, remplacez `--disablefmt` par `--enablefmt`.

- **Autres causes possibles** : disque plein (`df -h / /tmp`), ou autre installation de LaTeX en conflit (`which -a pdflatex`, `ls /usr/local/texlive`).

### `Scan analysis failed`

Voir `work/correct.log`. Causes fréquentes : résolution trop basse (moins de 200 dpi), pages coupées (repères des coins absents), ou `prepare` relancé après l'impression.

### Des cases cochées ne sont pas détectées, ou des cases vides sont lues comme cochées

Ajustez `THRESHOLD` (voir [Réglages de la correction](#réglages-de-la-correction)), relancez `correct` et vérifiez sur les copies annotées.

### Une page manque ou un code est illisible

AMC le signale dans `work/correct.log`. Rescannez la page concernée, ajoutez le fichier à la commande et relancez `correct`. L'interface graphique d'AMC (commande `auto-multiple-choice`) permet aussi de contrôler la saisie page par page.

### Les textes d'AMC ne sont pas dans la bonne langue

Vérifiez l'option `francais` du paquet `automultiplechoice`, et que le corps du document utilise `\onecopy` et non `\exemplaire`.

---

## Fonctionnement interne

**`./amc.sh prepare`**

| Étape | Commande AMC | Rôle |
|---|---|---|
| 1/5 | `prepare --mode s` | Compile le sujet (`subject.pdf`), le corrigé (`answers.pdf`) et le fichier de mise en page (`calage.xy`). |
| 2/5 | `prepare --mode b` | Extrait le barème vers `work/data/scoring.sqlite`. |
| 3/5 | `meptex` | Enregistre la position des repères et des cases de chaque page dans `work/data/layout.sqlite`. |
| 4/5 | `imprime --methode file` | Découpe le sujet en un PDF par copie. |
| 5/5 | `prepare --mode k`, puis `imprime` | Si versions : corrigés individuels, dont une copie par version est gardée. |

**`./amc.sh correct`**

| Étape | Commande AMC | Rôle |
|---|---|---|
| 1/5 | `getimages` | Extrait les pages des PDF scannés. |
| 2/5 | `analyse` | Repère chaque page, lit son code et mesure le noircissement des cases. |
| 3/5 | `note` | Applique le barème (`THRESHOLD`, `NOTE_MAX`, `GRAIN`). |
| 4/5 | `export --module CSV` | Écrit `marks.csv`. |
| 5/5 | `annotate` | Produit les copies annotées. |

**Versions** : au début de chaque copie, `\startversion` calcule la version à partir du numéro de copie (`\AMCStudentNumber`) et réinitialise le générateur aléatoire d'AMC avec une graine propre à cette version. Chaque bloc est recopié depuis la banque de questions (`\copygroup`) avant d'être mélangé, pour que le mélange parte toujours du même ordre.

**Test de bout en bout** réalisé avec le modèle, 10 copies en 2 versions, sur des scans simulés :

| Copie | Cases cochées | Note |
|---|---|---|
| 1 | Toutes les bonnes réponses | 20 |
| 2 | Tout juste, sauf une seule des deux bonnes réponses à `pairs` | 17,5 |
| 3 | Tout juste, plus une mauvaise réponse à `pairs` | 17,5 |

Les copies 1 et 3 (version A) sont identiques ; les copies 1 et 2 (versions A et B) sont différentes.
