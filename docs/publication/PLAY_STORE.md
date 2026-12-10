# Publication sur Google Play

Liste de contrôle pour la Play Console (<https://play.google.com/console>). Les réponses ci-dessous sont déduites du code de l'application (manifeste, `lib/`, `pubspec.yaml`) et de la politique de confidentialité : si une fonctionnalité change, les revoir.

# Avant de commencer

- [ ] La politique de confidentialité est **publiée** sur le site de SubRosa (<https://subrosa.florobart.fr/confidentialite/>, le contenu de `PRIVACY_POLICY.md`) : c'est l'URL de `lib/config/legal_links.dart` (`LegalLinks.privacyPolicyUrl`). Google Play la demande et refuse une application de cette catégorie sans elle.
- [ ] La clé de release existe et ses quatre secrets `ANDROID_*` sont dans le dépôt GitHub ([`SIGNATURE_ANDROID.md`](SIGNATURE_ANDROID.md)).
- [ ] Au moins deux captures d'écran par langue dans `fastlane/metadata/android/*/images/phoneScreenshots/` (voir le README de ce dossier).

La version, le `versionCode` et les adresses des serveurs de production ne demandent rien : la CI écrit la version dans `pubspec.yaml` (`1.0.0+1000000`, le `versionCode` valant `X × 1 000 000 + Y × 1 000 + Z`), et une release construite sans `--dart-define` vise les serveurs de production de `lib/config/app_config.dart`, en `https`.

# L'App Bundle

Google Play n'accepte que le format AAB. Avec les secrets de signature, la CI ([FloRobart/github-ci](https://github.com/FloRobart/github-ci/blob/main/flutter/README.md#google-play)) attache à chaque GitHub Release `subrosa-app-vX.Y.Z.apk` et `subrosa-app-vX.Y.Z.aab`, signés avec la clé de release. Vérifier que l'APK fonctionne sur un appareil avant d'envoyer le bundle : biométrie, remplissage automatique, import et export de fichier, synchronisation.

La **première version** est envoyée à la main, avec l'AAB attaché à la GitHub Release de la version finale `v1.0.0` (pas une release candidate : elle a le même `versionCode` que sa version finale, que la CI ne pourrait plus envoyer). Les versions suivantes sont envoyées par la CI, une fois le secret `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` créé : voir la marche à suivre de github-ci (compte de service Google Cloud invité dans la Play Console). Un compte développeur personnel récent doit d'abord passer par un test fermé : régler alors l'option `google-play-track: alpha` de la CI le temps d'avoir accès à la production.

# Signature : importer la clé de release

Par défaut, la Play Console fait signer l'application par une clé que Google génère lui-même (*Play App Signing*). Les utilisateurs ne pourraient alors pas passer de Google Play à F-Droid ou à la GitHub Release, ni l'inverse, sans désinstaller l'application, et donc sans perdre leur coffre local.

Pour garder une seule signature partout, **à la création de l'application** : *Play App Signing* → utiliser une autre clé → exporter et importer une clé depuis un Java KeyStore, avec l'outil PEPK fourni par la Play Console, et y donner la clé de release de [`SIGNATURE_ANDROID.md`](SIGNATURE_ANDROID.md). Ce choix est définitif.

# Fiche Play Store

Textes prêts dans `fastlane/metadata/android/fr-FR/` et `en-US/` (titre, description courte ≤ 80 caractères, description complète ≤ 4 000 caractères), icône 512 × 512 (`images/icon.png`) et bannière 1 024 × 500 (`images/featureGraphic.png`). Ils peuvent être envoyés avec `fastlane supply` ou collés à la main.

- **Catégorie** : Outils (ou Productivité).
- **Coordonnées** : l'adresse email de contact de la politique de confidentialité.
- **Politique de confidentialité** : l'URL publique ci-dessus.

# Contenu de l'application (déclarations)

## Accès à l'application

« Toutes les fonctionnalités sont accessibles sans identifiants » n'est pas exact si le testeur de Google veut voir la synchronisation : fournir des instructions (« Créer un coffre, puis Paramètres > Compte et synchronisation ; le code de connexion est envoyé par email ») ou déclarer que le compte est optionnel et que le reste est accessible sans. Le plus simple : déclarer que l'application fonctionne entièrement sans compte, et expliquer en une phrase que le compte sert seulement à la synchronisation.

## Annonces

**Non**, l'application ne contient aucune publicité.

## Classification du contenu (questionnaire IARC)

Répondre « non » à toutes les questions (violence, sexualité, langage, substances, jeux d'argent, achats, interactions entre utilisateurs, partage de position). L'application ne comporte aucun contenu généré par d'autres utilisateurs. Classification attendue : **PEGI 3 / Tous publics**.

## Audience cible et contenu

- Tranche d'âge : **18 ans et plus** (ou 13 et plus) ; l'application ne s'adresse pas aux enfants et n'est pas conçue pour eux. Ne pas cocher de tranche en dessous de 13 ans, ce qui déclencherait les exigences « Familles ».
- « Votre application est-elle attrayante pour les enfants ? » : **Non**.

## Applications d'actualité, COVID-19, applications gouvernementales, prêts

Non concernée.

## Sécurité des données (*Data safety*)

C'est le formulaire le plus important. Réponses honnêtes d'après le code, compte optionnel inclus (le formulaire demande de déclarer tout ce que l'application *peut* collecter, même pour une fonctionnalité optionnelle).

**Questions générales**

| Question | Réponse | Pourquoi |
| --- | --- | --- |
| L'application collecte-t-elle ou partage-t-elle des données utilisateur ? | **Oui** | Avec le compte optionnel, l'adresse email est envoyée à FlorAccess et le fichier chiffré au serveur de synchronisation. |
| Toutes les données collectées sont-elles chiffrées en transit ? | **Oui** | HTTPS obligatoire : `AppConfig.requireHttpsInRelease` refuse les URL non `https`. |
| Les utilisateurs peuvent-ils demander la suppression de leurs données ? | **Oui** | Suppression du coffre depuis l'application (*Compte et synchronisation > Coffres sur le serveur > Supprimer du serveur*, purge 30 jours après) ; indiquer aussi l'adresse email de contact pour le compte FlorAccess. Fournir l'URL de la politique de confidentialité comme page expliquant la suppression. |

**Types de données** (ne cocher que ceux-ci)

| Type de données | Collectée | Partagée | Traitement éphémère | Obligatoire ou facultative | Finalité |
| --- | --- | --- | --- | --- | --- |
| Informations personnelles > **Adresse e-mail** | Oui | Non | Non | **Facultative** (compte optionnel) | Gestion du compte (connexion par code envoyé par email). |
| Fichiers et documents > **Fichiers et documents** | Oui | Non | Non | **Facultative** (synchronisation optionnelle) | Fonctionnalités de l'application (copie chiffrée du coffre sur le serveur de synchronisation, pour la retrouver sur un autre appareil). Le serveur ne peut pas lire le fichier. |

Ne **pas** déclarer : identifiants de l'appareil, position, contacts, historique, données d'utilisation, diagnostics, informations financières, santé, messages, photos, audio. L'application n'en collecte aucun : aucun SDK de statistiques ni de rapport de plantage, aucun journal en release (`Logger.root.level = Level.OFF`, `LogInterceptor` en debug seulement).

Précisions :

- Le mot de passe principal et le contenu du coffre ne sont **pas** collectés : seul le fichier chiffré transite, et Google demande de déclarer ce qui est envoyé hors de l'appareil, d'où « Fichiers et documents ».
- « Partagée » = transmise à un tiers. FlorAccess et SubRosa API sont les serveurs de l'auteur, pas des tiers : **Non** partout.
- Le service de remplissage automatique ne transmet rien hors de l'appareil : rien à déclarer.
- Les données stockées uniquement sur l'appareil (préférences, coffre local, clé biométrique) n'entrent pas dans le formulaire.

## Fonctionnalités de sécurité (« Pratiques de sécurité »)

- Chiffrement en transit : **Oui**.
- Mécanisme de suppression : **Oui**.
- Engagement envers la *Google Play Families Policy* : non concerné.
- Examen de sécurité indépendant : non (sauf si réalisé).

## Déclaration des autorisations

Le manifeste ne déclare que `INTERNET` et `USE_BIOMETRIC` : aucune des deux n'est une autorisation « sensible » demandant une déclaration spéciale. Aucune autorisation de stockage (`file_picker` passe par le sélecteur du système), aucune `QUERY_ALL_PACKAGES`, aucun SMS, aucun accès en arrière-plan à la position. Le **service de remplissage automatique** (`android.service.autofill.AutofillService`) n'est pas une autorisation : l'utilisateur l'active dans les réglages Android. Rien à remplir dans « Autorisations sensibles ».

## Informations sur les applications financières, de santé, gouvernementales

Non concernée. Un gestionnaire de mots de passe n'entre pas dans les catégories réglementées de Google Play.

# Mise en production

1. Créer la version dans *Production* (ou d'abord *Tests internes*, conseillé pour vérifier l'installation depuis le Play Store).
2. Envoyer `subrosa-app-v1.0.0.aab`, attaché à la GitHub Release `v1.0.0`.
3. Coller les notes de version (`fastlane/metadata/android/fr-FR/changelogs/1000000.txt`, max 500 caractères).
4. Vérifier que la fiche, la classification, l'audience, la sécurité des données et la politique de confidentialité sont toutes « terminées » dans le tableau de bord.
5. Envoyer en révision. La première revue d'un gestionnaire de mots de passe peut prendre plusieurs jours.

Rien à taguer : la CI a créé le tag `v1.0.0` et sa GitHub Release, le même tag que F-Droid reconstruit ([`F_DROID.md`](F_DROID.md)).
