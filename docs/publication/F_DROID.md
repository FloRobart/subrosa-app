# Publication sur F-Droid

SubRosa est publiée sur F-Droid comme Econoris, avec la CI commune [FloRobart/github-ci](https://github.com/FloRobart/github-ci/blob/main/flutter/README.md#f-droid) : **F-Droid publie l'APK de la GitHub Release, signé avec la clé de release de SubRosa**. La CI n'envoie rien à F-Droid : le robot de F-Droid repère chaque nouveau tag `vX.Y.Z`, reconstruit l'application depuis le code source avec la recette [`fdroid/fr.subrosa.app.yml`](../../fdroid/fr.subrosa.app.yml), compare son build à l'APK de la release, signature mise à part, puis publie cet APK s'ils sont identiques. Sinon, cette version n'est pas publiée sur F-Droid, et rien d'autre ne change.

# Ce que le dépôt doit garantir

- **Une release signée** : les secrets `ANDROID_*` du dépôt ([`SIGNATURE_ANDROID.md`](SIGNATURE_ANDROID.md)). F-Droid vérifie que l'APK est signé par la clé déclarée dans `AllowedAPKSigningKeys`.
- **Une release reproductible** : la CI construit l'APK dans l'image du serveur de build de F-Droid (`registry.gitlab.com/fdroid/fdroidserver:buildserver-trixie`), dans son dossier de build (`/home/vagrant/build/fr.subrosa.app`, d'après l'`applicationId` de `android/app/build.gradle.kts`), avec la version de Flutter de `pubspec.yaml`. Un build Flutter dépend de son dossier et de la version de Java : construit ailleurs, l'APK ne serait jamais identique à celui de F-Droid.
- **Un build sans aucune option** : F-Droid lance `flutter build apk --release`, sans `--dart-define`. Les adresses des serveurs de production sont donc les valeurs par défaut de `lib/config/app_config.dart` (`https://api.floraccess.florobart.fr` et `https://api.subrosa.florobart.fr`), et aucun fichier `.env` n'est embarqué.
- **La version de Flutter fixée** dans `pubspec.yaml` (`environment: flutter: 3.44.0`) et le `pubspec.lock` commité : la recette installe cette version et lance `flutter pub get --enforce-lockfile`.
- **Le NDK de cette version de Flutter** dans la recette (`ndk: 28.2.13676358` pour Flutter 3.44.0) : le plugin Argon2 natif (`packages/argon2_ffi`) compile du C. Changer de version de Flutter peut demander de changer aussi cette ligne.
- **Aucun binaire précompilé et aucune dépendance non libre.** Le scanner de F-Droid refuse les `.jar`, `.aar`, `.so`, `.dll`... présents dans les sources (sauf le `gradle-wrapper.jar` connu) et les dépendances propriétaires. Les bibliothèques précompilées de `packages/kdbx/` (utilisées par ses tests seulement) sont supprimées par `scandelete` avant le scan. L'état des licences est dans [`fdroid/README.md`](../../fdroid/README.md).
- **Pas de bloc de dépendances chiffré** : `dependenciesInfo { includeInApk = false }` dans `android/app/build.gradle.kts`.
- **La fiche de l'application** dans `fastlane/metadata/android/<langue>/` : `title.txt`, `short_description.txt` (80 caractères au plus, sans point final), `full_description.txt`, `images/icon.png`, `images/phoneScreenshots/1.png`, `2.png`…, et la note de chaque version dans `changelogs/<versionCode>.txt`.

# Activer F-Droid dans la CI

Dans le dépôt GitHub (Settings → Secrets and variables → Actions), créer le secret **`F_DROID_ENABLE`** avec la valeur `true`, en plus des quatre secrets `ANDROID_*` de la signature :

- la clé de signature devient obligatoire : sans elle, le run s'arrête avant de publier quoi que ce soit ;
- après le build, la CI reconstruit l'application comme F-Droid (copie neuve, sans la clé), puis compare les deux APK avec `apksigcopier`, l'outil de F-Droid. S'ils diffèrent, le run s'arrête : aucune GitHub Release que F-Droid refuserait.

Le résumé du run affiche aussi l'empreinte SHA-256 du certificat de la clé de release : c'est la valeur de `AllowedAPKSigningKeys`.

# Inscrire l'application (une seule fois)

Après la première version finale signée (`v1.0.0`, `versionCode` `1000000`) :

1. Compléter [`fdroid/fr.subrosa.app.yml`](../../fdroid/fr.subrosa.app.yml) :
   - `commit` : le hash complet du commit du tag `v1.0.0` ;

     ```bash
     git rev-parse 'v1.0.0^{commit}'
     ```

   - `AllowedAPKSigningKeys` : l'empreinte SHA-256 affichée dans le résumé du run qui a publié `v1.0.0` (minuscules, sans `:`).
2. Créer un compte sur [gitlab.com](https://gitlab.com).
3. Forker [fdroid/fdroiddata](https://gitlab.com/fdroid/fdroiddata), et y créer une branche nommée `fr.subrosa.app`.
4. Y écrire `metadata/fr.subrosa.app.yml`, avec le contenu de `fdroid/fr.subrosa.app.yml` (`fdroid rewritemeta fr.subrosa.app` en retire les commentaires).
5. Pousser la branche : la CI du fork vérifie le fichier et construit l'application. Corriger jusqu'à ce qu'elle passe.
6. Ouvrir une merge request vers `fdroid/fdroiddata`, intitulée `New App: fr.subrosa.app`, en cochant la liste de contrôle du modèle (application libre, dépendances libres, pas de binaire, pas de pistage), et répondre aux questions des relecteurs. Le tag `v1.0.0` ne doit pas être déplacé : publier une nouvelle version s'il faut corriger les sources.

Une fois la merge request acceptée, la première version arrive sur F-Droid en quelques jours.

# Tester la recette avant de la soumettre

Facultatif mais recommandé : reproduire ce que fera F-Droid, avec `fdroidserver` (`pip install fdroidserver`, ou le conteneur Docker de F-Droid).

```bash
git clone https://gitlab.com/fdroid/fdroiddata.git
```

```bash
cp <dépôt subrosa-app>/fdroid/fr.subrosa.app.yml fdroiddata/metadata/fr.subrosa.app.yml
```

```bash
cd fdroiddata
```

```bash
fdroid readmeta
```

```bash
fdroid lint fr.subrosa.app
```

```bash
fdroid build -v -l fr.subrosa.app
```

`fdroid build` clone le dépôt au commit de la recette, applique `prebuild`, lance le scanner, puis compile avec la version de Flutter de `pubspec.yaml`.

# Versions suivantes

Rien à faire dans fdroiddata : la CI écrit la version dans `pubspec.yaml` (`version: 1.1.0+1001000`), crée le tag et la GitHub Release, puis le robot de F-Droid (`AutoUpdateMode: Version`, `UpdateCheckMode: Tags`) lit la version et le `versionCode` dans le `pubspec.yaml` du nouveau tag et ajoute lui-même le bloc `Builds`. Les release candidates (`v1.1.0-rc.1`) ne vont jamais sur F-Droid.

À faire pour chaque version : la note de version de la fiche, `fastlane/metadata/android/fr-FR/changelogs/<versionCode>.txt` et `en-US/changelogs/<versionCode>.txt`. Le `versionCode` vaut `X × 1 000 000 + Y × 1 000 + Z` : `1001000.txt` pour `1.1.0`, `1002003.txt` pour `1.2.3`.

# Pièges connus

- `flutter pub get --enforce-lockfile` échoue si le `pubspec.lock` ne correspond pas au `pubspec.yaml` ou a été généré avec une autre version de Flutter : lancer `flutter pub get` avec la version de Flutter du `pubspec.yaml`, puis commiter le `pubspec.lock`.
- `flutter pub get` doit réussir hors de toute configuration locale : pas de dépendance `path:` hors du dépôt, pas de dépôt pub privé.
- Aucun script de build ne doit télécharger de binaire précompilé : le plugin Argon2 compile à partir des sources incluses, et Gradle ne récupère que les dépendances libres d'Android depuis les dépôts Maven déclarés.
- Retirer l'application de F-Droid se fait par une merge request dans fdroiddata : `F_DROID_ENABLE` à `false` ne fait qu'arrêter la vérification de la CI.
