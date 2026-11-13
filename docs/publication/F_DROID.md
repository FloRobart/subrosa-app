# Publication sur F-Droid

F-Droid est un catalogue de logiciels libres qui **compile lui-même** chaque application à partir de ses sources, sur ses serveurs, puis la signe avec sa propre clé. Rien n'est envoyé à F-Droid : on lui indique où est le code, à quel commit, et comment le compiler, dans un fichier de métadonnées du dépôt [fdroiddata](https://gitlab.com/fdroid/fdroiddata). Ce fichier est prêt dans [`fdroid/fr.subrosa.app.yml`](../../fdroid/fr.subrosa.app.yml).

# Ce que F-Droid attend du dépôt de l'application

- **Un dépôt git public** avec un tag par version publiée : `v0.1.0` pour `0.1.0+1`. Le fichier yml pointe sur ce tag (`commit: v0.1.0`) et le robot de F-Droid détecte les suivants grâce à `UpdateCheckMode: Tags ^v[0-9]+\.[0-9]+\.[0-9]+$`.
- **Une compilation reproductible depuis les sources**, sans rien qui manque dans le dépôt :
  - `.env.release` est commité (exception dans `.gitignore`) et copié vers `.env` par l'étape `prebuild`, parce que `pubspec.yaml` embarque `.env` comme asset et que le build échouerait sans lui. Il ne contient que les URL publiques de production : ce ne sont pas des secrets, l'application les contient de toute façon.
  - Les paquets vendorisés `packages/kdbx` et `packages/argon2_ffi` sont dans le dépôt ; le second compile son code C avec le NDK indiqué dans le yml (`ndk: 28.2.13676358`, la version que demande Flutter 3.44.0).
  - Flutter est fourni par F-Droid (`srclibs: flutter@3.44.0`) : la version doit être exactement celle de `pubspec.yaml` (`environment: flutter: 3.44.0`). Changer de version de Flutter = changer les deux.
- **Aucun binaire précompilé et aucune dépendance non libre.** Le scanner de F-Droid refuse les `.jar`, `.aar`, `.so`, `.dll`... présents dans les sources (sauf le `gradle-wrapper.jar` connu) et les dépendances propriétaires. Les bibliothèques précompilées de `packages/kdbx/` (utilisées par ses tests seulement) sont supprimées par `scandelete` avant le scan. L'état des licences est dans [`fdroid/README.md`](../../fdroid/README.md).
- **Une signature absente** : `android/key.properties` n'existe pas chez F-Droid, le build release est donc laissé non signé (voir `android/app/build.gradle.kts`) et F-Droid le signe. Les builds de F-Droid et de Google Play ne sont pas interchangeables sur un même appareil.
- **Les textes de la fiche** dans `fastlane/metadata/android/<langue>/` : F-Droid les lit depuis le dépôt au tag de la version (titre, descriptions, icône, bannière, captures, notes de version `changelogs/<versionCode>.txt`).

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

`fdroid build` clone le dépôt au tag, applique `prebuild`, lance le scanner, puis compile avec le Flutter de `srclibs`. Le résultat attendu est `unsigned/fr.subrosa.app_1.apk`.

# Soumettre

1. Créer et pousser le tag de la version :

    ```bash
    git tag v0.1.0
    ```

    ```bash
    git push origin v0.1.0
    ```

2. Créer un fork de [fdroiddata](https://gitlab.com/fdroid/fdroiddata) sur GitLab, y ajouter `metadata/fr.subrosa.app.yml` (le contenu de `fdroid/fr.subrosa.app.yml`, sans les commentaires : `fdroid rewritemeta fr.subrosa.app` les retire) dans une branche `fr.subrosa.app`.
3. Ouvrir une **merge request** vers fdroiddata, titre « New app: SubRosa (fr.subrosa.app) », en cochant la liste de contrôle du modèle (application libre, dépendances libres, pas de binaire, pas de pistage). La CI de fdroiddata lance `fdroid lint` et un build de vérification.
4. Répondre aux relecteurs : ils demandent souvent une précision de licence, le retrait d'un fichier, ou une modification de la recette. Le dépôt de l'application peut changer entre-temps, mais le tag `v0.1.0` ne doit pas être déplacé : publier un `v0.1.1` s'il faut corriger les sources.
5. Une fois fusionnée, l'application apparaît dans le catalogue au cycle de build suivant (quelques jours à quelques semaines).

# Versions suivantes

1. `pubspec.yaml` : `version: 0.2.0+2` (le `+n` augmente toujours).
2. `CHANGELOG.md` + `fastlane/metadata/android/*/changelogs/2.txt`.
3. Tag `v0.2.0` poussé.
4. Le robot de F-Droid (`AutoUpdateMode: Version`) ouvre lui-même la merge request avec le nouveau bloc `Builds` ; vérifier qu'elle passe. Si Flutter a changé de version, modifier `srclibs` dans la recette (et le `ndk` si Flutter en demande un autre).

# Pièges connus

- Un fichier déclaré dans `pubspec.yaml` (`assets:`) et absent du dépôt casse le build : c'est le rôle de `.env.release`.
- `flutter pub get` doit réussir hors de toute configuration locale : pas de dépendance `path:` hors du dépôt, pas de dépôt pub privé.
- Les builds de F-Droid sont faits sur Debian stable, sans accès réseau pendant la compilation après `pub get` : aucun script ne doit télécharger quoi que ce soit (le plugin Argon2 compile à partir des sources incluses).
- Une CI GitHub qui crée les tags à la place de l'auteur convient, tant que le tag correspond au commit où `pubspec.yaml` porte la version.
