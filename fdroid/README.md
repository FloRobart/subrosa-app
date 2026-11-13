# F-Droid

Ce dossier contient le fichier de métadonnées de SubRosa pour F-Droid, `fr.subrosa.app.yml`. Il est gardé ici pour être versionné avec l'application, mais **F-Droid ne le lit pas depuis ce dépôt** : il doit être copié dans le dépôt [fdroiddata](https://gitlab.com/fdroid/fdroiddata), sous `metadata/fr.subrosa.app.yml`, par une merge request. La marche à suivre complète est dans [`docs/publication/F_DROID.md`](../docs/publication/F_DROID.md).

Ce que F-Droid lit bien **depuis ce dépôt**, au commit du tag indiqué dans le fichier :

- les textes et images de `fastlane/metadata/android/` (titre, descriptions, icône, bannière, captures d'écran, notes de version) ; ils remplacent `Summary` et `Description` du fichier yml ;
- `.env.release`, copié vers `.env` avant la compilation (étape `prebuild`) ;
- le code, compilé par F-Droid lui-même avec Flutter 3.44.0 (`srclibs: flutter@3.44.0`), puis signé avec la clé de F-Droid. Le build release n'est donc pas signé par `android/key.properties`, qui n'existe pas sur leurs serveurs : `android/app/build.gradle.kts` laisse alors l'APK non signé, c'est voulu.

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

Aucune dépendance propriétaire : pas de services Google, pas de SDK de statistiques, de publicité ni de rapport de plantage (`android/app/build.gradle.kts` et `pubspec.yaml` n'en déclarent aucun).

Les seuls fichiers binaires du dépôt sont `android/gradle/wrapper/gradle-wrapper.jar` (admis par F-Droid) et les bibliothèques précompilées `packages/kdbx/*.so|*.dll|*.dylib`, qui ne servent qu'aux tests du paquet vendorisé : le fichier yml les supprime avant le scanner (`scandelete`).

## Mettre à jour le fichier pour une nouvelle version

1. Monter `version:` dans `pubspec.yaml` (`0.2.0+2` : le nombre après le `+` est le `versionCode`, il augmente de un à chaque publication).
2. Ajouter l'entrée dans `CHANGELOG.md` et créer `fastlane/metadata/android/*/changelogs/<versionCode>.txt`.
3. Créer le tag `v<version>` (`v0.2.0`).
4. Avec `AutoUpdateMode: Version` et `UpdateCheckMode: Tags`, le robot de F-Droid détecte le tag et ajoute lui-même le bloc `Builds` ; sinon, ajouter le bloc à la main dans fdroiddata, en copiant le précédent avec `versionName`, `versionCode` et `commit` mis à jour, puis `CurrentVersion` et `CurrentVersionCode`.
