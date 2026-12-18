# Politique de confidentialité de SubRosa

*Dernière mise à jour : 18 décembre 2026 — version 1.3 de cette politique.*
*[English version](PRIVACY_POLICY.en.md).*

SubRosa est un gestionnaire de mots de passe libre (licence GPL-3.0), compatible avec le format KeePass. Cette politique décrit ce que l'application fait des données qu'elle manipule. Elle est courte parce que l'application en fait peu : **aucune donnée n'est vendue, louée ni partagée** avec qui que ce soit, et **votre mot de passe principal ne quitte jamais votre appareil**.

Le code source est public et vérifiable : <https://github.com/FloRobart/subrosa-app> (`<URL du dépôt à confirmer>`).

# Table des matières

- [Responsable](#responsable)
- [En bref](#en-bref)
- [Données traitées sur votre appareil](#données-traitées-sur-votre-appareil)
- [Données envoyées à des serveurs (compte optionnel)](#données-envoyées-à-des-serveurs-compte-optionnel)
- [Icônes des sites (optionnelles)](#icônes-des-sites-optionnelles)
- [Version web](#version-web)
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
| Compte et synchronisation | **Optionnels.** Sans compte, l'application ne se connecte à aucun serveur (sauf aux sites de vos comptes si vous activez leurs icônes). |
| Avec un compte | Votre adresse email sert à vous connecter ; le serveur de synchronisation reçoit **uniquement votre coffre enfermé dans une enveloppe chiffrée sur votre appareil**, qu'il ne peut pas lire. |
| Version web | **Compte obligatoire.** Le coffre est téléchargé chiffré depuis le serveur et ouvert dans le navigateur, qui n'en garde aucune copie. Le jeton de session et votre adresse email restent dans le navigateur. |
| Icônes des sites | **Optionnelles, désactivées par défaut.** Si vous les activez, l'application demande l'icône de chaque site directement à ce site, sans aucun serveur intermédiaire. |
| Pistage, publicité, statistiques | Aucun. Aucun SDK tiers, aucun rapport de plantage, aucun journal en version publiée. |
| Vente ou partage de données | Jamais. |

# Données traitées sur votre appareil

Tout ce qui suit reste sur votre appareil et n'est envoyé nulle part, sauf la synchronisation optionnelle décrite plus bas. La version web, dans un navigateur, fonctionne autrement : voir [Version web](#version-web).

- **Le coffre.** Vos comptes (identifiant, mot de passe, site, notes, champs supplémentaires, historique des modifications) sont enregistrés dans un fichier au format KeePass 4, chiffré avec AES-256 (ou ChaCha20) à partir d'une clé dérivée de votre mot de passe principal (Argon2id par défaut). Le fichier est rangé dans le stockage privé de l'application : les autres applications ne peuvent pas le lire, et il est exclu des sauvegardes Android et des transferts entre appareils (`allowBackup="false"`). Sur ordinateur, vous pouvez aussi utiliser un fichier KeePass à l'emplacement de votre choix.
- **Le mot de passe principal.** Il n'est jamais enregistré. Il reste en mémoire le temps que le coffre est déverrouillé, et la clé qui en est dérivée est effacée (remplie de zéros) au verrouillage.
- **La clé biométrique (optionnelle).** Si vous activez le déverrouillage biométrique, la clé du coffre est enregistrée chiffrée par une clé du Keystore Android qui n'est utilisable qu'après une empreinte ou une reconnaissance faciale réussie. Elle est supprimée quand vous désactivez l'option, et devient inutilisable si les empreintes enregistrées sur l'appareil changent.
- **Les préférences.** Thème, affichage des icônes des sites, délais de verrouillage, délai d'effacement du presse-papiers, options du générateur de mots de passe, état de la synchronisation (identifiant et version du coffre sur le serveur, date de la dernière synchronisation). Aucune de ces valeurs n'est un secret.
- **Le compte (optionnel).** Votre adresse email, le jeton de session (JWT) et, le temps d'une connexion, le jeton du code de connexion sont gardés dans le stockage sécurisé de la plateforme (Keystore Android). Un code de connexion non confirmé est oublié au démarrage suivant.
- **Les icônes des sites (optionnelles).** Si vous les activez, les icônes téléchargées sont gardées dans le cache de l'application, chiffrées (AES-256-GCM) avec une clé aléatoire rangée dans le stockage sécurisé de la plateforme. Le nom de chaque fichier est une empreinte (HMAC) du site : sans cette clé, le cache ne révèle pas quels sites vous utilisez. Les icônes ne sont jamais écrites dans votre coffre.
- **Le presse-papiers.** Un mot de passe copié est marqué comme sensible (Android 13 et plus : il n'apparaît pas dans l'aperçu du presse-papiers) puis effacé après le délai que vous avez choisi.
- **Le remplissage automatique (optionnel, Android).** Si vous choisissez SubRosa comme service de remplissage automatique, Android lui indique l'application ou le site web du formulaire à remplir. SubRosa s'en sert uniquement pour vous proposer les comptes correspondants, après déverrouillage ; le compte que vous choisissez est transmis au formulaire par Android. Les identifiants saisis dans une autre application peuvent vous être proposés à l'enregistrement, et ne sont gardés que si vous l'acceptez. Rien de tout cela ne quitte l'appareil.
- **L'écran.** Par défaut, les captures d'écran sont interdites et l'application est masquée dans la liste des applications récentes (désactivable).
- **Les journaux.** La version publiée de l'application n'écrit rien dans le journal système.

# Données envoyées à des serveurs (compte optionnel)

L'application ne se connecte à aucun serveur tant que vous ne créez pas de compte (la version web, elle, en demande un). Si vous le faites, deux serveurs interviennent, toujours en HTTPS (une version publiée de l'application refuse de démarrer avec une adresse non chiffrée). Ils sont exploités par l'auteur de l'application (`<lieu d'hébergement des serveurs à préciser>`) :

- **FlorAccess** (serveur d'authentification, `https://api.floraccess.florobart.fr`) reçoit votre **adresse email** pour vous envoyer un code de connexion, puis délivre un jeton de session. C'est la seule donnée personnelle transmise. Code source : <https://github.com/FloRobart/FlorAccess_server>.
- **SubRosa API** (serveur de synchronisation, `https://api.subrosa.florobart.fr`) reçoit **votre coffre enfermé dans une enveloppe chiffrée sur votre appareil** : avant l'envoi, l'application ajoute autour du fichier KeePass une seconde couche de chiffrement (AES-256-GCM, clé dérivée de votre mot de passe principal), de sorte que le serveur ne voit ni le fichier, ni son en-tête, ni sa taille exacte (arrondie à 64 Kio). Il enregistre, pour chaque coffre : votre identifiant d'utilisateur FlorAccess (un numéro), le nom du fichier (par défaut `subrosa_keepass_<date de création>.kdbx`), les octets de l'enveloppe, leur taille et leur empreinte SHA-256, un numéro de version, les dates de création et de modification. Il ne garde que la dernière version envoyée. Le serveur **ne connaît ni votre mot de passe principal, ni la clé de chiffrement, ni le contenu du coffre** : il ne peut pas le lire, et une fuite de sa base de données ne livrerait que des enveloppes chiffrées, que seul votre mot de passe principal ouvre : choisissez-le solide. Son journal d'accès enregistre chaque requête avec au plus votre identifiant d'utilisateur, jamais votre email ; votre adresse IP sert à limiter le nombre de requêtes. Quand la synchronisation est activée, l'application demande aussi au serveur la version du coffre à chaque ouverture et à chaque retour dans l'application : le serveur voit donc à quels moments vous l'utilisez, jamais ce que vous y faites. Code source : <https://github.com/FloRobart/subrosa-api> et <https://github.com/FloRobart/subrosa-database>.

Aucune autre destination : en dehors de ces deux serveurs, du serveur qui livre la version web et, si vous activez leurs icônes, des sites de vos comptes, l'application n'appelle aucun autre service.

# Icônes des sites (optionnelles)

L'application peut afficher l'icône du site de chaque compte à la place de sa première lettre. Cette option est **désactivée par défaut** : l'application vous la propose une fois, et vous pouvez la changer à tout moment dans *Paramètres > Icônes des sites*.

Quand elle est activée :

- Pour chaque compte dont l'adresse (ou, à défaut, le titre ou l'application Android) désigne un site public, l'application demande **directement à ce site**, en HTTPS, sa page d'accueil puis son icône, comme le fait un navigateur. Aucun serveur de SubRosa ni aucun service d'icônes tiers n'intervient.
- Le site voit ce que voit n'importe quel visiteur : votre adresse IP, l'heure de la demande et une identité de navigateur générique (aucun cookie, aucun compte). Il peut en déduire que quelqu'un, depuis votre adresse IP, a probablement un compte chez lui. Comme pour toute connexion, votre fournisseur d'accès ou de DNS voit le nom du site.
- **Rien du coffre n'est envoyé** : ni identifiant, ni mot de passe, ni adresse complète du compte, seulement le nom du site nécessaire pour le joindre.
- L'application ne contacte jamais une adresse IP, `localhost` ou un nom de réseau local (`.local`, `.lan`, `.home.arpa`…), et ne suit les redirections que vers d'autres sites publics en HTTPS.
- Chaque site n'est redemandé qu'au bout de 60 jours (14 jours s'il n'avait pas d'icône, 1 jour s'il était injoignable).

Désactiver l'option efface aussitôt toutes les icônes gardées et leur clé.

# Version web

La version web (<https://app.subrosa.florobart.fr>) est la même application, ouverte dans un navigateur. Elle demande un compte : elle ne fonctionne qu'avec la synchronisation.

- **Le coffre n'est jamais enregistré dans le navigateur.** Il est téléchargé depuis le serveur de synchronisation dans son enveloppe chiffrée, puis ouvert dans la page avec votre mot de passe principal. Chaque modification est renvoyée aussitôt au serveur, chiffrée de la même façon. Le coffre ne reste que dans la mémoire de la page : la fermer ou la recharger l'oublie. Le serveur de synchronisation ne reçoit rien de plus qu'avec l'application installée.
- **Ce que garde le navigateur**, dans le stockage local du site : votre adresse email et le jeton de session, chiffrés avec une clé que le navigateur garde lui aussi ; vos préférences (thème, délais, options du générateur) ; l'état de la synchronisation du coffre ouvert et l'identifiant du dernier coffre ouvert, pour vous le proposer en premier. Ce chiffrement empêche de les lire à l'œil nu, pas à un programme qui s'exécuterait dans la page : n'utilisez la version web que sur un ordinateur de confiance.
- **La déconnexion** efface du navigateur le jeton de session, le coffre ouvert et ce qui le reliait au serveur. Votre adresse email reste, pour pré-remplir la connexion suivante.
- **Le serveur de la version web** (`app.subrosa.florobart.fr`) envoie le code de l'application au navigateur à chaque visite. Comme tout site, il voit votre adresse IP, l'heure, les fichiers demandés et le nom de votre navigateur, et les enregistre dans un journal d'accès limité en taille, qui ne garde que les requêtes les plus récentes. Il ne reçoit rien de votre coffre ni de votre compte : la page appelle elle-même FlorAccess et le serveur de synchronisation.
- **Le code vient du serveur.** C'est le fonctionnement de tout site web : vous faites confiance à son auteur pour servir le code publié. L'application installée, elle, ne change qu'à ses mises à jour.
- **Aucun cookie, aucune ressource d'un autre site** : la version web ne dépose aucun cookie et ne charge aucun script, aucune police et aucune image d'un autre site.

# Durées de conservation

- **Sur l'appareil** : tant que vous n'avez pas supprimé le coffre ou désinstallé l'application. La session du compte dure jusqu'à la déconnexion ou l'expiration du jeton.
- **Dans le navigateur (version web)** : le coffre, jusqu'à la fermeture de la page ; le jeton de session, jusqu'à la déconnexion ou son expiration ; votre adresse email et vos préférences, jusqu'à la suppression du compte ou l'effacement des données du site dans le navigateur.
- **Sur le serveur de synchronisation** : un coffre est conservé tant que vous ne le supprimez pas. Un coffre supprimé est effacé **immédiatement et définitivement** : le serveur n'en garde aucune copie, et il ne peut pas être restauré.
- **Sur FlorAccess** : votre adresse email est conservée tant que votre compte existe.
- **Icônes des sites** : dans le cache de l'application, redemandées au plus tard après 60 jours, et effacées dès que vous désactivez l'option (le système peut aussi vider ce cache pour libérer de l'espace).

# Supprimer vos données

- **Supprimer le coffre du serveur** : dans l'application installée (la version web ne le propose pas), *Paramètres > Compte et synchronisation > Coffres sur le serveur*, menu du coffre, *Supprimer du serveur* (le coffre doit être déverrouillé). Le fichier de l'appareil n'est pas touché. L'effacement sur le serveur est immédiat et définitif.
- **Se déconnecter** : *Paramètres > Compte et synchronisation > Se déconnecter*. Le jeton de session est supprimé de l'appareil et la synchronisation s'arrête ; le coffre reste sur l'appareil.
- **Version web** : *Paramètres > Compte et synchronisation > Se déconnecter* efface du navigateur le jeton de session et le coffre ouvert. Effacer les données du site `app.subrosa.florobart.fr` dans les réglages du navigateur efface le reste (adresse email, préférences).
- **Supprimer le coffre de l'appareil** : *Paramètres > Fichier KeePass > Supprimer le coffre de cet appareil* (irréversible, exportez une copie avant si besoin).
- **Effacer les icônes des sites** : *Paramètres > Icônes des sites*, désactiver l'option.
- **Désinstaller l'application** supprime tout ce qu'elle gardait sur l'appareil : le coffre, les préférences, les icônes des sites, la clé biométrique et les jetons. Comme les sauvegardes Android sont désactivées, il n'en reste aucune copie dans le cloud.
- **Supprimer votre compte** : dans l'application, *Paramètres > Compte et synchronisation > Supprimer mon compte* (le mot de passe principal du coffre ouvert est demandé). Tous vos coffres sont d'abord effacés du serveur de synchronisation, **immédiatement et définitivement**, puis votre compte FlorAccess est supprimé. Les coffres de l'appareil ne sont pas touchés. Vous pouvez aussi écrire à l'adresse de contact ci-dessous.

# Permissions Android

| Permission ou service | Pourquoi |
| --- | --- |
| `INTERNET` | Uniquement pour la connexion au compte, la synchronisation et les icônes des sites, toutes optionnelles. |
| `USE_BIOMETRIC` | Déverrouillage biométrique optionnel. |
| Service de remplissage automatique | Optionnel, activé par vous dans les réglages Android. |
| Accès aux fichiers | Aucune permission de stockage : l'import et l'export d'un fichier passent par le sélecteur de fichiers du système, pour le seul fichier que vous choisissez. |

# Ce que l'application ne fait pas

- Aucune mesure d'audience, aucune publicité, aucun rapport de plantage, aucun SDK tiers.
- Aucune donnée vendue, louée ni partagée avec des tiers.
- Aucun accès aux contacts, à la position, à l'appareil photo, au micro ou aux SMS.
- Aucune connexion réseau sans compte, sauf vers les sites de vos comptes si vous activez leurs icônes (la version web, elle, demande un compte).
- Aucun cookie dans la version web.

# Enfants

SubRosa ne s'adresse pas aux enfants et ne collecte sciemment aucune donnée les concernant.

# Modifications

Cette politique est publiée avec le code source de l'application. Toute modification est publiée au même endroit, avec sa date de mise à jour.

# Contact

Pour toute question sur vos données : [florobart.github@gmail.com](mailto:florobart.github@gmail.com).
