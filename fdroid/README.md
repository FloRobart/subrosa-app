# F-Droid

Ce dossier contient le fichier de métadonnées de SubRosa pour F-Droid, `fr.subrosa.app.yml`, écrit d'après le modèle de [FloRobart/github-ci](https://github.com/FloRobart/github-ci/blob/main/flutter/README.md#f-droid), comme pour Econoris. Il est gardé ici pour être versionné avec l'application, mais **F-Droid ne le lit pas depuis ce dépôt** : il doit être copié dans le dépôt [fdroiddata](https://gitlab.com/fdroid/fdroiddata), sous `metadata/fr.subrosa.app.yml`, par une merge request. La marche à suivre complète est dans [`docs/publication/F_DROID.md`](../docs/publication/F_DROID.md).

## Ce que F-Droid publie

F-Droid publie **l'APK de la GitHub Release**, signé avec la clé de release de SubRosa, et non un APK signé par F-Droid :

1. la CI construit l'APK de chaque version finale dans l'image et le dossier de build de F-Droid (`/home/vagrant/build/fr.subrosa.app`), le signe avec la clé de release et l'attache à la GitHub Release (`subrosa-app-vX.Y.Z.apk`) ;
2. avec le secret `F_DROID_ENABLE` à `true`, elle reconstruit l'application comme F-Droid, sans la clé, et vérifie avec `apksigcopier` que les deux APK sont identiques, signature mise à part : sinon, rien n'est publié ;
3. le robot de F-Droid repère le nouveau tag `vX.Y.Z`, reconstruit l'application avec la recette, la compare à l'APK de la release (`Binaries`), vérifie sa signature (`AllowedAPKSigningKeys`), puis publie cet APK.

Un même appareil peut donc passer de la GitHub Release à F-Droid (et à Google Play, si la même clé y est importée) sans désinstaller l'application.

Ce que F-Droid lit **depuis ce dépôt**, au commit du tag :

- les textes et images de `fastlane/metadata/android/` (titre, descriptions, icône, bannière, captures d'écran, notes de version `changelogs/<versionCode>.txt`) ;
- la version et le `versionCode` de `pubspec.yaml` (`version: 1.0.0+1000000`), écrits par la CI (`UpdateCheckData`) ;
- la version de Flutter de `pubspec.yaml` (`environment: flutter: 3.44.0`), que l'étape `prebuild` installe ;
- le code, compilé avec `flutter build apk --release`, sans aucune option : les adresses des serveurs de production sont les valeurs par défaut de `lib/config/app_config.dart`.

## Que des logiciels libres

F-Droid n'accepte que des applications dont **toutes** les dépendances sont des logiciels libres, et son scanner refuse les binaires précompilés et les dépendances propriétaires (services Google, SDK de statistiques ou de publicité...). État des lieux, vérifié dans `pubspec.yaml` et dans les fichiers `LICENSE` des paquets :

| Dépendance | Licence |
| --- | --- |
| SubRosa | GPL-3.0 (`COPYING.md`) |
| `packages/kdbx` (copie du paquet `kdbx` d'AuthPass, avec correctifs) | GPL-3.0 |
| `packages/argon2_ffi` (copie du plugin `argon2_ffi` d'AuthPass, avec correctifs) | MIT ; l'implémentation de référence d'Argon2 qu'il embarque est CC0 1.0 ou Apache 2.0 |
| `argon2_ffi_base`, `flutter_riverpod`, `dio`, `freezed_annotation`, `flutter_dotenv`, `file_picker`, `uuid`, `synchronized` | MIT |
| `flutter_secure_storage` | BSD |
| `go_router`, `shared_preferences`, `local_auth`, `path_provider`, `url_launcher`, `package_info_plus`, `json_annotation`, `intl`, `path`, `crypto`, `collection`, `logging` (paquets Flutter et Dart) | BSD-3-Clause |
| `clock` | Apache 2.0 |
| `flutter_autofill_service` (Kee Vault Ltd) | **AGPL-3.0**. Compatible avec la GPL-3.0 (article 13 des deux licences), et acceptée par F-Droid. |
| Flutter lui-même | BSD-3-Clause |

Aucune dépendance propriétaire : pas de services Google, pas de SDK de statistiques, de publicité ni de rapport de plantage (`android/app/build.gradle.kts` et `pubspec.yaml` n'en déclarent aucun). `android/app/build.gradle.kts` retire aussi de l'APK la liste chiffrée des dépendances que le plugin Android y ajoute pour Google (`dependenciesInfo { includeInApk = false }`) : F-Droid la refuse.

Les seuls fichiers binaires du dépôt sont `android/gradle/wrapper/gradle-wrapper.jar` (admis par F-Droid) et les bibliothèques précompilées `packages/kdbx/*.so|*.dll|*.dylib`, qui ne servent qu'aux tests du paquet vendorisé et ne sont jamais embarquées dans l'APK : la recette les supprime avant le scanner (`scandelete`).

## Différences avec le modèle de github-ci

La recette suit le modèle de github-ci, avec trois ajouts propres à SubRosa :

- `ndk: 28.2.13676358` : le plugin Argon2 natif (`packages/argon2_ffi`) compile du C avec le NDK. C'est la version que demande Flutter 3.44.0 (`flutter.ndkVersion`), celle que la CI utilise pour l'APK de la release : à changer avec la version de Flutter.
- `scandelete` des bibliothèques de test de `packages/kdbx`, en plus de `.pub-cache`.
- `Categories` : `Password & 2FA` (gestionnaires de mots de passe) et `Security`.

## Nouvelle version

Rien à faire dans ce fichier : la CI écrit la version dans `pubspec.yaml`, crée le tag `vX.Y.Z` et la GitHub Release, puis le robot de F-Droid (`AutoUpdateMode: Version`) ajoute lui-même le bloc `Builds` de la nouvelle version dans fdroiddata. Seule la note de version est à écrire, dans `fastlane/metadata/android/*/changelogs/<versionCode>.txt` (`1001000.txt` pour `1.1.0`, voir `docs/publication/F_DROID.md`).
