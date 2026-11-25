# Changelog

Toutes les modifications notables de SubRosa sont consignées dans ce fichier.

Le format suit [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) et le projet respecte le [versionnage sémantique](https://semver.org/lang/fr/). Le numéro de build Android (`versionCode`) est le nombre après le `+` dans `pubspec.yaml` ; il augmente de un à chaque version publiée et nomme le fichier `fastlane/metadata/android/*/changelogs/<versionCode>.txt`.

## [Unreleased]

### Added

- Écran d'accueil : liste des « Coffres de cet appareil », pour rouvrir un coffre du stockage privé après avoir utilisé un autre fichier.
- Synchronisation proposée une seule fois, par une carte en haut de la liste des comptes (« Activer » ou « Non merci ») ; « Activer » ouvre la connexion si besoin puis envoie le coffre, même vide. Si le compte a déjà un coffre sur le serveur, l'écran du compte laisse choisir au lieu d'en créer un second.
- Synchronisation : avant le déverrouillage (démarrage, verrouillage, retour dans l'application), la version du serveur est vérifiée et une version plus récente téléchargée, encore chiffrée ; elle est fusionnée dès le déverrouillage. L'écran de déverrouillage indique si le coffre est à jour avec les autres appareils.
- Compte : « Supprimer mon compte » efface définitivement tous les coffres du serveur, puis le compte FlorAccess, après le mot de passe principal du coffre ouvert. Les coffres de l'appareil restent.
- Synchronisation : chaque coffre de l'appareil garde son lien avec le serveur ; un coffre relié à aucun coffre du serveur alors que le compte en a déjà demande de choisir entre « Envoyer ce coffre comme nouveau coffre » et « Utiliser sur cet appareil ».
- Synchronisation : un bandeau en haut de la liste des comptes signale qu'elle attend une action. Après une session expirée ou fermée depuis un autre appareil, il propose « Se connecter » ou « Rester déconnecté » ; pour le mot de passe principal du fichier du serveur ou une erreur, « Résoudre » ouvre l'écran du compte. Il reste affiché pendant les nouvelles tentatives et disparaît dès qu'une synchronisation aboutit.

### Changed

- Remplissage automatique : un compte n'est plus proposé parce que le nom de l'application ressemble à son site ; seuls les comptes du site vérifié ou liés à l'application (`androidapp://`) le sont.
- « Utiliser un autre fichier » n'est plus proposé dans la fenêtre de remplissage automatique, et son message dit où retrouver le coffre.
- Synchronisation : un nom déjà pris sur le serveur crée le coffre sous un nom numéroté ; un serveur occupé (`429`, `503`) est réessayé plus tard, avec un délai qui double à chaque refus, sans être signalé comme une erreur.
- Le verrouillage pour inactivité tient compte du clavier, de la molette et de la saisie dans les formulaires, et repart à chaque déverrouillage.
- Synchronisation : un appareil qui n'a fait que recevoir des modifications ne renvoie plus le coffre fusionné au serveur (chaque synchronisation créait une nouvelle version que les autres appareils retéléchargeaient).
- « Utiliser sur cet appareil » (coffre récupéré depuis le compte) active la synchronisation.
- Synchronisation : une déconnexion demandée la met en pause sans rien demander, et la connexion suivante la reprend aussitôt, en envoyant les modifications faites entre-temps.
- Politique de confidentialité 1.1 : avec la synchronisation activée, le serveur voit les moments où l'application est ouverte (vérification de la version).

### Fixed

- Après la connexion, l'écran « Compte et synchronisation » n'avait plus de bouton retour.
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

### Security

- Android : la biométrie est demandée à chaque déverrouillage. La clé du Keystore n'est plus déverrouillée une fois pour toute la vie du processus : elle n'est utilisable que pour une opération, après l'invite du système liée au déchiffrement.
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
