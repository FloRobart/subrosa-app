# Changelog

Toutes les modifications notables de SubRosa sont consignées dans ce fichier.

Le format suit [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) et le projet respecte le [versionnage sémantique](https://semver.org/lang/fr/). Le numéro de build Android (`versionCode`) est le nombre après le `+` dans `pubspec.yaml` ; il augmente de un à chaque version publiée et nomme le fichier `fastlane/metadata/android/*/changelogs/<versionCode>.txt`.

## [Unreleased]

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
