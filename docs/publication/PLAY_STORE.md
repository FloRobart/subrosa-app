# Publication sur Google Play

Liste de contrôle pour la Play Console (<https://play.google.com/console>). Les réponses ci-dessous sont déduites du code de l'application (manifeste, `lib/`, `pubspec.yaml`) et de la politique de confidentialité : si une fonctionnalité change, les revoir.

# Avant de commencer

- [ ] La politique de confidentialité est **hébergée à une URL publique** (`PRIVACY_POLICY.md` : GitHub Pages, ou le fichier brut du dépôt) et cette URL est dans `lib/config/legal_links.dart` (`LegalLinks.privacyPolicyUrl`). Google Play la demande et refuse une application de cette catégorie sans elle.
- [ ] `.env.release` contient les URL de production (`https://` obligatoire : une version release refuse de démarrer sinon).
- [ ] Le keystore existe et `android/key.properties` est rempli ([`SIGNATURE_ANDROID.md`](SIGNATURE_ANDROID.md)).
- [ ] `pubspec.yaml` porte la bonne version (`0.1.0+1` : `versionName` 0.1.0, `versionCode` 1 ; le `versionCode` doit augmenter à chaque envoi).
- [ ] `CHANGELOG.md` et `fastlane/metadata/android/*/changelogs/<versionCode>.txt` sont à jour.
- [ ] Au moins deux captures d'écran par langue dans `fastlane/metadata/android/*/images/phoneScreenshots/` (voir le README de ce dossier).

# Compiler l'App Bundle

Google Play n'accepte que le format AAB :

```bash
cp .env.release .env
```

```bash
flutter build appbundle --release
```

Le fichier est dans `build/app/outputs/bundle/release/app-release.aab`. Vérifier que l'APK release fonctionne sur un appareil avant d'envoyer le bundle (`flutter build apk --release`, puis installer `build/app/outputs/flutter-apk/app-release.apk`) : biométrie, remplissage automatique, import et export de fichier, synchronisation.

# Signature : Google Play App Signing et clé d'upload

Pour une nouvelle application, la Play Console impose la **signature par Google Play** (*Play App Signing*) :

- Google génère et conserve la **clé de signature de l'application**, celle qui signe les APK livrés aux utilisateurs.
- La clé locale de `android/key.properties` devient la **clé d'upload** : elle signe l'AAB envoyé à la console, Google vérifie cette signature puis re-signe avec la clé de l'application. Si la clé d'upload est perdue ou compromise, Google peut en enregistrer une nouvelle sur demande (*Configuration > Intégrité de l'application > Demander la réinitialisation de la clé d'upload*).
- À la première publication, choisir « Laisser Google générer la clé de signature de l'application » ; la clé d'upload est enregistrée automatiquement au premier envoi d'un AAB signé.

Conséquence pour F-Droid : les APK de Google Play et ceux de F-Droid sont signés par deux clés différentes ; un utilisateur ne peut pas passer de l'un à l'autre sans désinstaller. C'est normal et attendu, le dire dans la description si besoin.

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
2. Envoyer `app-release.aab`.
3. Coller les notes de version (`fastlane/metadata/android/fr-FR/changelogs/1.txt`, max 500 caractères).
4. Vérifier que la fiche, la classification, l'audience, la sécurité des données et la politique de confidentialité sont toutes « terminées » dans le tableau de bord.
5. Envoyer en révision. La première revue d'un gestionnaire de mots de passe peut prendre plusieurs jours.

Après publication, taguer le commit (`git tag v0.1.0 && git push origin v0.1.0`) : c'est le même tag qui sert à F-Droid ([`F_DROID.md`](F_DROID.md)).
