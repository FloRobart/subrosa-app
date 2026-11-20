# Changelog

Toutes les modifications notables de SubRosa sont consignées dans ce fichier.

Le format suit [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) et le projet respecte le [versionnage sémantique](https://semver.org/lang/fr/). Le numéro de build Android (`versionCode`) est le nombre après le `+` dans `pubspec.yaml` ; il augmente de un à chaque version publiée et nomme le fichier `fastlane/metadata/android/*/changelogs/<versionCode>.txt`.

## [Unreleased]

### Added

- Écran d'accueil : liste des « Coffres de cet appareil », pour rouvrir un coffre du stockage privé après avoir utilisé un autre fichier.

### Changed

- Remplissage automatique : un compte n'est plus proposé parce que le nom de l'application ressemble à son site ; seuls les comptes du site vérifié ou liés à l'application (`androidapp://`) le sont.
- « Utiliser un autre fichier » n'est plus proposé dans la fenêtre de remplissage automatique, et son message dit où retrouver le coffre.
- Synchronisation : un nom déjà pris sur le serveur crée le coffre sous un nom numéroté ; un serveur occupé (`429`, `503`) est réessayé plus tard, avec un délai qui double à chaque refus.
- Le verrouillage pour inactivité tient compte du clavier, de la molette et de la saisie dans les formulaires, et repart à chaque déverrouillage.

### Fixed

- Verrouiller pendant un enregistrement pouvait écrire un coffre dont tous les mots de passe étaient vides : le verrouillage attend désormais la fin de l'enregistrement.
- Après la suppression définitive de la corbeille, les comptes supprimés disparaissaient du fichier sans trace : une nouvelle corbeille est créée.
- Un fichier enregistré par la fenêtre de remplissage automatique ou par un autre logiciel KeePass n'est plus écrasé : ses changements sont fusionnés avant l'écriture.
- Une interruption pendant l'écriture ne fait plus oublier le coffre au démarrage : le fichier est remplacé en une seule étape.
- Un changement enregistré juste avant le verrouillage n'est plus considéré comme synchronisé.
- Le mot de passe principal redemandé (export, biométrie, récupération) n'est plus amputé de ses espaces.
- Le message de suppression d'un dossier déjà dans la corbeille annonce une suppression définitive.
- Windows Hello : l'option « biométrie seule », refusée par Windows, empêchait d'activer le déverrouillage biométrique.
- Les fichiers AES-KDF enregistrés par SubRosa sont de nouveau lisibles par KeePass 2.x (nombre de tours enregistré en UInt64).

### Security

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
