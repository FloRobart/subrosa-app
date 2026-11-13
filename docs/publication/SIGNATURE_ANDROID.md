# Signature de la version Android

Une application Android doit être signée pour être installée, et **toutes ses mises à jour doivent être signées avec la même clé** : Android refuse une mise à jour signée autrement, l'utilisateur devrait désinstaller puis réinstaller, en perdant son coffre. La clé est donc un engagement sur toute la vie de l'application.

Jusqu'ici, `android/app/build.gradle.kts` signait la version release avec la clé de debug d'Android Studio (point H4 de l'audit de sécurité) : une clé publique, au mot de passe connu de tous. Le fichier lit maintenant une clé dédiée depuis `android/key.properties`.

# Comment ça marche

- `android/key.properties` (jamais commité) donne le chemin du keystore et ses mots de passe. Quand le fichier existe, le build release est signé avec cette clé.
- Quand il n'existe pas, le build release est **laissé non signé** et Gradle affiche un avertissement. C'est le cas sur les serveurs de F-Droid, qui compilent l'application eux-mêmes et la signent avec leur propre clé. Un APK non signé ne s'installe pas et ne peut pas être envoyé sur Google Play.
- Le build release active `isMinifyEnabled` et `isShrinkResources` : le code et les ressources inutilisés sont retirés, le reste est obscurci. Les classes que les plugins atteignent par leur nom sont conservées par `android/app/proguard-rules.pro` (et `res/raw/keep.xml` pour l'icône du service de remplissage automatique). Après un changement de plugin, tester un build release sur un appareil : biométrie, remplissage automatique, sélecteur de fichiers.

# Générer le keystore (une seule fois)

`keytool` est fourni avec le JDK (celui d'Android Studio convient : `<dossier d'Android Studio>/jbr/bin/keytool`).

```bash
keytool -genkey -v \
  -keystore ~/subrosa-upload-keystore.jks \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -alias upload
```

- `-validity 10000` : 10 000 jours, soit plus de 27 ans. Google Play exige une validité au-delà d'octobre 2033.
- `-alias upload` : le nom de la clé dans le keystore, repris dans `keyAlias`.
- `keytool` demande un mot de passe pour le keystore, puis un pour la clé (le même est accepté), puis le nom et l'organisation : ces informations sont visibles dans le certificat, mettre au moins le nom de l'auteur.

Le keystore est à ranger **en dehors du dépôt** (le dossier personnel, un gestionnaire de mots de passe qui accepte les fichiers), pas dans `android/`.

# Remplir `android/key.properties`

```bash
cp android/key.properties.example android/key.properties
```

```properties
storeFile=/home/<utilisateur>/subrosa-upload-keystore.jks
storePassword=<mot de passe du keystore>
keyAlias=upload
keyPassword=<mot de passe de la clé>
```

Un chemin relatif dans `storeFile` est résolu depuis le dossier `android/`. Les quatre valeurs sont obligatoires : le build release échoue avec un message clair si l'une manque.

Vérifier que git ignore bien le fichier et le keystore (la commande ne doit rien afficher) :

```bash
git status --short android/key.properties '*.jks'
```

# Compiler et vérifier la signature

```bash
cp .env.release .env
```

```bash
flutter build apk --release
```

```bash
flutter build appbundle --release
```

Vérifier la clé qui a signé l'APK (`apksigner` est dans `build-tools` du SDK Android) :

```bash
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

Le `SHA-256` affiché doit être celui du certificat du keystore :

```bash
keytool -list -v -keystore ~/subrosa-upload-keystore.jks -alias upload
```

# Pourquoi la clé ne doit jamais être perdue ni commitée

- **Perdue** : plus aucune mise à jour ne peut être publiée pour les utilisateurs existants. Sur Google Play, si la signature est déléguée à Google (voir [`PLAY_STORE.md`](PLAY_STORE.md)), la clé locale n'est qu'une *clé d'upload* et Google peut en enregistrer une nouvelle sur demande ; hors Play (APK distribué directement), il n'y a aucun recours.
- **Commitée ou partagée** : quiconque possède le keystore et ses mots de passe peut publier une « mise à jour » de SubRosa acceptée par les appareils, c'est-à-dire un gestionnaire de mots de passe piégé. `android/key.properties`, `*.jks` et `*.keystore` sont ignorés par `.gitignore` (à la racine et dans `android/.gitignore`). Ne jamais forcer leur ajout, ne jamais les coller dans une issue, un ticket ou une CI publique.

Conserver au moins deux copies du keystore et de ses mots de passe, à deux endroits différents et chiffrés (par exemple dans le coffre SubRosa de l'auteur, et sur un support hors ligne).
