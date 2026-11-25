# Politique de confidentialité de SubRosa

*Dernière mise à jour : 25 novembre 2026 — version 1.1 de cette politique.*
*[English version](PRIVACY_POLICY.en.md).*

SubRosa est un gestionnaire de mots de passe libre (licence GPL-3.0), compatible avec le format KeePass. Cette politique décrit ce que l'application fait des données qu'elle manipule. Elle est courte parce que l'application en fait peu : **aucune donnée n'est vendue, louée ni partagée** avec qui que ce soit, et **votre mot de passe principal ne quitte jamais votre appareil**.

Le code source est public et vérifiable : <https://github.com/FloRobart/subrosa-app> (`<URL du dépôt à confirmer>`).

# Table des matières

- [Responsable](#responsable)
- [En bref](#en-bref)
- [Données traitées sur votre appareil](#données-traitées-sur-votre-appareil)
- [Données envoyées à des serveurs (compte optionnel)](#données-envoyées-à-des-serveurs-compte-optionnel)
- [Durées de conservation](#durées-de-conservation)
- [Supprimer vos données](#supprimer-vos-données)
- [Permissions Android](#permissions-android)
- [Ce que l'application ne fait pas](#ce-que-lapplication-ne-fait-pas)
- [Enfants](#enfants)
- [Modifications](#modifications)
- [Contact](#contact)

# Responsable

SubRosa est développée et publiée par Floris Robart, développeur indépendant. Contact : [florobart.github@gmail.com](mailto:florobart.github@gmail.com).

# En bref

| | |
| --- | --- |
| Mot de passe principal | Jamais enregistré, jamais transmis. Il ne sert qu'à chiffrer et déchiffrer votre coffre, sur votre appareil. |
| Votre coffre (comptes, mots de passe, notes) | Un fichier KeePass chiffré (`.kdbx`) dans le stockage privé de l'application, exclu des sauvegardes Android. |
| Compte et synchronisation | **Optionnels.** Sans compte, l'application ne se connecte à aucun serveur. |
| Avec un compte | Votre adresse email sert à vous connecter ; le serveur de synchronisation reçoit **uniquement votre coffre enfermé dans une enveloppe chiffrée sur votre appareil**, qu'il ne peut pas lire. |
| Pistage, publicité, statistiques | Aucun. Aucun SDK tiers, aucun rapport de plantage, aucun journal en version publiée. |
| Vente ou partage de données | Jamais. |

# Données traitées sur votre appareil

Tout ce qui suit reste sur votre appareil et n'est envoyé nulle part, sauf la synchronisation optionnelle décrite plus bas.

- **Le coffre.** Vos comptes (identifiant, mot de passe, site, notes, champs supplémentaires, historique des modifications) sont enregistrés dans un fichier au format KeePass 4, chiffré avec AES-256 (ou ChaCha20) à partir d'une clé dérivée de votre mot de passe principal (Argon2id par défaut). Le fichier est rangé dans le stockage privé de l'application : les autres applications ne peuvent pas le lire, et il est exclu des sauvegardes Android et des transferts entre appareils (`allowBackup="false"`). Sur ordinateur, vous pouvez aussi utiliser un fichier KeePass à l'emplacement de votre choix.
- **Le mot de passe principal.** Il n'est jamais enregistré. Il reste en mémoire le temps que le coffre est déverrouillé, et la clé qui en est dérivée est effacée (remplie de zéros) au verrouillage.
- **La clé biométrique (optionnelle).** Si vous activez le déverrouillage biométrique, la clé du coffre est enregistrée chiffrée par une clé du Keystore Android qui n'est utilisable qu'après une empreinte ou une reconnaissance faciale réussie. Elle est supprimée quand vous désactivez l'option, et devient inutilisable si les empreintes enregistrées sur l'appareil changent.
- **Les préférences.** Thème, délais de verrouillage, délai d'effacement du presse-papiers, options du générateur de mots de passe, état de la synchronisation (identifiant et version du coffre sur le serveur, date de la dernière synchronisation). Aucune de ces valeurs n'est un secret.
- **Le compte (optionnel).** Votre adresse email, le jeton de session (JWT) et, le temps d'une connexion, le jeton du code de connexion sont gardés dans le stockage sécurisé de la plateforme (Keystore Android). Un code de connexion non confirmé est oublié au démarrage suivant.
- **Le presse-papiers.** Un mot de passe copié est marqué comme sensible (Android 13 et plus : il n'apparaît pas dans l'aperçu du presse-papiers) puis effacé après le délai que vous avez choisi.
- **Le remplissage automatique (optionnel, Android).** Si vous choisissez SubRosa comme service de remplissage automatique, Android lui indique l'application ou le site web du formulaire à remplir. SubRosa s'en sert uniquement pour vous proposer les comptes correspondants, après déverrouillage ; le compte que vous choisissez est transmis au formulaire par Android. Les identifiants saisis dans une autre application peuvent vous être proposés à l'enregistrement, et ne sont gardés que si vous l'acceptez. Rien de tout cela ne quitte l'appareil.
- **L'écran.** Par défaut, les captures d'écran sont interdites et l'application est masquée dans la liste des applications récentes (désactivable).
- **Les journaux.** La version publiée de l'application n'écrit rien dans le journal système.

# Données envoyées à des serveurs (compte optionnel)

L'application ne se connecte à aucun serveur tant que vous ne créez pas de compte. Si vous le faites, deux serveurs interviennent, toujours en HTTPS (une version publiée de l'application refuse de démarrer avec une adresse non chiffrée). Ils sont exploités par l'auteur de l'application (`<lieu d'hébergement des serveurs à préciser>`) :

- **FlorAccess** (serveur d'authentification, `<URL de production de FlorAccess>`) reçoit votre **adresse email** pour vous envoyer un code de connexion, puis délivre un jeton de session. C'est la seule donnée personnelle transmise. Code source : <https://github.com/FloRobart/FlorAccess_server>.
- **SubRosa API** (serveur de synchronisation, `<URL de production de SubRosa API>`) reçoit **votre coffre enfermé dans une enveloppe chiffrée sur votre appareil** : avant l'envoi, l'application ajoute autour du fichier KeePass une seconde couche de chiffrement (AES-256-GCM, clé dérivée de votre mot de passe principal), de sorte que le serveur ne voit ni le fichier, ni son en-tête, ni sa taille exacte (arrondie à 64 Kio). Il enregistre, pour chaque coffre : votre identifiant d'utilisateur FlorAccess (un numéro), le nom du fichier (par défaut `subrosa_keepass_<date de création>.kdbx`), les octets de l'enveloppe, leur taille et leur empreinte SHA-256, un numéro de version, les dates de création, de modification et de suppression, ainsi que les 10 dernières versions du fichier (pour revenir en arrière après une synchronisation malheureuse). Le serveur **ne connaît ni votre mot de passe principal, ni la clé de chiffrement, ni le contenu du coffre** : il ne peut pas le lire, et une fuite de sa base de données ne livrerait que des enveloppes chiffrées, au moins aussi difficiles à forcer que le fichier lui-même. Son journal d'accès enregistre chaque requête avec au plus votre identifiant d'utilisateur, jamais votre email ; votre adresse IP sert à limiter le nombre de requêtes. Quand la synchronisation est activée, l'application demande aussi au serveur la version du coffre à chaque ouverture et à chaque retour dans l'application : le serveur voit donc à quels moments vous l'utilisez, jamais ce que vous y faites. Code source : <https://github.com/FloRobart/subrosa-api> et <https://github.com/FloRobart/subrosa-database>.

Aucune autre destination : l'application n'appelle aucun autre service.

# Durées de conservation

- **Sur l'appareil** : tant que vous n'avez pas supprimé le coffre ou désinstallé l'application. La session du compte dure jusqu'à la déconnexion ou l'expiration du jeton.
- **Sur le serveur de synchronisation** : un coffre est conservé tant que vous ne le supprimez pas. Un coffre supprimé est gardé **30 jours** (le temps de pouvoir le restaurer), puis définitivement effacé avec ses versions précédentes. Il est effacé plus tôt, en commençant par le plus ancien supprimé, si vous créez un nouveau coffre alors que vous en avez déjà 20 sur le serveur en comptant les supprimés.
- **Sur FlorAccess** : votre adresse email est conservée tant que votre compte existe.

# Supprimer vos données

- **Supprimer le coffre du serveur** : dans l'application, *Paramètres > Compte et synchronisation > Coffres sur le serveur*, menu du coffre, *Supprimer du serveur* (le coffre doit être déverrouillé). Le fichier de l'appareil n'est pas touché. L'effacement définitif sur le serveur a lieu 30 jours plus tard.
- **Se déconnecter** : *Paramètres > Compte et synchronisation > Se déconnecter*. Le jeton de session est supprimé de l'appareil et la synchronisation s'arrête ; le coffre reste sur l'appareil.
- **Supprimer le coffre de l'appareil** : *Paramètres > Fichier KeePass > Supprimer le coffre de cet appareil* (irréversible, exportez une copie avant si besoin).
- **Désinstaller l'application** supprime tout ce qu'elle gardait sur l'appareil : le coffre, les préférences, la clé biométrique et les jetons. Comme les sauvegardes Android sont désactivées, il n'en reste aucune copie dans le cloud.
- **Supprimer votre compte** : dans l'application, *Paramètres > Compte et synchronisation > Supprimer mon compte* (le mot de passe principal du coffre ouvert est demandé). Tous vos coffres sont d'abord effacés du serveur de synchronisation, **immédiatement et définitivement**, versions précédentes et coffres en attente de suppression compris, puis votre compte FlorAccess est supprimé. Les coffres de l'appareil ne sont pas touchés. Vous pouvez aussi écrire à l'adresse de contact ci-dessous.

# Permissions Android

| Permission ou service | Pourquoi |
| --- | --- |
| `INTERNET` | Uniquement pour la connexion au compte et la synchronisation, toutes deux optionnelles. |
| `USE_BIOMETRIC` | Déverrouillage biométrique optionnel. |
| Service de remplissage automatique | Optionnel, activé par vous dans les réglages Android. |
| Accès aux fichiers | Aucune permission de stockage : l'import et l'export d'un fichier passent par le sélecteur de fichiers du système, pour le seul fichier que vous choisissez. |

# Ce que l'application ne fait pas

- Aucune mesure d'audience, aucune publicité, aucun rapport de plantage, aucun SDK tiers.
- Aucune donnée vendue, louée ni partagée avec des tiers.
- Aucun accès aux contacts, à la position, à l'appareil photo, au micro ou aux SMS.
- Aucune connexion réseau sans compte.

# Enfants

SubRosa ne s'adresse pas aux enfants et ne collecte sciemment aucune donnée les concernant.

# Modifications

Cette politique est publiée avec le code source de l'application. Toute modification est publiée au même endroit, avec sa date de mise à jour.

# Contact

Pour toute question sur vos données : [florobart.github@gmail.com](mailto:florobart.github@gmail.com).
