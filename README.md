# SubRosa

SubRosa est un gestionnaire de mots de passe simple et sécurisé, compatible avec le format **KeePass** (`.kdbx`). Il est pensé pour quelqu'un qui n'y connaît rien en informatique : un mot de passe principal, des comptes, des dossiers, et c'est tout. Le fichier KeePass produit s'ouvre aussi dans KeePassDX, KeePassXC ou KeePass.

# Table des matières

<details>
<summary>Expand contents</summary>

- [SubRosa](#subrosa)
- [Table des matières](#table-des-matières)
- [Présentation](#présentation)
- [Fonctionnalités](#fonctionnalités)
- [Sécurité](#sécurité)
- [Technologies utilisées](#technologies-utilisées)
- [Installation](#installation)
  - [Prérequis](#prérequis)
  - [Configuration des environnements](#configuration-des-environnements)
  - [Lancer en développement](#lancer-en-développement)
  - [Compiler](#compiler)
- [Linux et Windows](#linux-et-windows)
- [Version web](#version-web)
  - [Ce que garde le navigateur](#ce-que-garde-le-navigateur)
  - [Sécurité de la version web](#sécurité-de-la-version-web)
  - [Différences avec l'application](#différences-avec-lapplication)
  - [Développer la version web](#développer-la-version-web)
  - [Déployer la version web](#déployer-la-version-web)
- [Architecture](#architecture)
- [Thèmes](#thèmes)
- [Synchronisation](#synchronisation)
- [Remplissage automatique (Android)](#remplissage-automatique-android)
- [Publication](#publication)
- [Auteur](#auteur)
- [Report de bug et suggestions](#report-de-bug-et-suggestions)
- [License](#license)

</details>

# Présentation

SubRosa garde les comptes (identifiant, mot de passe, site, notes et champs supplémentaires) dans un fichier chiffré au format KeePass 4. Par défaut, le fichier est nommé `subrosa_keepass_<date de création>.kdbx` et rangé dans le stockage privé de l'application, inaccessible aux autres applications et exclu des sauvegardes Android. L'utilisateur peut aussi ouvrir un fichier KeePass existant.

Android est la cible principale, Linux et Windows sont également supportés.

# Fonctionnalités

- [x] Création d'un coffre protégé par un mot de passe principal (un estimateur du type zxcvbn refuse les mots de passe trop faciles à deviner)
- [x] Ouverture d'un fichier KeePass existant (copie dans le stockage privé sur téléphone, utilisation en place sur ordinateur)
- [x] Comptes : ajout, modification, suppression (corbeille KeePass), champs supplémentaires, notes
- [x] Historique d'un compte : anciennes valeurs à consulter ou à copier, restauration d'une version précédente
- [x] Dossiers : création, renommage, suppression, fil d'Ariane
- [x] Recherche par nom, identifiant ou site
- [x] Générateur de mots de passe (longueur, majuscules, chiffres, symboles)
- [x] Copie du mot de passe effacée automatiquement du presse-papiers
- [x] Verrouillage automatique (arrière-plan, inactivité) et déverrouillage biométrique
- [x] Thèmes clair / sombre / système, et thèmes personnalisés au format JSON
- [x] Icônes des sites à la place de la première lettre des comptes (optionnel, désactivé par défaut)
- [x] Options avancées de KeePass (fonction de dérivation de clé, chiffrement)
- [x] Export d'une copie du fichier, changement du mot de passe principal
- [x] Remplissage automatique des autres applications et navigateurs (Android 10+), avec comparaison des sites par la Public Suffix List
- [x] Compte optionnel (FlorAccess) et synchronisation optionnelle avec `subrosa-api`
- [x] Version web (<https://app.subrosa.florobart.fr>) avec un compte : le coffre est téléchargé chiffré, ouvert et modifié dans le navigateur, puis renvoyé au serveur ; rien n'en reste dans le navigateur
- [ ] TOTP (volontairement hors périmètre)

# Sécurité

- **Format** : KeePass 4, chiffrement AES-256 (ou ChaCha20), flux interne ChaCha20, compression gzip.
- **Dérivation de clé** : Argon2id par défaut (64 Mio, 10 itérations, parallélisme 2), au moins aussi robuste que les réglages par défaut de KeePassDX. Argon2d et AES-KDF restent disponibles pour les fichiers existants. L'implémentation native d'Argon2 (plugin `argon2_ffi`) est utilisée dès qu'elle est disponible et vérifiée (voir ci-dessous), et la dérivation tourne dans un isolate pour ne pas figer l'interface.
- **Moteur KeePass** : copie du paquet `kdbx` d'AuthPass dans `packages/kdbx`, avec un correctif pour les fichiers Argon2id (voir `packages/kdbx/SUBROSA_PATCHES.md`).
- **Argon2 natif** : le plugin `argon2_ffi` est lui aussi vendorisé, dans `packages/argon2_ffi` (voir `packages/argon2_ffi/SUBROSA_PATCHES.md`). La version publiée (1.0.0+2) ne gère que Argon2d et Argon2i dans son code C : pour Argon2id, elle renvoyait le contenu d'un tampon non initialisé, c'est-à-dire une clé fausse et un coffre illisible par les autres clients KeePass. Le correctif passe par la fonction `argon2_hash` de l'implémentation de référence (type et version respectés) et renvoie une erreur plutôt qu'une clé fausse. Par prudence, l'application vérifie aussi au démarrage que la bibliothèque native calcule les mêmes empreintes Argon2d et Argon2id que l'implémentation Dart pure ; sinon elle utilise cette dernière.
- **Mémoire** : les mots de passe sont gardés chiffrés en mémoire (`ProtectedValue`). Au verrouillage, une fois l'enregistrement en cours terminé, la clé dérivée, les valeurs protégées des comptes, la clé du flux interne et le matériel de clé des identifiants sont remplis de zéros avant d'être abandonnés. La bibliothèque Argon2 native efface la clé composite qu'elle reçoit et sa propre copie de la clé dérivée. Ce qui ne peut pas être effacé reste en mémoire jusqu'au passage du ramasse-miettes : les chaînes Dart déjà affichées par les écrans (mots de passe, notes) et les copies de la clé dérivée faites par le paquet `argon2_ffi_base`. Le verrouillage en arrière-plan part d'un minuteur dès la mise en pause. Sur Android, une alarme du système le double : Android gèle un processus quelques secondes après sa sortie de l'écran, ce qui arrête le minuteur, et l'alarme réveille le processus pour verrouiller le coffre. Cette alarme est inexacte (une alarme exacte demande une permission réservée aux horloges et aux agendas) : elle peut arriver quelques minutes après le délai.
- **Stockage** : fichier dans le stockage privé de l'application, `allowBackup="false"`, écriture atomique avec sauvegarde de la version précédente (`.bak`). Les écritures d'un même fichier sont sérialisées (un verrou par fichier, un nom de fichier temporaire unique à chaque écriture) et le fichier n'est marqué enregistré qu'une fois l'écriture terminée. Cette sauvegarde est supprimée après un changement de mot de passe principal ou de paramètres de dérivation, pour ne laisser aucune copie ouvrable avec l'ancien secret. Les noms de fichiers venant de l'extérieur (sélecteur de fichiers, serveur) sont assainis avant d'être écrits dans le stockage privé. Sur Linux et macOS, le dossier et les fichiers sont lisibles par leur propriétaire seulement (0700/0600) ; sur Windows, le coffre est rangé sous `%LOCALAPPDATA%` (profil local, non itinérant) ; un fichier externe qui est un lien symbolique est écrit à sa cible, le lien est conservé. La copie temporaire laissée par le sélecteur de fichiers après un import est supprimée.
- **Mot de passe principal** : un nouveau mot de passe principal fait au moins 8 caractères et doit résister à un estimateur du type zxcvbn (`lib/utils/password_strength.dart`), qui compte les essais d'un attaquant au lieu des sortes de caractères : mots de passe, mots et prénoms courants (français et anglais, avec majuscules, chiffres à la place de lettres ou à l'envers), suites de touches des claviers AZERTY et QWERTY, suites, répétitions, dates. Un mot de passe trouvé en moins de 10^8 essais (environ un jour pour qui a volé le fichier) est refusé, avec la raison. Seul un nouveau mot de passe est contrôlé : un coffre existant s'ouvre avec le sien. Limite : les listes ne contiennent qu'un millier de mots, contre des dizaines de milliers chez un attaquant ; un mot qu'elles ne contiennent pas est compté comme des lettres au hasard.
- **Mot de passe redemandé** : exporter une copie du fichier, changer les paramètres de dérivation, activer ou désactiver le déverrouillage biométrique et supprimer le coffre de l'appareil demandent de ressaisir le mot de passe principal. Utiliser un autre fichier met fin au déverrouillage biométrique du coffre quitté : coffre ouvert, le mot de passe principal est demandé ; depuis l'écran verrouillé, l'invite biométrique confirme. Sans déverrouillage biométrique, rien n'est demandé : le fichier et son lien avec le serveur sont conservés, et un mot de passe oublié ne doit pas enfermer l'utilisateur dans ce coffre. Un changement de mot de passe principal qui n'a pas pu être écrit est annulé : le coffre garde le mot de passe que l'utilisateur connaît. Les paramètres Argon2 ne descendent pas sous 32 Mio et 2 itérations, et une mémoire au-delà de 256 Mio demande une confirmation (un téléphone avec peu de mémoire ne pourrait plus ouvrir le fichier).
- **Biométrie** : sur Android, la clé composite du coffre est chiffrée par une clé du Keystore propre à SubRosa, utilisable pour une seule opération après une biométrie forte (classe 3) : c'est le système qui affiche l'invite, liée au déchiffrement lui-même, **à chaque déverrouillage**, même si l'application est restée ouverte. Rien ne reste déchiffré entre deux déverrouillages, l'application ne peut pas lire la valeur sans l'invite, et la clé devient inutilisable si les empreintes enrôlées changent (le déverrouillage biométrique se désactive alors, à réactiver après ouverture par mot de passe). Sur Windows et Linux, le stockage sécurisé de la plateforme (DPAPI, service de secrets) ne peut pas être lié à la biométrie : l'authentification est demandée avant la lecture.
- **Écran** : captures d'écran interdites et application masquée dans les applications récentes (Android, désactivable).
- **Presse-papiers** : le secret copié est marqué sensible puis effacé après le délai choisi. Sur Android 13+, il n'apparaît pas dans l'aperçu du presse-papiers ; sur Windows, il est exclu de l'historique (Win+V) et du presse-papiers cloud ; sur Linux, il porte l'indice `x-kde-passwordManagerHint` que respectent les gestionnaires de presse-papiers comme Klipper. Sur Android, l'effacement est programmé deux fois : sur un minuteur du processus, à l'heure tant que le processus tourne, et sur une alarme du système, qui a encore lieu quand l'application a été gelée ou fermée (balayée des applications récentes, par exemple) ; l'alarme peut arriver quelques minutes après le délai.
- **Serveur** : la synchronisation n'envoie jamais le fichier KeePass lui-même, mais une **enveloppe** chiffrée sur l'appareil autour du fichier (`lib/data/services/security/vault_envelope_service.dart`) : AES-256-GCM, clé dérivée du mot de passe principal (et du fichier-clé) par Argon2id avec des paramètres fixés par l'application, ceux d'un coffre par défaut (64 Mio, 10 itérations), et un sel propre au coffre, nonce aléatoire à chaque envoi, taille bourrée à un multiple de 64 Kio. Le serveur ne voit donc ni l'en-tête KeePass (qui indique en clair les paramètres de dérivation choisis), ni la taille exacte, ni deux envois identiques, et un vol de sa base donne des enveloppes aussi dures à forcer qu'un fichier aux paramètres par défaut. Un fichier dont l'utilisateur a renforcé la dérivation est mieux protégé que son enveloppe, dont les paramètres restent fixes : avec un mot de passe principal faible, c'est l'enveloppe qui cède la première. La clé de l'enveloppe est dérivée une fois par session (moins d'une seconde sur un ordinateur récent, davantage sur un téléphone) et effacée au verrouillage ; le sel est mémorisé sur l'appareil pour que tous les appareils gardent la même clé. Le serveur ne connaît jamais le mot de passe principal. L'application se méfie aussi du serveur : taille du fichier téléchargé plafonnée (32 Mio), paramètres de dérivation lus dans l'en-tête bornés avant tout calcul, version du coffre qui ne peut que croître (un retour à une version plus ancienne est refusé), numéro de version scellé dans chaque enveloppe (le serveur ne peut pas faire passer une ancienne enveloppe pour la dernière version, et sa réponse à un envoi doit décrire le même coffre à la version attendue), fichier d'un autre coffre refusé, aucune redirection HTTP suivie (le jeton n'est jamais renvoyé vers un autre hôte), et une version release refuse de démarrer si `AUTH_URL` ou `SYNC_URL` n'est pas en `https`. Les octets envoyés viennent toujours d'un enregistrement frais du coffre ouvert : une modification enregistrée pendant un envoi reste marquée « à envoyer » et déclenche une nouvelle synchronisation. Quand le fichier du serveur et celui de l'appareil ont deux mots de passe principaux différents, l'application fusionne les comptes puis demande lequel conserver (celui changé le plus récemment est proposé) ; la clé biométrique et la sauvegarde `.bak` suivent ce choix.
- **Compte** : le jeton de connexion en attente et l'adresse email sont dans le stockage sécurisé de la plateforme, jamais dans les préférences en clair ; un jeton de connexion non confirmé est oublié au démarrage suivant de l'application (jamais par la fenêtre du remplissage automatique, qui peut s'ouvrir pendant que l'utilisateur va lire son code de connexion). « Paramètres > Compte et synchronisation > Supprimer mon compte » supprime définitivement les coffres du serveur, puis le compte FlorAccess, après le mot de passe principal du coffre ouvert ; les coffres de l'appareil ne sont pas touchés.
- **Écrans internes** : l'activité principale, exportée parce qu'elle est le lanceur, ignore tout ce qu'une autre application peut mettre dans l'intent qui la lance (lien profond, route initiale, mode d'arrière-plan, moteur en cache), et l'écran de choix du remplissage automatique ne s'ouvre que dans la fenêtre du remplissage.
- **Journaux** : une version release n'écrit rien dans le journal système (les journaux de l'application ne sont actifs qu'en debug). Ceux du plugin de remplissage automatique, qui nommeraient chaque application et chaque site où un formulaire est ouvert, sont coupés dans tous les cas (`android/app/src/main/resources/tinylog.properties`).
- **Confidentialité** : aucune mesure d'audience, aucune publicité, aucun rapport de plantage, aucun SDK tiers. La [politique de confidentialité](PRIVACY_POLICY.md) ([english](PRIVACY_POLICY.en.md)) décrit ce qui est traité, où, combien de temps et comment le supprimer ; elle est accessible depuis « Paramètres > À propos », avec la version, la licence, le code source et le texte de la licence.
- **Icônes des sites** : désactivées par défaut ; l'application les propose une fois en haut du coffre, puis dans « Paramètres > Icônes des sites ». Le site d'un compte vient de son adresse, sinon de son titre quand c'est un nom de domaine, sinon de son application Android (`com.github.android` donne `github.com`). L'icône est demandée directement au site, sans serveur intermédiaire : sa page d'accueil (balises `<link rel="icon">` et `apple-touch-icon`, `lib/utils/html_icon_links.dart`), puis `/favicon.ico`. Les requêtes passent par un client HTTP distinct de celui du compte (aucun jeton, aucun cookie), en HTTPS seulement, avec une identité de navigateur générique qui ne nomme pas l'application. Les redirections sont suivies à la main, vers des sites publics en HTTPS seulement ; une adresse IP, `localhost` ou un nom de réseau privé (`.local`, `.lan`, `.home.arpa`…) n'est jamais contacté. Chaque réponse est plafonnée (512 Kio, 15 secondes), quatre images au plus sont essayées par site et quatre sites au plus sont interrogés en même temps. L'image est décodée par le moteur de Flutter, qui refuse ce qui n'est pas une image ; sa taille est lue avant le décodage (16 à 4096 pixels, proportions d'une icône). L'application ne garde et n'affiche qu'une copie réencodée en PNG de 128 pixels. Le cache (`lib/data/repositories/website_icons/`) est chiffré en AES-256-GCM avec une clé aléatoire du stockage sécurisé. Le nom de chaque fichier est un HMAC du site, et le nom est authentifié avec le contenu. Sans stockage sécurisé, rien n'est écrit. Une icône est redemandée après 60 jours, un site sans icône après 14 jours, un site injoignable après un jour. Désactiver l'option efface le cache et sa clé. Rien n'est jamais écrit dans le coffre.
- **Remplissage automatique** : le site annoncé par une application n'est cru que si Android a vérifié que l'application possède ce site, ou si l'application est un navigateur reconnu à sa signature ; savoir ouvrir un lien web ne suffit pas, porter le nom de paquet d'un navigateur non plus. Les signatures connues sont celles de la liste que Google publie pour les gestionnaires de mots de passe (`lib/config/known_browser_certificates.dart`) ; un autre navigateur, par exemple une version de F-Droid, est signalé, et l'utilisateur peut choisir de lui faire confiance : sa signature est alors retenue. Un compte n'est jamais lié au paquet d'un navigateur. Quand aucun compte ne correspond, aucun n'est proposé d'office : la liste complète ne s'ouvre qu'après un avertissement, car une imitation est justement ce qui ne correspond à rien. Un mot de passe enregistré pour un site `https` n'est rempli dans une page `http` qu'après confirmation. Sinon, seuls les comptes liés à l'application elle-même (`androidapp://`) sont proposés, et seulement si Android a lui-même identifié l'application. Un compte n'est jamais proposé parce que le nom de l'application ressemble à son site. Deux sites sont considérés identiques quand ils partagent le même domaine enregistrable selon la Public Suffix List (`assets/public_suffix_list.dat`) : `alice.github.io` et `bob.github.io` sont deux sites différents.

# Technologies utilisées

Même stack technique qu'[Econoris](https://github.com/FloRobart/econoris-app) :

- [Flutter](https://flutter.dev/) 3.44 / Dart 3.12
- [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) (état), [go_router](https://pub.dev/packages/go_router) (navigation), [dio](https://pub.dev/packages/dio) (HTTP), [freezed](https://pub.dev/packages/freezed) et [json_serializable](https://pub.dev/packages/json_serializable) (modèles)
- [kdbx](https://github.com/authpass/kdbx.dart) + [argon2_ffi](https://pub.dev/packages/argon2_ffi) (format KeePass), [hash-wasm](https://github.com/Daninet/hash-wasm) (Argon2 de la version web)
- [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage), [local_auth](https://pub.dev/packages/local_auth), [file_picker](https://pub.dev/packages/file_picker), [path_provider](https://pub.dev/packages/path_provider)
- [flutter_autofill_service](https://pub.dev/packages/flutter_autofill_service) (remplissage automatique Android)

# Installation

## Prérequis

- Flutter 3.44.0 (version fixée dans `pubspec.yaml`)
- Android : SDK Android, NDK et CMake (compilation native d'Argon2), `minSdk` 29
- Linux : `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`, `libsecret-1-dev`
- Windows : Visual Studio avec le workload « Desktop development with C++ »
- Web : Chrome ou Chromium, et Docker pour construire l'image de production

## Configuration des environnements

L'application charge la configuration dans cet ordre de priorité :

1. Valeurs de compilation via `--dart-define` (`--dart-define-from-file=.env`)
2. Valeurs de fallback dans le code (`lib/config/app_config.dart`) : celles de la **production**

La release Android est construite sans `--dart-define`, par la CI comme par F-Droid, qui la recompile depuis le code source. Les valeurs de fallback sont donc celles de la production : `https://api.floraccess.florobart.fr` pour l'authentification et `https://api.subrosa.florobart.fr` pour la synchronisation. Aucun fichier `.env` n'est embarqué dans l'application.

Pour viser les services locaux, copiez `.env.example` vers `.env` (ignoré par git) et passez-le à la compilation avec `--dart-define-from-file=.env`.

La version web lit aussi, à chaque ouverture de la page, le fichier `assets/.env` servi avec elle : ses valeurs remplacent celles de la compilation (voir [Déployer la version web](#déployer-la-version-web)).

Une version release refuse de démarrer si `AUTH_URL` ou `SYNC_URL` n'est pas une URL `https`, sauf la version web servie depuis `localhost`.

Variables supportées (voir `.env.example`) :

- `APP_NAME`
- `AUTH_URL` : serveur d'authentification FlorAccess
- `SYNC_URL` : serveur de synchronisation `subrosa-api`
- `LOCALIZATION`

## Lancer en développement

```bash
flutter pub get
```

```bash
dart run build_runner build
```

```bash
cp .env.example .env
```

```bash
flutter run --dart-define-from-file=.env
```

Les tests et l'analyse statique :

```bash
flutter analyze
```

```bash
flutter test
```

Les tests du paquet KeePass vendorisé :

```bash
cd packages/kdbx && dart pub get && dart test
```

## Compiler

Sans option, un build vise les serveurs de production, comme l'APK publié :

```bash
flutter build apk --release
```

```bash
flutter build linux --release
```

```bash
flutter build windows --release
```

```bash
flutter build web --release --no-web-resources-cdn --pwa-strategy=none
```

Pour viser les services locaux (en debug ou en profile : une version release refuse les URL `http` de `.env.example`) :

```bash
flutter build apk --debug --dart-define-from-file=.env
```

Sans `android/key.properties`, l'APK release est signé avec la clé de debug : il s'installe sur un téléphone, mais aucun store ne l'accepte. Les versions publiées sont signées par la CI (voir [Publication](#publication)).

Toutes les icônes viennent du dessin `branding/subrosa-logo.jpg`. `scripts/generate_icons_from_assets.sh` lance d'abord `scripts/generate_brand_icons.py`, qui écrit `assets/icons/`, l'icône Windows, l'icône du remplissage automatique et les images de la fiche F-Droid. Il lance ensuite `flutter_launcher_icons` pour les icônes Android, classiques, adaptatives et monochromes (icônes à thème d'Android 13+). Pour mettre aussi à jour le site vitrine et l'API :

```bash
python3 scripts/generate_brand_icons.py --vitrine ../subrosa-vitrine --api ../subrosa-api
```

# Linux et Windows

SubRosa se compile et fonctionne sur Linux et Windows avec le même code que sur Android. Trois fonctionnalités restent propres à Android :

- **Déverrouillage biométrique** : sur Windows, il passe par Windows Hello (visage, empreinte ou code PIN de Windows Hello). La clé du coffre y est chiffrée pour le compte Windows (DPAPI) : Windows Hello protège l'application, pas la clé elle-même, que tout programme lancé avec le même compte peut lire. Sur Linux, le plugin `local_auth` n'a pas d'implémentation, l'option n'est donc jamais proposée (le réglage est grisé avec la mention « Aucune biométrie disponible sur cet appareil »).
- **Remplissage automatique** : réservé à Android, la section n'apparaît pas dans les paramètres sur ordinateur.
- **Protection de l'écran** : réservée à Android.

Le verrouillage en arrière-plan se comporte un peu différemment sur ordinateur : la fenêtre qui perd le focus (par exemple pour coller un mot de passe dans un navigateur) ne verrouille pas le coffre ; le minuteur ne part que lorsque la fenêtre est réduite.

## Linux

### Installation

Chaque release attache le paquet Debian `subrosa-app-vX.Y.Z.deb` (amd64). Construit sur Debian 12, il s'installe sur Debian 12 et 13, Ubuntu 24.04 et suivantes :

```bash
sudo apt install ./subrosa-app-vX.Y.Z.deb
```

`apt` installe aussi `libgtk-3-0` et `libsecret-1-0`. L'application est rangée dans `/opt/subrosa/` et se lance par la commande `subrosa` ou depuis le menu des applications. Il n'y a pas de dépôt APT : une nouvelle version s'installe de la même façon, par-dessus l'ancienne.

Le paquet est décrit par deux fichiers du dépôt, la CI y ajoute le bundle de `flutter build linux` (voir [Publication](#publication)) :

- `DEBIAN/control` : le nom du paquet (`subrosa`), ses dépendances à l'exécution (`Depends`) et à la compilation (`Build-Depends: libsecret-1-dev`, sans lequel `flutter_secure_storage` ne se compile pas). Sa `Version` est écrite par la CI à chaque release, comme celle du `pubspec.yaml`.
- `usr/share/applications/fr.subrosa.app.desktop` : l'entrée du menu. Le fichier porte l'identifiant de l'application (`APPLICATION_ID` de `linux/CMakeLists.txt`, donné à GTK par `g_set_prgname`) : c'est par lui que GNOME et KDE, sous Wayland comme sous X11, relient la fenêtre à son icône. L'icône est celle des assets Flutter, installée avec le bundle.

### Compilation

Dépendances (Debian / Ubuntu) :

```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev
```

```bash
flutter build linux --release
```

Sans option, le build vise les serveurs de production (voir [Configuration des environnements](#configuration-des-environnements)).

Le bundle est créé dans `build/linux/x64/release/bundle/` : l'exécutable `subrosa_app`, ses données dans `data/` et ses bibliothèques dans `lib/` (dont `libargon2_ffi_plugin.so`, l'Argon2 natif). Le dossier se copie tel quel ; l'exécutable ne doit pas être déplacé hors du bundle.

### Exécution

- `libsecret-1-0` et un service de secrets (`gnome-keyring` ou KWallet) : le jeton du compte FlorAccess, l'adresse email et le jeton de connexion y sont rangés. Sans trousseau, ou trousseau verrouillé, le coffre s'utilise normalement mais le compte et la synchronisation sont indisponibles ; les écrans de connexion l'expliquent (« Le stockage sécurisé du système est indisponible… »).
- `xdg-desktop-portal` et un backend (`xdg-desktop-portal-gtk` ou `xdg-desktop-portal-kde`) : les dialogues « Ouvrir un fichier KeePass existant », « Exporter une copie du fichier » et « Importer un thème » passent par le portail de bureau. Sans portail, l'application le signale au lieu d'ouvrir le dialogue.

Les fichiers de l'application sont dans `~/.local/share/fr.subrosa.app/` (ou `$XDG_DATA_HOME/fr.subrosa.app/`) : les coffres créés par l'application dans `vaults/` (dossier en 0700, fichiers en 0600), les thèmes importés dans `themes/`, les préférences dans `shared_preferences.json`. Un fichier KeePass ouvert depuis le sélecteur est utilisé en place, là où il se trouve.

## Windows

### Compilation

Prérequis : Visual Studio 2022 avec la charge de travail « Desktop development with C++ » (elle fournit MSVC, CMake et Ninja ; `flutter doctor` doit la voir).

```bash
flutter build windows --release
```

Sans option, le build vise les serveurs de production (voir [Configuration des environnements](#configuration-des-environnements)).

Le programme est créé dans `build\windows\x64\runner\Release\` : `subrosa_app.exe`, `flutter_windows.dll`, les DLL des plugins (dont `argon2_ffi_plugin.dll`) et le dossier `data\`. Le dossier entier doit être copié ; les machines sans Visual Studio ont besoin du « Microsoft Visual C++ Redistributable » 2015-2022.

### Exécution

- Les coffres créés par l'application sont dans `%LOCALAPPDATA%\SubRosa\vaults\` (profil local, qui ne suit pas l'utilisateur sur un domaine). Un fichier KeePass ouvert depuis le sélecteur est utilisé en place.
- Le jeton du compte, l'adresse email et le jeton de connexion sont chiffrés par DPAPI pour la session Windows courante.
- Les thèmes importés et les préférences sont dans `%APPDATA%\Floris Robart\SubRosa\` (le chemin vient des métadonnées de `subrosa_app.exe`).

# Version web

La version web, <https://app.subrosa.florobart.fr>, est la même application compilée pour le navigateur. Elle demande un compte FlorAccess : le coffre vit sur le serveur de synchronisation, et le navigateur n'en garde aucune copie. Tout ce qui touche au coffre se passe dans la page, comme dans l'application : le serveur ne reçoit que l'enveloppe chiffrée (voir [Sécurité](#sécurité)).

1. **Connexion** : un code de connexion est envoyé par email, comme dans l'application.
2. **Vos coffres** : la liste des coffres du compte, le dernier ouvert dans ce navigateur en premier. « Créer un coffre » et « Envoyer un fichier KeePass (.kdbx) » en ajoutent un, qui part au serveur dès qu'il est ouvert.
3. **Ouverture** : le coffre choisi est téléchargé dans son enveloppe, puis l'enveloppe et le fichier KeePass sont ouverts dans la page avec le mot de passe principal.
4. **Modifications** : chaque modification part aussitôt au serveur, avec la même fusion qu'entre deux appareils (voir [Synchronisation](#synchronisation)). La synchronisation ne se désactive pas : c'est le seul moyen pour une modification de survivre à la page.
5. **Fin de la visite** : fermer ou recharger la page oublie le coffre. Si une modification n'est pas encore sur le serveur, le navigateur demande d'abord confirmation. « Paramètres > Fichier KeePass > Télécharger une copie (.kdbx) » enregistre le fichier KeePass sur l'ordinateur, toujours chiffré par le mot de passe principal.

## Ce que garde le navigateur

- **Rien du coffre** : le fichier, l'enveloppe et les clés ne sont que dans la mémoire de la page (`lib/data/repositories/vault_file/vault_file_repository_web.dart`), jamais dans `localStorage`, IndexedDB ou le cache. La version web n'installe pas de service worker.
- **La connexion** : le jeton de session (JWT) et l'adresse email, chiffrés par `flutter_secure_storage` dans `localStorage` avec une clé WebCrypto que le navigateur garde lui aussi. Cela empêche de les lire à l'œil nu, pas à un script qui s'exécuterait dans la page. La session dure jusqu'à la déconnexion ou l'expiration du jeton, comme dans l'application.
- **Les préférences**, dans `localStorage` : thème, délais de verrouillage et d'effacement du presse-papiers, options du générateur, état de la synchronisation du coffre ouvert, et l'identifiant du dernier coffre ouvert, pour le proposer en premier. Le lien avec le serveur est oublié à chaque nouvelle visite (`lib/domain/use_cases/web/web_session_usecase.dart`).
- **La déconnexion** oublie le jeton, le coffre ouvert, son lien avec le serveur et le dernier coffre ouvert. L'adresse email reste, pour pré-remplir la connexion suivante ; « Supprimer mon compte » l'efface. Des modifications pas encore envoyées seraient perdues : l'application prévient avant.
- **Une session qui prend fin sans déconnexion** (jeton expiré, déconnexion depuis un autre appareil) verrouille le coffre ouvert : la personne qui se connecte ensuite dans ce navigateur doit connaître le mot de passe principal pour le revoir.

## Sécurité de la version web

- **Le code vient du serveur, à chaque visite.** C'est le modèle de confiance de toute application web : un serveur compromis pourrait servir un code qui lit le mot de passe principal pendant sa saisie. L'application installée n'a pas ce risque, son code ne change qu'à une mise à jour : pour un usage quotidien, elle reste le meilleur choix.
- **Une faille XSS pourrait lire le jeton de session.** Elle donnerait accès aux enveloppes du compte (les télécharger, les remplacer, les supprimer), jamais à leur contenu sans le mot de passe principal. La parade est la `Content-Security-Policy` de `nginx.conf` : aucun script tiers ni inline (`script-src 'self' 'wasm-unsafe-eval'`), aucune connexion ailleurs qu'aux deux serveurs de SubRosa (`connect-src`), aucun formulaire envoyé, aucune intégration dans une autre page (`frame-ancestors 'none'`). nginx ajoute HSTS, `nosniff`, `Referrer-Policy: no-referrer`, COOP et CORP, demande aux moteurs de recherche de ne pas indexer l'application et ne répond qu'à `GET` et `HEAD`.
- **Argon2id** est calculé par [hash-wasm](https://github.com/Daninet/hash-wasm) (WebAssembly), dans un Web Worker qui laisse la page répondre. La bibliothèque est vendorisée dans `web/argon2/`, avec sa version, son empreinte SHA-256 et sa licence (`web/argon2/VENDORED.md`) : aucun script ne vient d'un CDN. Au premier calcul, l'application vérifie qu'elle obtient les empreintes Argon2d et Argon2id attendues. Si ce n'est pas le cas, si le navigateur bloque WebAssembly ou s'il ne peut pas réserver la mémoire que demande le coffre, un message dit que ce navigateur ne peut pas l'ouvrir : l'implémentation Dart pure, qui prendrait plusieurs dizaines de secondes, n'est jamais utilisée.
- **Le fichier KeePass** est lu et écrit par le même paquet `kdbx` que dans l'application. Dans un navigateur, sa compression gzip passe par `package:archive`, pièces jointes comprises (voir `packages/kdbx/SUBROSA_PATCHES.md`).
- **Les adresses des serveurs** sont lues dans `assets/.env`, servi avec la page (voir [Déployer la version web](#déployer-la-version-web)). Une version release n'accepte que des adresses `https`, sauf quand la page elle-même vient de `localhost`.

## Différences avec l'application

- Pas d'écran d'accueil ni de fichier de l'appareil : un coffre est toujours un coffre du compte. « Ouvrir un autre coffre » remplace « Utiliser un autre fichier » : le coffre fermé reste sur le serveur.
- Absents : déverrouillage biométrique, remplissage automatique, protection de l'écran, import d'un thème, icônes des sites (un site refuse en général de les donner à une autre page) et suppression d'un coffre du serveur, qui se fait depuis l'application. « Supprimer mon compte » reste disponible, et prévient qu'il efface tous les coffres du serveur.
- **Verrouillage** : un onglet masqué (autre onglet, navigateur réduit) compte comme l'application en arrière-plan. Une fenêtre qui perd seulement le focus ne verrouille rien, comme sur ordinateur.
- **Presse-papiers** : un navigateur ne laisse vider le presse-papiers qu'à une page qui a le focus. Si la page ne l'a plus au moment prévu, le mot de passe copié reste dans le presse-papiers. Les protections d'Android et de Windows (aperçu masqué, historique exclu) n'existent pas dans un navigateur.
- **AES-KDF** : un coffre réglé sur cette ancienne dérivation de clé (dans les paramètres avancés, ou par un autre client KeePass) la calcule dans la page elle-même : l'onglet ne répond plus le temps du calcul. Argon2id, le réglage par défaut, passe par le Web Worker.
- **Caractères** : pour les caractères absents de ses polices, Flutter télécharge d'ordinaire des polices de Google Fonts, ce que la CSP interdit. Les emojis et certaines écritures (chinois, arabe…) peuvent donc s'afficher en carrés ; le contenu du coffre n'est pas touché.

## Développer la version web

Avec les services locaux (FlorAccess sur le port 26001, `subrosa-api` sur le port 26102) et le `.env` de [Lancer en développement](#lancer-en-développement) :

```bash
flutter run -d chrome --web-port 26103 --dart-define-from-file=.env
```

Le port 26103 donne l'origine que le `.env.example` de `subrosa-api` autorise (`CORS_ALLOWED_ORIGINS`) ; FlorAccess doit l'autoriser aussi. `flutter run` ne sert ni `nginx.conf` ni sa CSP : une violation de la CSP ne se voit qu'avec l'image Docker.

## Déployer la version web

À chaque release, la CI publie l'image `florobart/subrosa-app` (Docker Hub, et `ghcr.io/florobart/subrosa-app`), construite par le `Dockerfile` : `flutter build web --release --no-web-resources-cdn --pwa-strategy=none`, puis les fichiers servis par nginx, avec un utilisateur non privilégié, sur le port 8080. `docker-compose.yml` la lance durcie (système de fichiers en lecture seule, aucune capacité, réseau sans accès à Internet) ; [`subrosa-wrapper`](../subrosa-wrapper) l'inclut, et [`subrosa-proxy`](../subrosa-proxy) la publie sur `app.subrosa.florobart.fr`.

Le fichier `.env` posé à côté de `docker-compose.yml` est servi aux navigateurs comme `assets/.env` : **il ne doit contenir aucun secret.** Il donne les adresses des serveurs (`AUTH_URL`, `SYNC_URL`) ; sans lui, ce sont celles de production.

Pour construire l'image et l'essayer avec les services locaux, sur <http://localhost:26103> :

```bash
docker build -t subrosa-app:local .
```

```bash
docker run --rm -p 127.0.0.1:26103:8080 --mount type=bind,source="$PWD/.env",target=/usr/share/nginx/html/assets/.env,readonly subrosa-app:local
```

La construction télécharge des images de `dhi.io`, qui demandent un `docker login dhi.io` avec un compte Docker Hub.

Héberger SubRosa avec d'autres serveurs demande aussi son propre `nginx.conf` : la CSP n'autorise que les serveurs de production, et `localhost` quand la page est servie depuis `localhost`. Les deux serveurs doivent enfin autoriser l'origine de la version web : `CORS_ALLOWED_ORIGINS` de `subrosa-api`, et la liste des origines de FlorAccess.

# Architecture

```
lib/
├── config/            ← configuration, constantes, clés de stockage
├── data/
│   ├── models/        ← DTO de l'API et conversions kdbx <-> domaine
│   ├── repositories/  ← fichier du coffre, préférences, thèmes, auth, synchronisation, icônes des sites
│   └── services/      ← kdbx (Argon2 en isolate), session du coffre, sécurité, API, autofill, icônes des sites
├── domain/
│   ├── models/        ← modèles immuables (freezed)
│   └── use_cases/     ← coffre, comptes, dossiers, paramètres, thèmes, auth, sync, autofill
├── routing/           ← routes et redirections selon l'état du coffre
└── ui/                ← écrans (widgets + view_models) et éléments partagés (ui/core)
packages/kdbx/         ← moteur KeePass vendorisé (GPL-3.0)
android/               ← MainActivity, AutofillActivity, canal natif (protection d'écran, presse-papiers, alarmes, signatures)
```

Chaque modification d'un compte ou d'un dossier est enregistrée immédiatement dans le fichier, puis synchronisée quelques secondes plus tard si la synchronisation est activée. Les modifications des autres appareils sont récupérées à chaque ouverture de l'application (voir [Synchronisation](#synchronisation)).

# Thèmes

Les thèmes sont des fichiers JSON (`assets/themes/`). L'utilisateur peut importer le sien depuis « Paramètres > Thème ». Un exemple commenté se trouve dans `assets/themes/example_custom_theme.json` :

```json
{
  "id": "mon_theme_sombre",
  "name": "Mon thème sombre",
  "brightness": "dark",
  "colors": { "seed": "#7C4DFF", "primary": "#B39DFF", "secondary": "#64DDBB", "tertiary": "#F2B84B", "surface": "#15131F", "error": "#FF6B6B" },
  "shape": { "borderRadius": 16 },
  "typography": { "fontFamily": "Roboto" }
}
```

`brightness` vaut `light` ou `dark`. Seule la couleur `seed` est obligatoire ; chacune des autres a un seul rôle :

| Couleur | Rôle | Si elle n'est pas donnée |
| --- | --- | --- |
| `primary` | Action principale d'un écran (« Déverrouiller », « Enregistrer », le bouton +) | Dérivée de `seed` (Material 3) |
| `secondary` | Tout le reste de ce qui s'actionne (liens, interrupteurs, champ actif, boutons des dialogues) et icônes des sections | Dérivée de `seed` (Material 3) |
| `tertiary` | Dossiers | Dérivée de `seed` (Material 3) |
| `error` | Erreurs et suppressions | Rouge |
| `surface` | Fond des écrans | Noir (`#0B0B0D`) ou gris clair (`#F3F3F5`) |

Les cartes, les bordures et les textes sont des gris déduits du fond, jamais des couleurs d'accent : l'interface ne prend pas une teinte unique et les textes restent lisibles dans tous les thèmes. Le texte posé sur une couleur (un bouton, par exemple) est noir ou blanc, selon ce qui se lit le mieux. Les tests vérifient les contrastes des thèmes fournis d'après les seuils des [WCAG](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) (4,5:1 pour un texte, 3:1 pour une icône ou la bordure d'un champ).

# Synchronisation

La synchronisation est optionnelle et passe par un compte FlorAccess et le serveur [`subrosa-api`](../subrosa-api). Elle est proposée une seule fois, par une carte en haut de la liste des comptes (« Activer » ou « Non merci ») ; elle reste ensuite disponible dans « Paramètres > Compte et synchronisation ». « Activer » ouvre la connexion si besoin, puis envoie le coffre, même vide. Si le compte a déjà un coffre sur le serveur, l'écran du compte laisse choisir entre le récupérer ici et envoyer celui-ci en plus, au lieu de créer un second coffre sans prévenir.

Chaque coffre de l'appareil garde son propre lien avec le serveur. Quand l'utilisateur ouvre un autre fichier, le lien du coffre qu'il quitte est mis de côté (sous l'identifiant de son dossier racine) : rouvrir ce coffre plus tard reprend la synchronisation avec le même coffre du serveur, au lieu d'en envoyer une copie. Un coffre relié à aucun coffre du serveur n'est envoyé automatiquement que si le compte n'en a encore aucun ; sinon, un bandeau demande de choisir entre « Envoyer ce coffre comme nouveau coffre » et « Utiliser sur cet appareil » un coffre du serveur. Supprimer du serveur le coffre relié à l'appareil désactive sa synchronisation.

1. **Avant le déverrouillage** (au démarrage, après chaque verrouillage et à chaque retour dans l'application), l'application demande au serveur la version du coffre (`GET /vaults/:id`, quelques centaines d'octets). Si elle est plus récente que la dernière version synchronisée par l'appareil, l'enveloppe est téléchargée tout de suite, toujours scellée : seul le mot de passe principal l'ouvre. L'écran de déverrouillage indique « À jour avec vos autres appareils » ou « Modifications de vos autres appareils récupérées ». Ce sont les numéros de version qui sont comparés, pas des dates : le résultat ne dépend pas de l'horloge des appareils.
2. **Juste après le déverrouillage**, la synchronisation s'exécute : l'enveloppe téléchargée avant le déverrouillage est ouverte et fusionnée sans nouveau téléchargement. Une fenêtre d'ordinateur qui reprend simplement le focus ne déclenche rien.
3. **Après chaque modification**, le fichier chiffré est enfermé dans une enveloppe chiffrée sur l'appareil (voir [Sécurité](#sécurité)) et envoyé au serveur avec la version qu'il connaissait (`If-Match`).
4. Si un autre appareil a envoyé une version entre-temps, le serveur refuse (`409`) : l'application télécharge l'enveloppe du serveur, l'ouvre avec le mot de passe principal, ouvre le fichier qu'elle contient et le **fusionne compte par compte, valeur par valeur** : ce qui n'a changé que d'un côté (un champ, le mot de passe, le dossier…) est gardé. Si la même valeur a changé des deux côtés, la dernière saisie l'emporte, d'après l'horloge des appareils, et l'autre reste dans l'historique du compte ; une valeur supprimée d'un côté mais modifiée de l'autre est gardée. Les comptes créés d'un côté ou de l'autre sont tous gardés. Aucun mot de passe récent n'est écrasé par un fichier plus ancien. Un dossier n'a pas d'historique dans le format KeePass : son dernier nom et son dernier emplacement l'emportent, chacun de son côté, et ce qu'il contient ne compte pas comme un changement du dossier. Un dossier supprimé sur un appareil va donc dans la corbeille de tous, avec les comptes qui y ont été ajoutés entre-temps. Si deux appareils ont créé chacun leur corbeille, les deux sont réunies en une seule. Les réglages que SubRosa n'affiche pas, comme l'Auto-Type de KeePassXC, sont fusionnés aussi. C'est l'historique des comptes qui dit ce que chaque appareil a changé : dans un coffre réglé pour en garder très peu, un champ supprimé peut revenir, mais aucune valeur n'est perdue.
5. Le résultat fusionné est enregistré localement. Il n'est renvoyé au serveur que s'il contient quelque chose que le serveur n'a pas : une modification locale pas encore envoyée, ou le mot de passe principal local que l'utilisateur a choisi de garder. Un appareil qui n'a fait que recevoir des modifications ne crée pas de nouvelle version : sinon chaque appareil en créerait une à chaque ouverture, et aucun ne trouverait jamais le serveur à jour.

Quand la synchronisation s'arrête sur quelque chose que seul l'utilisateur peut régler, un bandeau l'indique en haut de la liste des comptes, et « Résoudre » ouvre l'écran du compte. C'est le cas quand le fichier du serveur a un autre mot de passe principal, souvent changé sur un autre appareil, ou après une erreur, comme un serveur revenu à une version plus ancienne. Le bandeau reste affiché pendant les nouvelles tentatives, pour ne pas disparaître et revenir à chaque déverrouillage. Il s'en va dès qu'une synchronisation aboutit, ou quand la synchronisation est désactivée, le coffre dissocié ou un autre fichier ouvert. Un serveur injoignable ou occupé n'affiche pas de bandeau : la synchronisation réessaie seule, à la prochaine modification, au retour dans l'application ou après le délai demandé par le serveur.

Si la session du compte prend fin sans que l'utilisateur l'ait demandé (jeton expiré, ou refusé par le serveur, par exemple après une déconnexion depuis un autre appareil), le bandeau propose « Se connecter » ou « Rester déconnecté ». Une déconnexion demandée depuis l'écran du compte, comme « Rester déconnecté », met la synchronisation en pause sans rien demander : l'appareil retient que la déconnexion vient de l'utilisateur. La connexion suivante reprend la synchronisation aussitôt et envoie les modifications faites entre-temps.

Sur un nouvel appareil, « Récupérer mon coffre depuis mon compte » mène à « Compte et synchronisation » : toucher la carte d'un coffre, sous « Coffres sur le serveur », le récupère sur l'appareil et active la synchronisation. Une seule fenêtre demande son mot de passe principal, qui ouvre l'enveloppe, puis le fichier, et montre l'étape en cours (téléchargement, déchiffrement, enregistrement) jusqu'à l'ouverture du coffre. Si la récupération échoue, elle explique pourquoi et permet de réessayer sans ressaisir le mot de passe. Si le fichier du serveur a un autre mot de passe principal, l'application le demande. Quand le coffre ouvert sur l'appareil est déjà ce coffre (une copie du même fichier), rien n'est remplacé : il est relié au coffre du serveur et fusionné avec lui, pour ne laisser aucune modification de côté. Si le coffre verrouillé de l'appareil a des modifications jamais envoyées vers ce coffre, l'application prévient avant de télécharger.

# Remplissage automatique (Android)

Activez SubRosa dans « Paramètres > Remplissage automatique » (ou dans les réglages Android). Sur un formulaire de connexion, Android propose « Remplir avec SubRosa » : après déverrouillage, SubRosa propose les comptes dont le site correspond (ou dont l'application correspond, via une adresse `androidapp://<package>` ou un champ `AndroidApp`, comme KeePassDX). Les identifiants saisis dans une autre application peuvent être enregistrés comme nouveau compte ; il est envoyé au serveur avant que la fenêtre se ferme, ou par l'application à sa synchronisation suivante.

Par prudence, SubRosa signale les sites qu'Android n'a pas pu vérifier, et les navigateurs dont il ne connaît pas la signature : « Faire confiance à ce navigateur » la retient une fois pour toutes. Quand aucun compte ne correspond, « Afficher tous les comptes » ouvre le reste du coffre après un avertissement.

# Publication

SubRosa est publiée comme Econoris, par la CI commune [FloRobart/github-ci](https://github.com/FloRobart/github-ci) (`.github/workflows/ci.yml`) : git flow, qualité (`dart format`, `flutter analyze`, `flutter test`, builds Android et Linux de contrôle) à chaque pull request, puis release à chaque merge sur `main`.

- **Version** : la CI calcule la version depuis les commits (Conventional Commits) et l'écrit dans `pubspec.yaml`, avec le `versionCode` Android en build number : `version: 1.0.0+1000000`, le `versionCode` valant `X × 1 000 000 + Y × 1 000 + Z`. La première version est `1.0.0`.
- **GitHub Release** : la CI crée le tag `vX.Y.Z` et la release, avec ses notes, et y attache `subrosa-app-vX.Y.Z.apk` (et `subrosa-app-vX.Y.Z.aab`), signés avec la clé de release, ainsi que `subrosa-app-vX.Y.Z.deb`, le paquet Debian de la version Linux (voir [Linux](#linux)). Le bouton **Run workflow** publie une release candidate (`v1.0.0-rc.1`), en pre-release.
- **F-Droid** : F-Droid reconstruit chaque tag et publie l'APK de la GitHub Release, signé avec la même clé. La CI vérifie avant chaque publication que F-Droid reconstruira un APK identique.
- **Google Play** : l'AAB est envoyé par la CI une fois l'application créée dans la Play Console et le secret `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` ajouté.
- **Version web** : la CI publie l'image Docker `ghcr.io/florobart/subrosa-app` et, avec les secrets Docker Hub, `florobart/subrosa-app`, sous le numéro de version et `latest` (voir [Déployer la version web](#déployer-la-version-web)).

L'APK est construit sans `--dart-define`, dans l'image et le dossier de build de F-Droid : les adresses des serveurs de production sont les valeurs par défaut de `lib/config/app_config.dart`.

Secrets du dépôt GitHub (Settings → Secrets and variables → Actions) :

| Secret | Rôle |
|---|---|
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | Clé de release : voir `docs/publication/SIGNATURE_ANDROID.md`. Sans eux, l'APK de la release est signé avec la clé de debug. |
| `F_DROID_ENABLE` | `true` : clé de release obligatoire et contrôle de reproductibilité pour F-Droid. Voir `docs/publication/F_DROID.md`. |
| `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` | Facultatif : envoi de l'AAB sur Google Play. Voir `docs/publication/PLAY_STORE.md`. |
| `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN` | Compte Docker Hub : téléchargement des images de `dhi.io` sur lesquelles le `Dockerfile` est construit, et publication de l'image sur Docker Hub. Sans eux, l'image de la version web ne se construit pas. |

Ce qui sert à la publication est versionné :

- `PRIVACY_POLICY.md` et `PRIVACY_POLICY.en.md` : la politique de confidentialité, publiée sur le site de SubRosa (<https://subrosa.florobart.fr/confidentialite/>, l'adresse de `lib/config/legal_links.dart`).
- `fastlane/metadata/android/` : les textes de la fiche (`fr-FR`, `en-US`), l'icône, la bannière, les captures d'écran et les notes de version (`changelogs/<versionCode>.txt`, par exemple `1000000.txt` pour `1.0.0`), lus par F-Droid et acceptés par la Play Console.
- `android/key.properties.example` : le modèle de `android/key.properties`, pour signer un build sur son poste. La CI écrit ce fichier elle-même, à partir des secrets.
- `fdroid/fr.subrosa.app.yml` : la recette de F-Droid, à soumettre une fois au dépôt fdroiddata. Voir `fdroid/README.md` et `docs/publication/F_DROID.md`.
- `DEBIAN/control` et `usr/share/applications/fr.subrosa.app.desktop` : le paquet Debian de la version Linux, voir [Linux](#linux).
- `Dockerfile`, `nginx.conf`, `docker-compose.yml` et `web/` : la version web, voir [Version web](#version-web).
- `docs/publication/PLAY_STORE.md` : la liste de contrôle de la Play Console (formulaire de sécurité des données, classification, signature).
- `CHANGELOG.md` : l'historique des versions, au format Keep a Changelog.

# Auteur

SubRosa est un projet open-source développé uniquement par [Floris Robart](https://florobart.github.io/)

# Report de bug et suggestions

Si vous découvrez une erreur, quelle qu'elle soit, cela peut être une faute de frappe ou d'orthographe, une erreur de conception, un bug qui empêche le bon fonctionnement de l'application, ou tout autre problème, merci de me le signaler par email à l'adresse [florobart.github@gmail.com](mailto:florobart.github@gmail.com). Toutes les erreurs, quelle que soit leur nature ou leur importance, seront traitées le plus rapidement possible.

Si vous avez une **suggestion**, une **idée**, une **amélioration**, ou une **demande de fonctionnalité**, merci de me la communiquer par email à l'adresse [florobart.github@gmail.com](mailto:florobart.github@gmail.com). Toutes les suggestions, quelle que soit leur nature ou leur importance, seront étudiées et prises en compte dans la mesure du possible.

# License

SubRosa est un projet open-source sous licence [GNU General Public License v3.0](https://opensource.org/licenses/GPL-3.0).
