# Changelog

Toutes les modifications notables de SubRosa sont consignées dans ce fichier.

Le format suit [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) et le projet respecte le [versionnage sémantique](https://semver.org/lang/fr/). Les versions sont publiées par la CI ([FloRobart/github-ci](https://github.com/FloRobart/github-ci)), qui écrit la version dans `pubspec.yaml` et génère les notes de chaque [GitHub Release](https://github.com/FloRobart/subrosa-app/releases). Le numéro de build Android (`versionCode`) est le nombre après le `+` dans `pubspec.yaml`, calculé depuis la version : `X × 1 000 000 + Y × 1 000 + Z` (`1000000` pour `1.0.0`, `1002003` pour `1.2.3`). Il nomme la note de version de la fiche F-Droid, `fastlane/metadata/android/*/changelogs/<versionCode>.txt`.

## [Unreleased]

### Added

- Linux : chaque release publie le paquet Debian `subrosa-app-vX.Y.Z.deb` (amd64, Debian 12 et suivantes, Ubuntu 24.04 et suivantes), qui installe l'application dans `/opt/subrosa`, la commande `subrosa` et son entrée dans le menu des applications.
- Version web, <https://app.subrosa.florobart.fr>, avec un compte : le coffre choisi est téléchargé dans son enveloppe chiffrée, déverrouillé et modifié dans le navigateur, et chaque modification repart aussitôt au serveur. Le navigateur n'en garde aucune copie : fermer la page oublie le coffre (le navigateur prévient si une modification n'est pas encore envoyée), et « Télécharger une copie (.kdbx) » l'enregistre sur l'ordinateur. Argon2 y est calculé en WebAssembly (hash-wasm, vendorisé) dans un Web Worker. Chaque release publie l'image Docker `florobart/subrosa-app` (nginx, Content-Security-Policy stricte).
- Écran d'accueil : liste des « Coffres de cet appareil », pour rouvrir un coffre du stockage privé après avoir utilisé un autre fichier.
- Synchronisation proposée une seule fois, par une carte en haut de la liste des comptes (« Activer » ou « Non merci ») ; « Activer » ouvre la connexion si besoin puis envoie le coffre, même vide. Si le compte a déjà un coffre sur le serveur, l'écran du compte laisse choisir au lieu d'en créer un second.
- Synchronisation : avant le déverrouillage (démarrage, verrouillage, retour dans l'application), la version du serveur est vérifiée et une version plus récente téléchargée, encore chiffrée ; elle est fusionnée dès le déverrouillage. L'écran de déverrouillage indique si le coffre est à jour avec les autres appareils.
- Compte : « Supprimer mon compte » efface définitivement tous les coffres du serveur, puis le compte FlorAccess, après le mot de passe principal du coffre ouvert. Les coffres de l'appareil restent.
- Synchronisation : chaque coffre de l'appareil garde son lien avec le serveur ; un coffre relié à aucun coffre du serveur alors que le compte en a déjà demande de choisir entre « Envoyer ce coffre comme nouveau coffre » et « Utiliser sur cet appareil ».
- Synchronisation : un bandeau en haut de la liste des comptes signale qu'elle attend une action. Après une session expirée ou fermée depuis un autre appareil, il propose « Se connecter » ou « Rester déconnecté » ; pour le mot de passe principal du fichier du serveur ou une erreur, « Résoudre » ouvre l'écran du compte. Il reste affiché pendant les nouvelles tentatives et disparaît dès qu'une synchronisation aboutit.
- Mot de passe principal : un estimateur du type zxcvbn remplace le simple comptage des caractères. Il reconnaît les mots de passe, mots et prénoms courants, les suites de touches (AZERTY et QWERTY), les suites, les répétitions et les dates, dit pourquoi un mot de passe est faible, et refuse un nouveau mot de passe principal trop facile à deviner.
- Remplissage automatique : « Faire confiance à ce navigateur » retient la signature d'un navigateur que SubRosa ne connaît pas (une version de F-Droid, par exemple).
- Comptes : l'historique du fichier KeePass s'ouvre depuis l'écran d'un compte. Chaque version précédente, la plus récente en premier, montre les valeurs modifiées ou retirées ensuite, prêtes à être copiées ; « Tout afficher » montre tous ses champs et « Restaurer » les remet dans le compte, dont la version actuelle rejoint l'historique. Les versions enregistrées par KeePassXC ou KeePassDX y sont aussi.

### Changed

- Interface : elle n'est plus teintée de rouge. Le fond est presque noir en thème sombre et gris clair en thème clair ; les cartes, les bordures et les textes sont des gris neutres, dans tous les thèmes, et une bordure détache les cartes du fond, avec lequel elles se confondaient. Chaque couleur n'a plus qu'un rôle : le rouge du logo pour l'action principale d'un écran, le bleu pour tout le reste de ce qui s'actionne, l'ambre pour les dossiers. Les contrastes des thèmes fournis sont vérifiés par les tests (4,5:1 au moins pour un texte, 3:1 pour une icône ou la bordure d'un champ). Un thème importé garde ses couleurs, mais ses cartes et ses textes sont désormais déduits de `surface`, et non plus de `seed`.
- Interface : textes secondaires plus grands, boutons d'au moins 48 pixels de haut, avatars sans icône dont la couleur dépend du compte, boutons « Copier » alignés. Les erreurs et les confirmations de suppression ont aussi une icône : leur couleur ne suffit pas à tout le monde. Dans une grande fenêtre, le contenu est centré et garde une largeur lisible.
- Liste des comptes : les encarts (synchronisation, icônes des sites) défilent avec la liste au lieu d'occuper le haut de l'écran.
- Dérivation de clé des nouveaux coffres : Argon2id avec 10 itérations par défaut au lieu de 3 (64 Mio, parallélisme 2 inchangés). Les coffres existants gardent leurs réglages ; « Revenir aux valeurs recommandées » dans les options avancées propose les nouveaux.
- Synchronisation : la clé de l'enveloppe est dérivée avec les paramètres par défaut des coffres (Argon2id, 64 Mio, 10 itérations au lieu de 3), pour qu'une copie volée du serveur soit aussi dure à forcer qu'un coffre par défaut. Les enveloppes envoyées par une version de développement ne sont plus lisibles : le coffre doit être supprimé du serveur puis renvoyé.
- Remplissage automatique : un compte n'est plus proposé parce que le nom de l'application ressemble à son site ; seuls les comptes du site vérifié ou liés à l'application (`androidapp://`) le sont.
- « Utiliser un autre fichier » n'est plus proposé dans la fenêtre de remplissage automatique, et son message dit où retrouver le coffre.
- Synchronisation : un nom déjà pris sur le serveur crée le coffre sous un nom numéroté ; un serveur occupé (`429`, `503`) est réessayé plus tard, avec un délai qui double à chaque refus, sans être signalé comme une erreur.
- Le verrouillage pour inactivité tient compte du clavier, de la molette et de la saisie dans les formulaires, et repart à chaque déverrouillage.
- Synchronisation : un appareil qui n'a fait que recevoir des modifications ne renvoie plus le coffre fusionné au serveur (chaque synchronisation créait une nouvelle version que les autres appareils retéléchargeaient).
- « Utiliser sur cet appareil » (coffre récupéré depuis le compte) active la synchronisation.
- Compte : toucher la carte d'un coffre du serveur suffit pour le récupérer sur l'appareil, sans passer par un menu. Une seule fenêtre demande son mot de passe principal, puis montre la synchronisation étape par étape (téléchargement, déchiffrement, enregistrement) jusqu'à l'ouverture du coffre. En cas d'échec, elle explique pourquoi et permet de réessayer sans ressaisir le mot de passe.
- Synchronisation : une déconnexion demandée la met en pause sans rien demander, et la connexion suivante la reprend aussitôt, en envoyant les modifications faites entre-temps.
- Politique de confidentialité 1.1 : avec la synchronisation activée, le serveur voit les moments où l'application est ouverte (vérification de la version).
- Activer le déverrouillage biométrique et supprimer le coffre de l'appareil demandent le mot de passe principal. « Utiliser un autre fichier » le demande aussi quand le déverrouillage biométrique est activé (ou l'invite biométrique, depuis l'écran verrouillé) ; le lien du coffre avec le compte est conservé.
- Remplissage automatique : quand aucun compte ne correspond au site ou à l'application, aucun n'est proposé d'office ; « Afficher tous les comptes » ouvre le reste du coffre après un avertissement.
- « Utiliser sur cet appareil » sur le coffre déjà ouvert sur l'appareil (ou une copie du même fichier) le relie au coffre du serveur et fusionne les deux, au lieu de télécharger un second fichier ; l'application prévient quand des modifications jamais envoyées resteraient de côté.
- Synchronisation : enveloppe au format version 2, qui scelle le numéro de version du coffre. Les enveloppes de version 1, jamais publiées, ne sont plus lues : un coffre envoyé par une version de développement doit être supprimé du serveur puis renvoyé.
- Serveur : un coffre supprimé du serveur l'est aussitôt et définitivement, et le serveur ne garde plus les versions précédentes (rien ne permettait de les récupérer). Un compte dispose d'un espace limité sur le serveur ; l'application explique quand il est atteint.
- Politique de confidentialité : suppression immédiate sur le serveur, plus de versions précédentes conservées.
- Politique de confidentialité 1.3 : version web (coffre jamais enregistré dans le navigateur, jeton de session et adresse email gardés dans le navigateur, code de l'application livré par le serveur à chaque visite).

### Fixed

- Connexion : le code collé depuis l'email était refusé, car l'email l'affiche par groupes de deux chiffres (« 12 34 56 »). Les espaces, les tabulations et les retours à la ligne sont désormais retirés avant l'envoi.
- Un nom de dossier long débordait de la liste « Dossier » sur un petit écran, comme les listes des paramètres avec une grande taille de texte. Clavier ouvert, la recherche et la fenêtre de remplissage automatique débordaient aussi : leur contenu défile désormais.
- Synchronisation : un champ supplémentaire, un mot de passe ou des notes pouvaient disparaître quand le même compte avait aussi été déplacé ou modifié sur un autre appareil, car une seule des deux versions du compte était gardée, en entier. Un compte déplacé dans un dossier reprenait même son ancien contenu sur l'appareil qui le recevait, puis sur tous les autres. Les changements des deux appareils sont désormais réunis valeur par valeur ; quand la même valeur a changé des deux côtés, la dernière saisie l'emporte et l'autre reste dans l'historique du compte. Tous les appareils sont à mettre à jour : une version précédente peut encore faire perdre un champ. Un champ déjà perdu ne revient pas de lui-même, mais l'historique du compte garde en général la version qui l'avait.
- Synchronisation : un dossier renommé sur un appareil reprenait son ancien nom partout dès qu'un autre appareil, qui ne connaissait pas encore le nouveau, y ajoutait un compte ou en recevait un. Ce que contient un dossier ne compte plus comme un changement du dossier ; si deux appareils le renomment, le dernier nom l'emporte.
- Synchronisation : un dossier supprimé sur un appareil restait en place sur les autres quand l'un d'eux y avait ajouté un compte ou l'avait renommé entre-temps. Vider la corbeille du premier appareil effaçait ensuite ce compte partout. Le dossier va désormais dans la corbeille de tous les appareils, avec les comptes ajoutés entre-temps ; choisir un autre dossier dans le formulaire d'un compte le sort de la corbeille. Un dossier ou un compte déjà dans la corbeille d'un appareil mais encore en place sur un autre en ressort dès que cet autre appareil envoie une modification ; d'ici là, vérifier la corbeille avant de la vider.
- Synchronisation : les réglages Auto-Type d'un compte (la saisie automatique de KeePass et de KeePassXC) disparaissaient du fichier des appareils qui recevaient ce compte, comme son exclusion des rapports de KeePassXC, et les étiquettes et données personnalisées d'un dossier. SubRosa ne les affiche pas, mais les transmet désormais. Ceux qui ont déjà disparu reviennent d'eux-mêmes si un appareil les a encore ; sinon, ils sont à refaire dans KeePassXC.
- Synchronisation : un compte supprimé pouvait réapparaître parmi les autres. Deux appareils qui supprimaient chacun un compte avant de se synchroniser créaient chacun leur corbeille, si rien n'avait encore été supprimé dans le coffre ou si sa corbeille avait été supprimée définitivement ; l'une des deux devenait alors un dossier ordinaire. Il ne reste désormais qu'une corbeille, avec le contenu des deux. Tous les appareils sont à mettre à jour : une version précédente peut encore en laisser deux. Un dossier « Corbeille » ordinaire déjà présent à côté de la vraie n'est pas corrigé : vérifier ce qu'il contient, puis le supprimer, ce qui le met dans la vraie corbeille.
- Modification d'un compte : un formulaire ouvert avant l'arrivée des changements d'un autre appareil remettait les anciennes valeurs et supprimait les champs reçus entre-temps. Seul ce qui a été changé dans le formulaire est désormais enregistré.
- Champs supplémentaires : deux champs dont les noms ne diffèrent que par la casse (« Code (Carte) » et « Code (carte) ») n'en formaient qu'un, et un champ nommé comme un champ standard dans une autre casse (« password », « notes »…) en remplaçait la valeur. Le champ manquant ne s'affichait pas, et le premier enregistrement du coffre l'effaçait du fichier. Les noms distinguent désormais la casse, comme dans KeePassXC et KeePassDX, y compris ceux des pièces jointes.
- Champs supplémentaires : un champ ajouté sous le nom d'un champ standard (« Notes », « URL », « Password »…) ou d'un autre champ du compte faisait perdre l'une des deux valeurs. Le formulaire refuse désormais ces noms et explique pourquoi.
- Champs supplémentaires : un champ masqué mais vide perdait son masquage à l'ouverture du coffre, puis dans le fichier au premier enregistrement. La valeur saisie ensuite s'affichait en clair, y compris dans les autres applications KeePass. Il reste désormais masqué ; un champ qui a déjà perdu son masquage est à masquer de nouveau dans le formulaire du compte.
- Synchronisation : les modifications faites dans une autre application KeePass (KeePassXC, par exemple) pendant que le coffre était verrouillé sont envoyées au serveur après le déverrouillage. Elles sont d'abord fusionnées avec le coffre du serveur, pour qu'une ancienne copie du fichier n'efface jamais des comptes plus récents.
- Mot de passe principal : le changer n'échoue plus quand une autre application ou le remplissage automatique a modifié le fichier entre-temps ; adopter celui du serveur non plus.
- Une modification qui n'a pas pu être enregistrée (disque plein, par exemple) est annulée au lieu de rester en mémoire : réessayer ne crée plus de compte en double.
- Environ un dossier ou un compte sur quatre ne s'ouvrait pas et ramenait à l'accueil : son identifiant KeePass, écrit en base64, peut contenir un « / » qui coupait l'adresse de l'écran. Il y est désormais encodé, comme le « + » qui faisait créer à la racine du coffre un compte ajouté depuis un dossier.
- Un fichier KeePass avec plus de 100 itérations Argon2 (64 Mio et 125 itérations, écrit par KeePassDX par exemple) était refusé à l'ouverture (« Ce fichier ne peut pas être ouvert. »). La limite porte désormais sur la mémoire × les itérations, plafonnée au coût de 512 Mio avec 100 itérations : moins de mémoire autorise plus d'itérations (800 avec 64 Mio), plus de mémoire en autorise moins (50 avec 1024 Mio, le maximum de mémoire). Les options avancées suivent la même règle.
- Synchronisation : après la restauration d'une sauvegarde du serveur, un appareil pouvait écraser sans les voir les modifications envoyées depuis par un autre appareil, car le serveur redonnait le même numéro de version à un autre contenu. L'appareil désigne désormais le contenu dont il part par son empreinte SHA-256 (en-tête `If-Match`), et le serveur refuse tout envoi qui ne part pas de son contenu actuel. Un appareil dont la dernière version a été effacée par la restauration la renvoie au serveur après avoir fusionné le contenu actuel.
- Récupérer un coffre depuis le compte semblait ne rien faire sur un téléphone : rien ne montrait la synchronisation, et l'écran du compte restait affiché, sans message, alors que le coffre était ouvert. L'application mène désormais au coffre et le dit.
- Après la connexion, l'écran « Compte et synchronisation » n'avait plus de bouton retour, ou le perdait en se mettant à jour derrière une fenêtre.
- Ouvrir l'écran « Compte et synchronisation » effaçait l'erreur de synchronisation ou la demande du mot de passe du fichier du serveur, et avec elle le bouton pour le saisir.
- Un paramètre enregistré avant le chargement des autres (connexion ou coffre récupéré depuis l'écran d'accueil) les remettait tous à leur valeur par défaut.
- Une synchronisation automatique face à un fichier du serveur protégé par un autre mot de passe principal finissait en erreur non gérée ; l'écran du compte demande ce mot de passe.
- Verrouiller pendant un enregistrement pouvait écrire un coffre dont tous les mots de passe étaient vides : le verrouillage attend désormais la fin de l'enregistrement.
- Après la suppression définitive de la corbeille, les comptes supprimés disparaissaient du fichier sans trace : une nouvelle corbeille est créée.
- Un fichier enregistré par la fenêtre de remplissage automatique ou par un autre logiciel KeePass n'est plus écrasé : ses changements sont fusionnés avant l'écriture.
- Une interruption pendant l'écriture ne fait plus oublier le coffre au démarrage : le fichier est remplacé en une seule étape.
- Un changement enregistré juste avant le verrouillage n'est plus considéré comme synchronisé.
- Le mot de passe principal redemandé (export, biométrie, récupération) n'est plus amputé de ses espaces.
- Le message de suppression d'un dossier déjà dans la corbeille annonce une suppression définitive.
- Windows Hello : l'option « biométrie seule », refusée par Windows, empêchait d'activer le déverrouillage biométrique.
- Les fichiers AES-KDF enregistrés par SubRosa sont de nouveau lisibles par KeePass 2.x (nombre de tours enregistré en UInt64).
- Rouvrir un coffre après avoir utilisé un autre fichier (ou en créer, en importer un) l'envoyait sur le serveur comme un nouveau coffre (`nom (2).kdbx`) : les appareils ne partageaient plus leurs modifications, sans rien signaler.
- Supprimer du serveur le coffre relié à l'appareil le renvoyait à la synchronisation suivante : sa synchronisation est désormais désactivée.
- Le mot de passe du fichier du serveur, ou le choix de l'utilisateur, saisi pendant une synchronisation en cours était ignoré.
- Une erreur biométrique passagère (délai dépassé, capteur occupé) désactivait le déverrouillage biométrique.
- Supprimer un dossier qui contenait la corbeille (fichier venant d'un autre logiciel KeePass) faisait disparaître le dossier et ses comptes à l'enregistrement suivant : la corbeille est d'abord sortie du dossier, et un dossier ne peut plus être déplacé dans son propre contenu.
- Un changement de mot de passe principal dont l'écriture échoue est annulé : le coffre garde le mot de passe que l'utilisateur connaît.
- Un compte enregistré depuis la fenêtre de remplissage automatique est envoyé au serveur avant la fermeture de la fenêtre, et l'application voit désormais qu'il reste à envoyer.
- Ouvrir la fenêtre de remplissage automatique pendant une connexion au compte (pour lire le code reçu par email) faisait refuser ce code.
- « Ce coffre s'ouvre désormais avec le mot de passe du serveur » s'affichait même quand la synchronisation n'avait rien appliqué : le message dit maintenant quel mot de passe le coffre a réellement gardé.
- Le message de « Utiliser un autre fichier » annonçait la fin du lien avec le compte, qui est conservé.

### Security

- Android : la biométrie est demandée à chaque déverrouillage. La clé du Keystore n'est plus déverrouillée une fois pour toute la vie du processus : elle n'est utilisable que pour une opération, après l'invite du système liée au déchiffrement.
- Synchronisation : chaque enveloppe scelle le numéro de version sous lequel elle est envoyée. Un serveur ne peut plus faire passer une ancienne enveloppe pour la dernière version, et sa réponse à un envoi est contrôlée.
- Remplissage automatique : un navigateur n'est cru que si sa signature est connue (liste de Google) ou approuvée par l'utilisateur ; porter le nom de paquet d'un navigateur ne suffit plus. Un compte n'est jamais lié au paquet d'un navigateur.
- Remplissage automatique : un mot de passe enregistré pour un site `https` n'est rempli dans une page `http` qu'après confirmation.
- Android : les journaux du plugin de remplissage automatique (applications et sites où un formulaire est ouvert) ne sont plus écrits dans le journal système.
- Android : l'effacement du presse-papiers et le verrouillage en arrière-plan sont doublés d'une alarme du système : ils ont lieu même quand Android a gelé ou fermé l'application.
- Android : une autre application ne peut plus ouvrir un écran interne (dont le choix d'un compte du remplissage automatique) ni faire planter SubRosa par l'intent qui lance l'activité principale.
- Remplissage automatique : le site annoncé par une application n'est cru que s'il est vérifié par Android ou s'il vient d'un navigateur connu ; ouvrir des liens web ne suffit plus.
- Un autre coffre ouvert sur l'appareil n'est jamais envoyé à la place du coffre distant associé.
- Un sel imposé par le serveur dans une enveloppe n'est adopté qu'une fois l'enveloppe ouverte.
- Les paramètres de dérivation négatifs ou nuls d'un fichier sont refusés avant toute dérivation (ils devenaient des milliards d'itérations dans Argon2 natif).
- Mémoire : les écrans de compte, de recherche et de dossier ne gardent plus les comptes déchiffrés après le verrouillage ; la clé dérivée et la clé du flux interne sont effacées ; la bibliothèque Argon2 native efface la clé reçue et ne laisse plus fuir de copie de la clé dérivée.
- Presse-papiers : un secret copié sur Windows est exclu de l'historique et du presse-papiers cloud, et porte sur Linux l'indice des gestionnaires de mots de passe.

## [0.1.0] - 2026-11-12

Première version publiée (`versionCode` 1).

### Added

- Coffre au format KeePass 4 (`.kdbx`), chiffré avec AES-256 ou ChaCha20, clé dérivée par Argon2id (64 Mio, 3 itérations, parallélisme 2 par défaut) ; Argon2d et AES-KDF acceptés pour les fichiers existants.
- Création d'un coffre protégé par un mot de passe principal, avec indicateur de robustesse ; ouverture d'un fichier KeePass existant, export d'une copie, changement du mot de passe principal.
- Comptes (identifiant, mot de passe, site, notes, champs supplémentaires, corbeille) et dossiers (création, renommage, suppression, fil d'Ariane), recherche par nom, identifiant ou site.
- Générateur de mots de passe (longueur, majuscules, chiffres, symboles).
- Copie d'un secret effacée automatiquement du presse-papiers, marquée sensible sur Android 13 et plus.
- Verrouillage automatique en arrière-plan et après inactivité, déverrouillage biométrique (clé du Keystore Android liée à une biométrie forte), protection de l'écran (captures interdites, application masquée dans les applications récentes).
- Thèmes clair, sombre et système, thèmes personnalisés au format JSON.
- Options avancées de KeePass (fonction de dérivation de clé, chiffrement).
- Remplissage automatique des autres applications et navigateurs (Android 10 et plus), comparaison des sites par la Public Suffix List, enregistrement des identifiants saisis ailleurs.
- Compte FlorAccess optionnel (connexion par code reçu par email) et synchronisation optionnelle du fichier chiffré avec `subrosa-api`, fusion compte par compte en cas de modification depuis plusieurs appareils.
- Section « À propos » des paramètres : version, licence, liens vers la politique de confidentialité, le code source et le texte de la licence.
- Politique de confidentialité (`PRIVACY_POLICY.md`, `PRIVACY_POLICY.en.md`), métadonnées de publication (`fastlane/`, `fdroid/`, `docs/publication/`).

### Security

- Le mot de passe principal ne quitte jamais l'appareil ; le serveur de synchronisation ne reçoit que le fichier chiffré.
- Fichier du coffre dans le stockage privé de l'application, exclu des sauvegardes Android (`allowBackup="false"`, règles d'extraction de données) ; écriture atomique avec sauvegarde de la version précédente.
- Version release signée avec une clé dédiée (`android/key.properties`, jamais commitée) au lieu de la clé de debug ; code et ressources réduits (`isMinifyEnabled`, `isShrinkResources`).
- Une version release refuse de démarrer si `AUTH_URL` ou `SYNC_URL` n'est pas en HTTPS ; aucun journal écrit par une version release.

[Unreleased]: https://github.com/FloRobart/subrosa-app/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/FloRobart/subrosa-app/releases/tag/v0.1.0
