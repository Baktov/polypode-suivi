# Polypode Suivi

*English version: [README.en.md](README.en.md)*

Fenêtre **« Suivi de l'équipe »** pour [Polypode](https://github.com/Baktov/polypode), sous forme
d'addon séparé (chargé ou non depuis la liste des AddOns de WoW, par personnage) : pour chaque
membre de l'équipe sélectionnée, les informations du « Résumé de l'extension » qui comptent
pour faire avancer toute l'équipe.

Nécessite **Polypode 0.51.0** ou plus récent.

> **Langues** : français, anglais, allemand, espagnol, italien et portugais du Brésil, selon la
> langue choisie dans Polypode (option « Langue / Language »). Les traductions ont été faites avec
> l'aide de Claude, l'IA d'Anthropic : les retours de joueurs dont c'est la langue maternelle sont
> les bienvenus ([issue GitHub](https://github.com/Baktov/polypode-suivi/issues)).

---

## Installation

1. Installer d'abord **Polypode** (dépendance obligatoire).
2. Placer le dossier `Polypode_Suivi` dans `World of Warcraft/_retail_/Interface/AddOns/`
   (et, pour **WoW Forever**, dans `World of Warcraft/_forever_/Interface/AddOns/`, par
   exemple par une jonction `mklink /J`).
3. Cocher « Polypode Suivi » dans la liste des AddOns, **sur chaque personnage** dont vous
   voulez voir les informations : chacun envoie les siennes.

---

## Utilisation

Le bouton **Suivi** (barre de titre de la fenêtre Polypode, ou colonne des modules de la barre
flottante ; **clic droit** : petite fenêtre des options du suivi, avec un bouton **Toutes les
options** — Polypode 0.57 ; sinon le panneau d'options) ou `/poly suivi` ouvre une fenêtre
présentée comme un **tableau sans trait** : une ligne d'en-tête (Personnage, Coffre, Runes, icônes
des écus, icône du catalyseur, Campagne, Traques, Gouffres, Donjons, Raids), puis une ligne par
membre de l'équipe sélectionnée (leader en
tête), aux colonnes alignées verticalement (à droite, à la largeur de leur plus long contenu ; le
nom prend la place restante et se tronque si la fenêtre est étroite ; une colonne vide chez tous
est masquée ; au survol, chaque en-tête indique ce que compte sa colonne — grande chambre
forte, nom de l'écu, catalyseur...).

**Tri** : un clic sur un en-tête trie le tableau par cette colonne (du plus grand au plus petit ;
« Personnage » : par nom, de A à Z), un second clic inverse l'ordre ; une flèche marque la colonne
triée, les personnages sans valeur restent en bas. Le tri est gardé par personnage ; sans tri
choisi, le leader est en tête.

**Par compte** : la case à droite du titre « Personnage » range les personnages sous un en-tête par
compte WoW (ceux que vous avez nommés dans Polypode : Alt + clic sur un personnage) ; un clic sur un
en-tête replie ou déplie le compte, le tri vaut dans chaque compte. Demande Polypode 2.43.

Les colonnes :

- une **enveloppe** à gauche du nom si le personnage a du **courrier non lu**, ou un courrier qui
  expire dans moins de 3 jours ;
- nom en couleur de classe ;
- **Coffre** n/9 : cases débloquées de la grande chambre forte ;
- **Runes** n (en vert) : points de runes de pouvoir à dépenser, s'il y en a ;
- les **écus** d'amélioration d'objet (icône et quantité), de l'aventurier à gauche au mythique à droite ;
- les **charges du catalyseur** disponibles (monnaie de la saison : flux de mana de Chancrevenin
  en saison 2 de Midnight, 0 en gris) ;
- **Campagne** faits/total : chapitres terminés de la campagne la plus récente (« La malédiction
  d'Ula'tek » en 12.1 ; vert si terminée, gris si pas commencée) ;
- ce qui a été fait **cette semaine** : nombre de traques, gouffres, donjons et raids (en gris
  si zéro ; raids = boss tués).

Au survol d'un personnage, l'infobulle détaille :

- **Grande chambre forte** : progrès de chaque case (raids, donjons, monde), en vert une fois
  atteinte ;
- **Amélioration d'objet** : chaque écu ;
- **Ressources** possédées (marne de Lumière du Vide, bons communautaires, sous-pièce, éclats
  de Dundun, fragments de clé de coffre, honneur, conquête...) ;
- **Renommées** débloquées de l'extension (masquables, voir Options) ;
- **Runes de pouvoir** : points à dépenser, et si une rune est achetable ;
- **Campagnes (chapitres)** : avancement des campagnes de l'extension en cours, « patch – nom :
  faits/total » (ex. « 12.1 – La malédiction d'Ula'tek : 1/6 »), et, pour une campagne bloquée, ce
  qu'il faut faire pour la reprendre (texte du jeu, en gris). Avec l'option « Campagnes des
  extensions précédentes », suivent les extensions précédentes (de Mists of Pandaria à The War
  Within, de la plus récente à la plus ancienne) : campagnes commencées mais pas finies, et nombre
  de campagnes terminées par extension. Les campagnes à variantes (Alliance / Horde, congrégations
  de Shadowlands, domaines de classe de Legion) n'occupent qu'une ligne : celle du personnage ;
- la date des informations d'un autre personnage ;
- **Cette semaine** : traques faites par difficulté (Normal, Difficile, Cauchemar, sur 4), gouffres
  par palier, donjons héroïques / mythiques / mythiques+ avec le niveau des clés, boss de raid par
  difficulté (LFR, normal, héroïque, mythique). Remis à zéro à la réinitialisation hebdomadaire. Les
  donjons **normaux** et **avec suivants** ne sont suivis par aucune API de WoW (ils ne comptent
  pas pour la chambre forte) : Polypode Suivi les compte **à l'entrée** dans le donjon (marqués *),
  sans recompter un retour dans le même donjon dans les 2 heures (reload, déconnexion) ; un donjon
  abandonné compte donc aussi ;
- **Courrier** : « Courrier non lu », puis, d'après la dernière visite du personnage à la boîte aux
  lettres, le nombre de courriers non lus / total et l'**expiration la plus proche** (en rouge à
  moins de 3 jours). WoW ne donne ces détails que boîte aux lettres ouverte : ils sont relevés à
  chaque visite et gardés, datés (comme le fait Altoholic) ;
- **Exploration** (en bas) : nom des **gouffres**, **donjons** et **raids** où le personnage est
  entré cette semaine, avec la difficulté (donjons, raids) et le nombre d'entrées. Noté **à
  l'entrée** dans l'instance (un retour dans la même instance dans les 2 heures n'est pas
  recompté ; une instance abandonnée compte aussi), remis à zéro à la réinitialisation
  hebdomadaire.

La liste défile ; la fenêtre se **redimensionne** par la poignée du coin bas-droit (taille
gardée par personnage ; **double-clic** sur sa barre de titre : retour à la taille par défaut) ; Échap ferme la fenêtre ; elle suit l'équipe sélectionnée. L'en-tête de la
liste indique la **saison en cours** (« Midnight, saison 2 », d'après le jeu), et signale en
orange « listes à mettre à jour » si les écus ou les activités repris de Plumber ne couvrent pas
cette saison (nouvelle saison ou nouvelle extension).

### Activités

Le bouton **Activités** (en haut à droite, Retail seulement) remplace le résumé par le panneau des **activités de
l'extension**, rangées comme dans Plumber : **Lune-d'Argent** (quêtes répétables, méta
hebdomadaires, donjons et étincelles de guerre proposées dans la ville, trouvées sur la carte),
Gouffres, Traque, Forces de Zul'jarra, Cour de Lune-d'Argent, Tribu amani, Harandar, La
Singularité, Duellum. Chaque activité a l'icône de son type de quête (comme dans Plumber), ou une
coche quand tous les personnages connus l'ont terminée. À droite de chaque activité, les
personnages suivis qui l'ont **faite** (vert) ou **commencée** (jaune, « … ») ; pour une série de
quêtes (bonus de renom, traque du monde), « nom n/total ». Les activités habituelles (quêtes
hebdomadaires) sont toujours listées ; les autres (quotidiennes, boss, avis de recherche...)
apparaissent dès qu'elles sont actives pour le personnage joué, ou qu'un personnage suivi les a
faites ou commencées. L'infobulle donne l'état de
chaque personnage. Sur la ligne de chaque **catégorie**, à droite et en **bleu**, les personnages
qui en ont fait **toutes les activités affichées** (au survol : activités faites par chacun,
« 3/5 »). Comme pour les campagnes, un **clic sur une catégorie** la **replie** (ne reste que
son nom, précédé de « + ») ou la déplie, et le bouton **Tout replier** / **Tout déplier**, à droite de
l'en-tête du panneau, agit sur toutes ; l'état est gardé d'une session à l'autre. Le bouton **Résumé** (à la place du bouton du panneau affiché, sur un fond bleu doux) revient à l'affichage par personnage.

Les titres sont ceux du jeu (en français). La liste des activités est reprise de Plumber, qui ne
la partage pas avec les autres addons : seules les activités reposant sur une quête sont suivies
(pas la réserve dorée, les proies tuées, l'abondance ni le plafond des récompenses), et elle est à
mettre à jour quand un patch change les activités. Les activités sont remises à zéro à la
réinitialisation hebdomadaire, et les quotidiennes chaque jour.

### Quêtes

Le bouton **Quêtes** (à gauche de **Campagnes** ; masqué quand **Tous les personnages** est cochée), ou `/poly quetes`, remplace le résumé par
**toutes les quêtes en cours** chez au moins un des personnages affichés (l'équipe sélectionnée, ou
tous les personnages avec la case **Tous les personnages** ; le personnage joué est toujours
compris), reprises de l'ancien addon Polypode Quêtes. À droite, quatre colonnes citent chacune un
ou deux personnages, les connectés d'abord, « +n » pour les autres :

- **Terminée ou à prendre** (rouge) : la quête n'est pas dans son journal ; il l'a peut-être déjà
  rendue si son Polypode Suivi ne l'a pas encore dit ;
- **En cours** (jaune) : la quête est dans son journal ;
- **Terminée** (vert) : il l'a déjà rendue (chaque Polypode Suivi le vérifie dans le jeu pour son
  personnage et l'envoie aux autres) ;
- **Inconnu** (gris) : aucun journal de ce personnage reçu (pas de Polypode, jamais vu).

Une quête reste listée **tant qu'un personnage l'a en cours**, même s'il est déconnecté : les
journaux sont gardés, et celui d'un personnage n'est mis à jour qu'à sa prochaine connexion. Les
quêtes encore à prendre chez le plus de personnages viennent en premier ; au survol, l'infobulle
donne tous les personnages de chaque colonne.

Un **clic sur une quête** l'ouvre dans le journal de quêtes (carte du monde) et ferme la fenêtre.
Seules les quêtes présentes dans **votre propre journal** peuvent s'ouvrir (limite de WoW) ; pour
les autres, un message l'indique. Les journaux sont échangés par Polypode (à la connexion et à
chaque quête acceptée, rendue ou abandonnée) : le panneau se met à jour seul (nécessite Polypode
0.58). Les expéditions, objectifs bonus et quêtes cachées ne sont pas listés.

### Campagnes

Le bouton **Campagnes** (à gauche de **Activités**, Retail seulement) remplace le résumé par la **liste de toutes les
campagnes** suivies, de Mists of Pandaria à Midnight, rangées par extension (l'extension en cours
d'abord, puis de la plus récente à la plus ancienne), « patch – nom ». À droite, trois colonnes
**Finie** (vert), **En cours** (jaune) et **Pas commencée** (rouge) citent chacune un ou deux
personnages en exemple, les **connectés d'abord**, puis « +n » pour les autres ; un personnage dont
on n'a encore reçu aucune information n'est pas cité. Sur la ligne de chaque **extension**, en **bleu** et
alignés sur la colonne « Finie », les personnages qui en ont **fini toutes les campagnes** (au survol : campagnes finies par chacun,
« 5/10 ») ; ils ne sont alors **plus cités** dans les colonnes des campagnes de cette extension (l'infobulle
de chaque campagne les montre toujours). Les campagnes qu'une partie des personnages ne peut pas faire (« Dracthyr, éveillez-vous »,
réservée aux Dracthyrs ; « Legion Remix », réservée aux personnages de Remix) restent listées mais
ne sont **pas exigées** pour terminer l'extension (leur infobulle le précise). **Au survol** d'une campagne : l'avancement de chaque personnage
(« 2/7 chapitres », « pas commencée », « inconnu »), avec la raison du blocage d'une campagne
bloquée. Un **clic sur une extension** la **replie** (ne restent que son nom, précédé de « + », et les
personnages qui l'ont finie) ou la déplie ; le bouton **Tout replier** / **Tout déplier**, à droite
de l'en-tête du panneau, agit sur toutes les extensions. Les extensions repliées le restent d'une
session à l'autre. Le bouton **Résumé** revient à l'affichage par personnage.

Le bouton **Options** (à gauche de la barre de titre) ouvre directement les options du suivi
(Options → AddOns → Polypode → Suivi). La case **Tous les personnages** (à sa droite, rappelée
dans les options)
affiche à la place **tous les personnages dont des informations ont été enregistrées**, par
ordre alphabétique, avec la date de leurs informations (« il y a 2 h », « du 24/09 à 21:10 ») ;
le titre de la fenêtre devient alors **Suivi complet**.

À droite de la case, la liste **Joués depuis** (rappelée dans les options) ne garde que les
personnages joués depuis **1 jour**, **1 semaine**, **1 mois** ou **1 an** (date de leurs dernières
informations reçues), ou **Tous** (par défaut). Elle vaut pour l'équipe comme pour **Tous les
personnages** et pour tous les panneaux ; le personnage joué est toujours affiché, et l'en-tête de la
liste indique le filtre (« joués depuis 1 semaine : 4/12 »). Le titre de la fenêtre suit la liste.

### Grille

Le bouton **Grille** (à droite du titre, à gauche de **Quêtes** / **Campagnes**, et aussi dans la barre de titre de
Polypode, à droite de la case **Solo** ; ou `/poly grille`) ouvre une fenêtre à part,
redimensionnable (double-clic sur le titre : taille par défaut), qui place **tous les personnages du roster** dans une grille, avec deux onglets.
Un personnage au **niveau maximum du jeu** (60 sur WoW Forever, 90 sur Midnight) a sa case dans un
**cadre doré** et, en style **Épique** (par défaut), un **dragon d'élite** devant son nom et une
**lueur dorée** (style **Sobre** : cadre seul, dans les options) ; son infobulle porte « Niveau
maximum atteint ». Au survol d'une case : compte, niveau,
niveau d'objet, classe, race, métiers et équipe de chaque personnage. Molette : défilement ;
Maj + molette : défilement horizontal si la grille est plus large que la fenêtre. Avec
l'**interface manette** de Blizzard (WoW Forever), sans molette ni Maj, deux boutons
apparaissent sous la grille quand elle déborde, pour la faire défiler vers la gauche ou la
droite d'une demi-largeur ; à la souris, rien ne change.

- **Comptes** : une colonne par **compte WoW** (nommé dans Polypode ; nombre et ordre des colonnes
  dans les options, colonne **Autres** pour les personnages sans compte ou d'un compte sans
  colonne ; un compte sans personnage affiché n'a pas de colonne). Trois blocs **repliables**
  (clic sur leur titre, avec leur nombre) : **Solo**, où chaque compte liste ses personnages hors
  équipe du plus haut au plus bas niveau, puis niveau d'objet ; **Multi 2/3** et **Multi 4/5/+**, une ligne par
  **équipe** de Polypode (2 personnages et plus ; un personnage membre de plusieurs équipes est
  placé dans la plus grande), son nom à gauche. Chaque case : les **icônes des deux métiers**
  (masquables dans les options ; nom au survol), le nom en couleur de classe sur un fond teinté
  de la classe, et à droite le **niveau** — ou le **niveau d'objet en doré** au niveau maximum.
  L'en-tête de chaque compte affiche **« n/total »** : ses personnages affichés au niveau maximum
  (doré s'il y en a), détail au survol. Les personnages seuls de **niveau 10 ou moins** sont masqués
  (leur nombre est indiqué dans le titre du bloc Solo) : cocher **Bas niveaux** (en haut à
  droite) pour les voir ; ceux d'une équipe sont toujours affichés.
- **Matrice** : les **races** en lignes (icône et nom), groupées par faction (**Alliance**,
  **Neutre**, **Horde**, puis **Autres** : races inconnues de la table, « Race inconnue »), avec un
  liseré de la couleur de la faction ; les **classes** en colonnes (icônes, nom au survol),
  groupées par **armure** (Tissu, Cuir, Maille, Plaque : une case d'en-tête par armure). Une case
  occupée montre le personnage le plus haut, teintée de la couleur de sa classe, et **« +n »**
  pour les autres (tous dans l'infobulle) ; **cadre doré** (et dragon) = un personnage au niveau maximum. Une
  combinaison impossible est barrée d'un fin trait gris en diagonale (« Combinaison impossible » au survol), une combinaison possible mais vide gris
  foncé. Par défaut, seules les races qui ont un personnage sont affichées : cocher **Toutes les
  races** (en haut à droite) pour voir les combinaisons qui manquent. En bas, la section
  repliable **Lignes libres** (clic sur son titre) : « + Ajouter une ligne », clic sur le libellé
  pour le renommer (clic droit : supprimer), clic sur une case pour y écrire un texte (Entrée pour
  valider, Échap pour annuler). Ces lignes sont communes à tous vos personnages. Sur **WoW Forever**, la matrice suit les races et classes de Forever (neuf
  classes ; Humain, Nain, Elfe de la nuit, Gnome, Éolide de l'Ordre suprême, Orc, Tauren, Troll,
  Mort-vivant, Éolide des Sculpte-vents) et leurs combinaisons.

La race, le niveau d'objet et les métiers d'un personnage sont relevés par Polypode Suivi (à sa
prochaine connexion avec cette version) ; en attendant, ceux déjà relevés par **Polypode Data**
(2.1 ou plus, s'il est installé ; 2.4 ou plus pour une race sûre quelle que soit la langue — avant, les formes féminines françaises sont reconnues) sont utilisés. Sans l'un ni l'autre : classe et niveau du roster,
ligne « Race inconnue » de la matrice.

---

Avec Polypode 2.29 et suivants, les fenêtres Suivi et Grille suivent l'option **Placement des fenêtres** de Polypode : en **tiroir** (défaut), elles s'ouvrent accolées à la fenêtre Polypode et la suivent ; **aimantées**, elles s'y accrochent quand on les glisse contre un bord ; en **fenêtre unique**, elles s'ouvrent à la place du module affiché, avec la colonne des modules sur le côté.

## Fonctionnement

- Le personnage joué est lu en direct. Les autres envoient leurs informations par Polypode
  (message `SUIVI`) à chaque connexion d'un de vos clients, puis 3 secondes après un changement
  (coffre, monnaies, sacs, renommée, runes), et seulement ce qui a changé. Un personnage sans
  Polypode Suivi, ou pas encore vu, apparaît « pas d'infos ».
- Les informations sont **sauvegardées** (fichier de compte, commun à vos comptes s'ils partagent
  leurs `SavedVariables`) avec leur date : un personnage déconnecté reste consultable avec ses
  dernières informations connues.
- **Réinitialisation hebdomadaire** : une grande chambre forte connue d'avant le dernier reset
  (mercredi matin) est affichée **remise à zéro** (seuils conservés), avec une mention dans
  l'infobulle, jusqu'à ce que le personnage envoie ses nouvelles informations.
- Les informations sont lues comme le fait le « Résumé de l'extension » de l'addon **Plumber**
  (API publiques de WoW) ; les identifiants des écus et des ressources de Midnight en sont repris
  (liste des écus choisie selon la saison de Midnight : saison 1 ou 2 ; selon la version du
  client si la saison est inconnue). Ils seront à mettre à jour à la prochaine
  extension.
- **Campagnes** : la liste des campagnes (identifiants du jeu, classées par extension et patch) est
  tirée d'un relevé de toutes les campagnes du jeu ; un chapitre est terminé quand sa suite de
  quêtes l'est (comme dans le journal de quêtes). Elle est à compléter quand un patch ajoute une
  campagne ; en attendant, une nouvelle campagne commencée apparaît dans « Autres campagnes ».
- Sur **WoW Forever**, tout ce qui est propre à Retail est masqué : boutons **Activités** et
  **Campagnes** (**Quêtes** prend leur place), colonnes Retail du résumé, saison dans l'en-tête,
  options des campagnes et renommées. Le résumé suit à la place l'**Héritage** et quelques quêtes
  propres à Forever, en trois groupes de colonnes, chacun titré au-dessus de ses colonnes :
  - **Héritage** : au-dessus du groupe, centrés, les points gagnés et les défis du **compte** du
    personnage joué (« Héritage 12/65 · Défis 3/111 ») ; survol : la piste de récompenses, les 10
    défis pas encore faits qui rapportent le plus de points et les **défis déjà faits** (les 15 plus
    récents). Colonnes par personnage : **Dépensés** (points placés dans ses arbres / points
    gagnés par son compte Battle.net, pris sur celui de ses personnages qui en a le plus : juste même pour
    un personnage pas reconnecté depuis ; **vert** : tous dépensés, **rouge** : il en reste, **blanc** :
    aucun dépensé), puis une colonne par arbre (**Métiers**, **Aventure**, **Progression**,
    au nom donné par le jeu) ;
  - **Achats** : **Double spé** (coche si la double spécialisation est achetée, « Non » en gris
    sinon) et **Monture** (monte apprise : « Non » en gris, « Normale » à 60 %, « Rapide » à 100 %
    en vert) ;
  - **Découverte** : **Livres** (livres de bibliothèque rendus / livres de votre faction, « +n » en
    jaune pour ceux trouvés pas encore rendus), **Sac** (étapes de la chaîne cachée du sac de
    couchage douillet, ou coche s'il est obtenu), **Accès** (accès aux donjons et raids obtenus sur
    6 : Cité de Dalaran (clé des égouts), Maraudon, Profondeurs de Rochenoire, Scholomance, sommet
    du pic Rochenoire, repaire d'Onyxia ; « +n » en jaune pour ceux commencés ; pas de Cœur du
    Magma, de Repaire de l'Aile noire ni de Naxxramas, pas encore ouverts sur Forever). Deux accès
    **facultatifs**, sans quête, sont suivis à part (lignes dépliées et survol, pas dans le
    total) : le **Tome de Dalaran** (Grimoire noir du Donjon d'Ombrecroc, changé en Tome, qui fait
    venir un boss facultatif dans la Cité de Dalaran) et la **Clé écarlate** (Monastère écarlate) ;
  - **survol d'une case** : le détail de sa colonne pour ce personnage (Héritage : points, bonus
    choisis dans chaque arbre ; livres et prochaine récompense de la bibliothèque ; étape du sac ;
    chaque accès avec ses étapes faites) ; survol du nom : courrier ;
  - **clic sur un personnage** : une ligne par donjon (en bleu) et raid (en orange) se déplie
    dessous, « Donjon (41) : Maraudon » avec entre parenthèses le niveau demandé par la première
    quête, puis la prochaine étape (en jaune si elle est dans le journal) ; dans la colonne
    **Accès**, les étapes faites (« 2/8 ») ou une coche ; survol d'une de ces lignes : toutes les étapes, faites, en cours ou à faire. Nouveau clic : replié (gardé par
    personnage).

  Le panneau Héritage du jeu n'a pas besoin d'être ouvert. Les identifiants des quêtes et des
  objets et les niveaux ont été relevés dans les données de NaowhForever (panneau « Découverte »),
  et pour la clé des égouts de Dalaran, le Tome de Dalaran et la Clé écarlate dans celles de
  QuestieDB et d'Attune.

---

## Options

Dans **Options → AddOns → Polypode → Suivi** (réglage propre à chaque personnage) :

| Option | Défaut | Effet |
|---|---|---|
| Tous les personnages | Non | La fenêtre liste tous les personnages dont des informations ont été enregistrées au lieu de l'équipe sélectionnée (même case que dans la barre de titre de la fenêtre). Toujours cochée (et grisée) en **mode solo** de Polypode |
| Personnages joués depuis | Tous | 1 jour, 1 semaine, 1 mois, 1 an ou Tous : ne montre que les personnages joués dans cette durée (même liste que dans la barre de titre) ; le personnage joué est toujours affiché |
| Campagnes des extensions précédentes | Non | Ajoute à l'infobulle de chaque membre les campagnes des extensions précédentes (depuis Mists of Pandaria) : celles commencées mais pas finies, et le nombre de campagnes terminées par extension |
| Afficher les renommées | Non | Détaille les renommées de l'extension dans l'infobulle de chaque membre. Inutile avec un seul compte Battle.net : les renommées y sont communes à tous les personnages |

Dans **Options → AddOns → Polypode → Suivi → Grille** (réglages **communs à tous vos
personnages**, transmis aux clients connectés ; aussi le bouton **Options** de la fenêtre Grille) :

| Option | Défaut | Effet |
|---|---|---|
| Afficher les métiers | Oui | Colonnes Métier 1 et Métier 2 de l'onglet Comptes (nom de l'équipe dans les blocs Multi) |
| Niveau maximum | Épique | Mise en avant des personnages au niveau maximum : **Épique** = cadre doré, dragon d'élite devant le nom et lueur dorée ; **Sobre** = cadre doré seul |
| Nombre de colonnes de comptes | Tous les comptes (10 au plus) | Nombre de colonnes de comptes de l'onglet Comptes (1 à 10) |
| Colonne 1 à 10 | Automatique | Compte de chaque colonne ; « Automatique » prend le premier compte pas encore placé, par ordre alphabétique. Grisées au-delà du nombre de colonnes |

---

## Crédits

Polypode Suivi est **librement inspiré** du « Résumé de l'extension » de l'addon **Plumber**, de
**Peterodox**. Le code est écrit pour Polypode (aucun fichier de Plumber n'est inclus), mais les
**données** en sont reprises : identifiants des écus et des ressources de Midnight, liste et
classement des activités (identifiants de quêtes). Le calcul « une rune achetable » reprend
celui de l'interface Blizzard (`Blizzard_MidnightLandingPage`). Merci à Peterodox pour ce
travail de recensement.

---

## Licence

Polypode Suivi est un logiciel libre, sous licence **GNU GPL version 3** (fichier
[`LICENSE`](LICENSE)) : vous pouvez le reprendre, le modifier et le redistribuer, à condition de
garder cette licence et de citer l'auteur. Copyright (C) 2026 Baktov.

Les listes reprises de Plumber (Peterodox, GPL-3.0 ; voir « Crédits ») le sont sous cette même
licence.

## Langues (Languages)

Polypode Suivi s'affiche dans la langue choisie dans Polypode (option « Langue / Language », `/poly langue`),
par défaut celle du jeu : français, anglais, allemand, espagnol, italien ou portugais du Brésil
(anglais pour une autre langue). Nécessite Polypode 2.9 pour choisir la langue ; avec un Polypode plus
ancien, le module reste en français. La commande `/poly suivi` garde son nom.

*Polypode Suivi follows the language chosen in Polypode ("Langue / Language" option, `/poly language`), by
default the game's: French, English, German, Spanish, Italian or Brazilian Portuguese (English for any
other language).*

---

## Version

`2.25.1` : résumé regroupé par compte : noms des personnages décalés sous leur compte (demande Polypode 2.43.1).
`2.25.0` : case **par compte** à droite de « Personnage » : résumé regroupé par compte WoW nommé dans Polypode, comptes repliables d'un clic (demande Polypode 2.43) ; WoW Forever : colonne **Dépensés** comptée sur les points d'Héritage du **compte Battle.net** (ceux du personnage qui en a le plus), même pour un personnage pas reconnecté depuis : **vert** tous dépensés, **rouge** s'il en reste, **blanc** à 0.
`2.24.1` : infobulles : plus de mots seuls sur leur ligne, les textes longs étaient coupés deux fois. Déclaré pour Retail 12.1.7.
`2.24.0` : WoW Forever : nouveau groupe **Achats** entre l'Héritage et la Découverte, avec les colonnes **Double spé** (achetée ou non) et **Monture** (non, normale, rapide) ; la **clé des égouts de Dalaran** (Cité de Dalaran, chaînes Alliance et Horde) rejoint les accès, ainsi que le **Tome de Dalaran** et la **Clé écarlate**, marqués « facultatif » et hors du total. Rien ne change sur Retail.

`2.23.0` : allemand : guillemets » « à la place de „ “ ; WoW Forever : nouvelles colonnes **Livres** (bibliothèque), **Sac** (sac de couchage douillet) et **Accès** (donjons et raids) ; groupes **Héritage** (points et défis du compte au-dessus, à la place de l'encart en haut à droite) et **Découverte** ; colonne « À dépenser » fondue dans **Dépensés** (en vert, « 0/1 (1) ») ; survol d'une case = détail de sa colonne ; clic sur un personnage = ses accès dépliés (donjons en bleu, raid en orange, niveau de la première quête, étapes dans la colonne Accès). Rien ne change sur Retail.
`2.22.0` : WoW Forever : les points d'Héritage et les défis, communs au compte, passent en haut à droite de la liste (même survol qu'avant, plus la liste des défis déjà faits) ; à la place de leurs colonnes, une colonne par arbre d'Héritage (Métiers, Aventure, Progression) avec les points qu'y a dépensés chaque personnage. Rien ne change sur Retail.
`2.21.1` : campagne « Avancée vers la galerie Primaire » (patch 12.1.7) ajoutée à la liste ; les Chroniques de Jaina, Tyr, des Titans et d'Alexstrasza sont écartées comme les autres Chroniques.
`2.21.0` : avec Polypode 2.36, les textes de ses fenêtres suivent l'option **Police du thème Polypode** (police du jeu, Alegreya Sans, Arial Narrow ou Fira Sans Light), changée tout de suite. Avec un autre thème, ou une version plus ancienne de Polypode, rien ne change.
`2.20.0` : avec Polypode 2.32, la **fusion de deux fiches** d'un même personnage reporte sur la fiche gardée les informations de suivi les plus récentes (ou absentes) de l'autre fiche et son journal de quêtes s'il est plus récent ; l'autre fiche est ensuite oubliée.
`2.19.0` : avec Polypode 2.29, les fenêtres Suivi et Grille s'ouvrent en **tiroir** contre la fenêtre Polypode, s'y aimantent ou prennent la place de la **fenêtre unique**, selon l'option « Placement des fenêtres » de Polypode.
`2.18.0` : Grille, interface manette de Blizzard : boutons de défilement horizontal sous la grille quand elle déborde (sans molette ni Maj). À la souris, rien ne change.
`2.17.2` : licence libre **GNU GPL version 3** (fichier `LICENSE`).
`2.17.1` : relecture : journal du camping (auteur) relancé si le BattleTag n'est pas encore connu à la connexion, message du relevé sans les objets pas encore chargés, infobulle de l'Héritage protégée d'une valeur de bonus mal formée.
`2.17.0` : WoW Forever, Héritage : bonus choisis dans chaque arbre (infobulle du personnage, synchronisés), piste de récompenses (survol de l'en-tête « Héritage ») et défis les plus rentables (survol de l'en-tête « Défis »).
`2.16.0` : WoW Forever : relevé du camping réservé à l'auteur (`/poly suivi camp`, nouveau fichier `Camp.lua`) pour trouver les identifiants et noms des feux, équipements et bonus de camp avant la future section Camp ; rien ne change pour les autres joueurs.
`2.15.0` : Grille : personnages au niveau maximum mis en avant (cadre doré, et en style Épique dragon d'élite et lueur dorée ; option « Niveau maximum » Épique / Sobre ; « Niveau maximum atteint » dans l'infobulle), compteur « n/total » au niveau maximum dans l'en-tête de chaque compte ; remplace le petit coin doré.
`2.14.0` : double-clic sur la barre de titre (fenêtre Suivi, fenêtre de la grille) : retour à la taille par défaut (Polypode 2.12).
`2.13.1` : Grille : personnages triés par niveau puis par niveau d'objet.
`2.13.0` : onglet Comptes compact : personnages seuls empilés par compte (triés par niveau), niveau dans la case (niveau d'objet doré au niveau maximum, coin doré), icônes des métiers, colonnes de largeur fixe et comptes vides masqués, un seul en-tête, blocs repliables, bas niveaux (10 ou moins, hors équipes) masqués sauf case « Bas niveaux ».
`2.12.1` : Matrice : combinaisons race / classe impossibles barrées d'un fin trait en diagonale, avec infobulle.
`2.12.0` : Matrice plus compacte et lisible : une ligne par race (personnage le plus haut et « +n »), icônes de classes et de races, classes groupées par armure, races par faction, seulement les races jouées (case « Toutes les races »), couleurs adoucies (coin doré au niveau maximum), lignes libres repliables ; races au féminin (Kultirassienne, Pandarène...) rangées avec leur race (fichier de race de Polypode Data 2.4).
`2.11.1` : Éolides de WoW Forever traduits dans la Grille (High Order Skyborne, Himmelsgeborener des Hohen Ordens, Cielonato de la Orden Eminente...) et reconnus quelle que soit la langue du client. *Skyborne races translated in the Grid.*
`2.11.0` : Polypode Suivi en anglais, allemand, espagnol, italien et portugais du Brésil, selon la langue choisie dans Polypode (Tracker, Seguimiento, Monitoraggio, Acompanhamento ; Grille : Grid, Raster, Cuadrícula, Griglia, Grade) ; alias anglais /poly tracker, /poly grid, /poly quests. *Translated into English, German, Spanish, Italian and Brazilian Portuguese.*
`2.10.1` : bouton « Grille » à droite du titre, contre les boutons de droite ; titre à droite de « Joués depuis ».
`2.10.0` : liste « Joués depuis » (1 jour, 1 semaine, 1 mois, 1 an, Tous) à droite de « Tous les personnages » et dans les options : seuls les personnages joués dans la durée choisie sont affichés ; titre de la fenêtre à droite de « Grille ».
`2.9.1` : correction d'un gel du jeu (parfois plusieurs minutes) à l'ouverture de la fenêtre, surtout sur le panneau Activités : relevé du personnage joué gardé 1 s au lieu d'être refait pour chaque ligne, quêtes de Lune-d'Argent demandées au serveur au plus une fois par minute, fenêtre rafraîchie une seule fois par rafale de titres reçus.
`2.9.0` : Grille, onglet Comptes : dans les blocs Multi 2/3 et Multi 4/5/+, le nom de l'équipe remplace les métiers (une case sur les deux colonnes).
`2.8.2` : bouton de relevé des campagnes (auteur) : une fois le relevé fait, un clic montre la demande à copier pour faire mettre à jour la liste.
`2.8.1` : campagne « La Promesse de demain » (patch 12.1.5) ajoutée à la liste.
`2.8.0` : bouton « Grille » aussi dans la barre de titre de Polypode, à droite de la case « Solo » et à gauche du titre (Polypode 2.5.0), et commande `/poly grille`.
`2.7.1` : bouton « Quêtes » masqué (et panneau refermé, `/poly quetes` refusé) quand « Tous les personnages » est cochée.
`2.7.0` : panneau « Activités » : sur la ligne de chaque catégorie, en bleu, les personnages qui en ont fait toutes les activités affichées ; au survol, le nombre fait par chacun.
`2.6.0` : panneau « Activités » : catégories repliables d'un clic et bouton « Tout replier » / « Tout déplier », comme le panneau « Campagnes » ; état gardé.
`2.5.1` : titre de la fenêtre « Suivi complet » quand « Tous les personnages » est cochée (« Suivi de l'équipe » sinon).
`2.5.0` : panneau « Campagnes » : clic sur une extension pour la replier (ne restent que son nom et les personnages qui l'ont finie) ou la déplier ; bouton « Tout replier » / « Tout déplier » à droite de l'en-tête ; état gardé.
`2.4.1` : panneau « Campagnes » : un personnage qui a fini une extension (en bleu sur son en-tête) n'est plus cité dans les colonnes de ses campagnes ; infobulles inchangées.
`2.4.0` : Grille : race, niveau, niveau d'objet et métiers repris de Polypode Data (2.1.0, `P.GetCharacterData`) quand Suivi ne les a pas encore relevés ; race reconnue par son nom traduit (table du jeu et formes féminines apprises).
`2.3.1` : Grille : barre de défilement skinnée (EllesmereUI / ElvUI) ; bouton Options à gauche, onglets Comptes et Matrice à droite.
`2.3.0` : onglet Matrice de la Grille aussi sur WoW Forever, avec ses races, classes et combinaisons (Éolides reconnues par leur nom).
`2.2.0` : fenêtre « Grille » (bouton à droite de « Tous les personnages ») : onglets Comptes (personnages et équipes par compte WoW, métiers, niveau / ilvl) et Matrice (race × classe, lignes libres) ; niveau maximum en rouge ; options « Grille » communes aux personnages et synchronisées.
`2.1.0` : WoW Forever : suivi de l'Héritage (points gagnés, dépensés par arbre, à dépenser, défis) en colonnes et en infobulle.
`2.0.2` : WoW Forever : colonnes du résumé, détail Retail de l'infobulle, saison et options des campagnes / renommées masqués.
`2.0.1` : WoW Forever : boutons et panneaux « Activités » et « Campagnes » masqués (propres à Retail).
`2.0.0` : première version publique (release GitHub v2.0.0). Nécessite Polypode 2.0.0.
`1.24.2` : bouton « Résumé » (à la place de « Quêtes », « Campagnes » ou « Activités » quand leur panneau est affiché) mis en avant par un voile bleu doux.
`1.24.1` : notions de clic en bleu dans les infobulles et les descriptions des options (Polypode 0.60).
`1.24.0` : panneau « Quêtes » : toutes les quêtes en cours chez au moins un personnage (le personnage joué compris), gardées tant que l'un d'eux l'a en cours, même déconnecté ; colonnes « Terminée ou à prendre », « En cours », « Terminée » (quêtes rendues, nouvelle section Q) et « Inconnu ».
`1.23.0` : panneau « Quêtes » (bouton à gauche de « Campagnes », `/poly quetes`) : quêtes du leader avec les personnages qui ne les ont pas, les ont ou sont inconnus ; repris de Polypode Quêtes, désormais obsolète. Nécessite Polypode 0.58.
`1.22.0` : clic droit sur le bouton « Suivi » : petite fenêtre d'options à côté du bouton (au lieu du panneau de WoW). Nécessite Polypode 0.57.
`1.21.3` : clic droit sur le bouton « Suivi » (fenêtre Polypode et barre flottante) : options du suivi.
`1.21.2` : panneau « Campagnes » : sur la ligne d'une extension, les personnages qui l'ont terminée sont en bleu, alignés à gauche sur la colonne « Finie ».
`1.21.1` : panneau « Campagnes » : les campagnes réservées à une race ou à un mode de jeu (Dracthyr, Legion Remix) ne sont plus exigées pour terminer une extension.
`1.21.0` : panneau « Campagnes » : trois colonnes Finie / En cours / Pas commencée (un ou deux noms en exemple, connectés d'abord), et à droite de chaque extension les personnages qui en ont fini toutes les campagnes.
`1.20.0` : panneau « Campagnes » (bouton à gauche de « Activités ») : toutes les campagnes par extension, avec les personnages qui les ont finies (vert), commencées (jaune) ou pas faites (rouge), et l'avancement de chacun en infobulle.
`1.19.1` : correctif : l'avancement des campagnes d'un personnage était sauvegardé à zéro à la déconnexion (relevé fait pendant la sortie du monde, quand le jeu a déjà vidé ces données). La déconnexion garde le dernier relevé fait en jeu, et l'avancement sauvegardé d'une campagne ne recule plus (relevé trop tôt à la connexion).
`1.19.0` : outil de l'auteur : bouton « Nouveau » quand le jeu contient une campagne absente de la liste.
`1.18.0` : liste des campagnes reconstruite d'après un relevé du jeu (Mists of Pandaria à Midnight, variantes regroupées), chapitres comptés par suite de quêtes, raison du blocage d'une campagne.
`1.17.0` : tri du tableau par clic sur un en-tête de colonne.
`1.16.0` : option « Campagnes des extensions précédentes ».
`1.15.0` : avancement des campagnes (chapitres) par extension, colonne « Campagne ».
`1.14.1` : libellé « Tous les personnages » écarté de 5 px de sa case (skin EllesmereUI).
`1.14.0` : mode solo de Polypode (0.54.0) : « Tous les personnages » imposé, case cochée et grisée.
`1.13.3` : case « Tous les personnages » skinnée EllesmereUI / ElvUI (`P.SkinCheckBox`, Polypode 0.53.3).
`1.13.2` : personnage supprimé dans Polypode (Maj + clic) : ses données de suivi sont oubliées, ici et sur les autres clients connectés.
`1.13.1` : infobulle sur chaque colonne de la ligne d'en-tête.
`1.13.0` : colonne des charges du catalyseur.
`1.12.2` : plus d'infobulle sur la ligne d'en-tête (Polypode 0.51.1 requis).
`1.12.1` : infobulle de la ligne d'en-tête condensée.
`1.12.0` : résumé en tableau sans trait, colonnes alignées avec une ligne d'en-tête.
`1.11.0` : catégorie « Exploration » (gouffres, donjons et raids de la semaine, notés à l'entrée).
`1.10.0` : fenêtre redimensionnable (poignée bas-droite).
`1.9.0` : donjons normaux et avec suivants, comptés à l'entrée.
`1.8.0` : traques, gouffres, donjons et raids de la semaine, avec détail par difficulté.
`1.7.1` : écus de la liste rangés de l'aventurier (gauche) au mythique (droite).
`1.7.0` : saison en cours dans l'en-tête, écus choisis selon la saison, avertissement si les listes sont dépassées.
`1.6.0` : courrier non lu (enveloppe), nombre et expiration relevés à la boîte aux lettres.
`1.5.0` : icônes des activités, catégorie dynamique « Lune-d'Argent », activités actives affichées.
`1.4.0` : panneau « Activités » (bouton en haut à droite).
`1.3.0` : bouton « Options » dans la barre de titre de la fenêtre.
`1.2.1` : « Afficher les renommées » décochée par défaut (remise à décochée une fois sur les personnages déjà réglés).
`1.2.0` : case « Tous les personnages », informations sauvegardées et datées, grande chambre forte remise à zéro à la réinitialisation hebdomadaire.
`1.1.0` : option « Afficher les renommées ».
`1.0.0` : première version (grande chambre forte, écus, ressources, renommées, runes de pouvoir).
