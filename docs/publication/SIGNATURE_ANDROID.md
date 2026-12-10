# Signature de la version Android

Une application Android doit être signée pour être installée, et **toutes ses mises à jour doivent être signées avec la même clé** : Android refuse une mise à jour signée autrement, l'utilisateur devrait désinstaller puis réinstaller, en perdant son coffre. La clé est donc un engagement sur toute la vie de l'application.

SubRosa est signée comme Econoris, par la CI commune [FloRobart/github-ci](https://github.com/FloRobart/github-ci/blob/main/flutter/README.md#signature) : **une seule clé de release** signe l'APK de la GitHub Release, que F-Droid publie tel quel ([`F_DROID.md`](F_DROID.md)), et l'AAB envoyé à Google Play ([`PLAY_STORE.md`](PLAY_STORE.md)). Un utilisateur peut ainsi passer d'une source à l'autre sans désinstaller l'application.

# Comment ça marche

- `android/key.properties` (jamais commité) donne le chemin du keystore et ses mots de passe. Quand le fichier existe, `android/app/build.gradle.kts` signe le build release avec cette clé.
- Quand il n'existe pas, le build release est **signé avec la clé de debug** et Gradle affiche un avertissement. Il s'installe sur un téléphone, mais aucun store ne l'accepte. C'est le cas sur les serveurs de F-Droid, qui reconstruisent l'application sans la clé pour vérifier qu'elle est identique à l'APK de la GitHub Release, signature mise à part.
- La CI écrit elle-même `android/key.properties` et le keystore, `android/app/release-keystore.jks`, à partir des secrets du dépôt, juste avant son build. Ensuite, elle vérifie que l'APK n'est pas resté signé avec la clé de debug, et affiche dans le résumé du run l'empreinte SHA-256 du certificat, que demande F-Droid (`AllowedAPKSigningKeys`).
- Le build release active `isMinifyEnabled` et `isShrinkResources` : le code et les ressources inutilisés sont retirés, le reste est obscurci. Les classes que les plugins atteignent par leur nom sont conservées par `android/app/proguard-rules.pro` (et `res/raw/keep.xml` pour l'icône du service de remplissage automatique). Après un changement de plugin, tester un build release sur un appareil : biométrie, remplissage automatique, sélecteur de fichiers.

# Créer la clé (une seule fois)

`keytool` est fourni avec le JDK (celui d'Android Studio convient : `<dossier d'Android Studio>/jbr/bin/keytool`).

```bash
keytool -genkeypair -v -keystore release-keystore.jks -storetype PKCS12 -keyalg RSA -keysize 4096 -validity 10000 -alias release
```

- `-validity 10000` : 10 000 jours, soit plus de 27 ans. Google Play exige une validité au-delà d'octobre 2033.
- `-alias release` : le nom de la clé dans le keystore, la valeur du secret `ANDROID_KEY_ALIAS`.
- `keytool` demande un mot de passe, puis le nom et l'organisation : ces informations sont visibles dans le certificat, mettre au moins le nom de l'auteur. Dans un keystore PKCS12, le mot de passe de la clé est celui du keystore.

**La sauvegarder**, avec son mot de passe, hors du dépôt : gestionnaire de mots de passe et copie hors ligne. Sans elle, plus aucune mise à jour sur GitHub ni sur F-Droid, sauf à changer d'`applicationId` et à faire réinstaller l'application.

# Donner la clé à la CI

Ajouter quatre secrets au dépôt GitHub (Settings → Secrets and variables → Actions). Ils vont ensemble : la CI échoue s'il n'y en a qu'une partie.

| Secret | Valeur |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Le fichier, encodé : `base64 --wrap=0 release-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | Mot de passe du keystore |
| `ANDROID_KEY_ALIAS` | Alias de la clé : `release` avec la commande ci-dessus |
| `ANDROID_KEY_PASSWORD` | Mot de passe de la clé, le même que celui du keystore pour un keystore PKCS12 |

Sans ces secrets, la CI attache à la GitHub Release un APK signé avec la clé de debug. Avec le secret `F_DROID_ENABLE` à `true` ou le secret `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`, ils deviennent obligatoires : le run s'arrête avant toute publication.

# Signer un build sur son poste

Facultatif : la CI signe chaque release. Pour tester un APK signé avec la clé de release :

```bash
cp android/key.properties.example android/key.properties
```

```properties
storeFile=release-keystore.jks
storePassword=<mot de passe du keystore>
keyAlias=release
keyPassword=<mot de passe de la clé>
```

Un chemin relatif dans `storeFile` est résolu depuis le dossier `android/app/` : copier le keystore dans `android/app/release-keystore.jks`, comme le fait la CI, ou donner un chemin absolu. Les quatre valeurs sont obligatoires : le build release échoue avec un message clair si l'une manque.

Vérifier que git ignore bien le fichier et le keystore (la commande ne doit rien afficher) :

```bash
git status --short android/key.properties '*.jks'
```

Compiler, sans `--dart-define` pour viser les serveurs de production comme la CI :

```bash
flutter build apk --release
```

Vérifier la clé qui a signé l'APK (`apksigner` est dans `build-tools` du SDK Android) :

```bash
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

Le `SHA-256` affiché doit être celui du certificat du keystore :

```bash
keytool -list -v -keystore release-keystore.jks -alias release
```

# Pourquoi la clé ne doit jamais être perdue ni commitée

- **Perdue** : plus aucune mise à jour ne peut être publiée pour les utilisateurs existants, ni sur GitHub, ni sur F-Droid, ni sur Google Play (où la clé est importée : voir [`PLAY_STORE.md`](PLAY_STORE.md)). Il n'y a aucun recours.
- **Commitée ou partagée** : quiconque possède le keystore et ses mots de passe peut publier une « mise à jour » de SubRosa acceptée par les appareils, c'est-à-dire un gestionnaire de mots de passe piégé. `android/key.properties`, `*.jks` et `*.keystore` sont ignorés par `.gitignore` (à la racine et dans `android/.gitignore`). Ne jamais forcer leur ajout, ne jamais les coller dans une issue, un ticket ou les journaux d'une CI : seuls les secrets chiffrés de GitHub les reçoivent.

Conserver au moins deux copies du keystore et de son mot de passe, à deux endroits différents et chiffrés (par exemple dans le coffre SubRosa de l'auteur, et sur un support hors ligne).
