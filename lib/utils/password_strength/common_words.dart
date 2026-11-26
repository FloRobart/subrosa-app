/* Words that attackers try first, most common first: the position of a word in its list
   is the number of guesses needed to reach it. Everything is lowercase and without
   accents, like the passwords are once folded (see word_patterns.dart).

   The lists are short next to the dictionaries of an attacker (a few hundred words each,
   against tens of thousands): a word they do not hold is estimated like random letters.
   They cover what users of a French application type most often. */

/// Passwords found most often in leaked databases, international then French.
const String commonPasswords = '''
123456 password 123456789 12345678 12345 1234567 qwerty abc123 111111 123123
1234567890 1234 iloveyou admin welcome monkey dragon letmein login princess
qwertyuiop solo passw0rd starwars master hello freedom whatever qazwsx trustno1
654321 jordan23 harley password1 1q2w3e4r 1qaz2wsx sunshine football baseball shadow
superman batman michael jennifer 000000 666666 121212 555555 7777777 987654321
888888 qwerty123 1q2w3e 123qwe zxcvbnm asdfghjkl asdfgh 123321 112233 1111111
11111111 abcd1234 a1b2c3 aaaaaa secret azerty azertyuiop motdepasse soleil doudou
loulou chouchou bonjour jetaime marseille coucou azerty123 azerty1 mdp motdepasse1
123456a a123456 password123 pass1234 pass123 admin123 root toor administrator
administrateur changeme default guest invite test test123 demo user utilisateur
qsdfgh qsdfghjklm wxcvbn aqwzsx azeqsd 0000 1111 2222 6969 4321 007 123 321
159753 147258 147258369 741852 741852963 963852741 789456 789456123 456789 135790
246810 102030 010203 101010 131313 999999 222222 333333 444444 777777 696969
abcdef abcdefg abcdefgh abcd abc qwert qwer asdf zxcv pokemon naruto minecraft
fortnite google facebook instagram youtube twitter linkedin amazon netflix apple
samsung android iphone windows linux ubuntu internet computer ordinateur wifi
freebox livebox orange bouygues sfr soccer hockey tennis rugby basket handball
ferrari porsche mercedes peugeot renault citroen toyota yamaha honda suzuki ducati
killer hunter ranger tigger buster pepper ginger cookie cheese banana orange
chocolate summer winter spring autumn flower purple yellow silver golden diamond
matrix ninja samurai phoenix thunder mustang maverick cowboy charlie jessica
ashley daniel andrew joshua matthew robert thomas george jordan taylor hannah
nicole michelle amanda melissa samantha angel angels heaven lovely loveyou love
lover mylove baby babygirl forever friend friends family mother father sister
brother junior senior boss chef patron money dollar euros bitcoin crypto wallet
bank banque compte coffre keepass subrosa vault trustme letmein1 welcome1 hello123
bonjour1 soleil1 doudou1 loulou1 chouchou1 marseille13 paris75 om13 psg allezlom
allezparis vivelafrance liberte egalite fraternite
''';

/// Common French and English words, the ones passwords and passphrases are made of.
const String commonWords = '''
amour maison soleil chat chien bebe coeur ange etoile lune ciel terre mer ocean
montagne foret fleur rose tulipe jardin arbre pomme fraise cerise banane citron
vanille chocolat caramel bonbon gateau sucre cafe the vin biere fromage pain
baguette croissant pizza pates soupe salade poulet poisson boeuf lapin cheval
vache cochon mouton oiseau papillon dauphin tigre lion loup renard ours souris
tortue serpent requin aigle hibou canard poule coq grenouille abeille fourmi
rouge bleu vert jaune noir blanc gris violet marron beige dore argent
lundi mardi mercredi jeudi vendredi samedi dimanche janvier fevrier mars avril
mai juin juillet aout septembre octobre novembre decembre printemps ete automne
hiver matin midi soir nuit jour semaine mois annee heure minute seconde temps
famille maman papa mamie papy tonton tata cousin cousine frere soeur fils fille
enfant garcon copain copine ami amie cheri cherie doudou nounours pupuce minette
loulou chouchou bichon titi mimi lili lolo momo nono bibi fifi kiki toto tutu
bonjour bonsoir salut coucou merci pardon bisou bisous calin tendresse bonheur
joie rire sourire reve espoir liberte paix amitie passion plaisir courage force
vie mort guerre monde pays ville village rue route chemin pont porte fenetre
chambre cuisine salon bureau ecole college lycee universite travail vacances
voyage plage piscine neige pluie vent orage nuage tempete feu eau air glace
musique chanson guitare piano violon batterie danse theatre cinema film livre
histoire photo image dessin peinture couleur jeu jouet ballon velo voiture moto
camion train avion bateau fusee robot ordinateur telephone portable clavier souris
ecran internet reseau serveur fichier dossier secret mystere magie tresor clef cle
serrure cadenas coffre porte mot passe code compte argent banque carte cheque
docteur pompier pompiers policier gendarme soldat pilote capitaine pirate
princesse prince reine roi chevalier dragon licorne fee sorciere fantome monstre
diable demon dieu jesus marie eglise paradis enfer
grand petit gros beau belle joli jolie gentil mechant fort faible rapide lent
chaud froid nouveau vieux jeune bon mauvais vrai faux libre heureux triste
toujours jamais encore aussi tres bien mal avec sans pour dans chez vous nous
aimer manger boire dormir jouer courir marcher nager voler chanter danser lire
ecrire parler ecouter regarder penser savoir vouloir pouvoir devoir faire aller
venir partir rester vivre mourir gagner perdre ouvrir fermer
love life home house world earth water fire wind stone metal light dark night
day sun moon star sky cloud rain snow storm river lake mountain forest tree
flower garden apple lemon cherry berry cake sugar coffee beer wine bread cheese
dog cat bird fish horse tiger lion wolf bear eagle snake shark dolphin rabbit
red blue green black white pink brown gold monday tuesday wednesday thursday
friday saturday sunday january february march april june july august september
october november december happy lucky crazy funny sweet sexy cool hot cold big
little good bad best great super mega ultra power magic music dance game play
player gamer hacker coder school work office money rich king queen prince knight
angel devil ghost monster zombie vampire wizard warrior soldier captain pirate
doctor police computer laptop phone screen keyboard mouse network server file
secret key lock door window room city town country street road bridge car bike
truck plane boat ship rocket robot space time year week hour minute second
correct horse battery staple hello welcome please thanks sorry never always
forever together alone again maybe nothing something everything nobody somebody
''';

/// First names, family words and places people put in their passwords.
const String commonNames = '''
nicolas thomas julien alexandre maxime antoine kevin romain quentin guillaume
pierre paul jacques jean louis lucas hugo leo gabriel arthur jules adam raphael
nathan noah ethan theo enzo mathis clement baptiste benjamin florian adrien
aurelien sebastien christophe stephane laurent olivier philippe patrick michel
alain bernard daniel david eric francois frederic gerard henri jerome marc
mathieu vincent xavier yann yannick samuel simon victor valentin tristan damien
cedric fabien franck gregory jeremy jonathan ludovic mickael morgan pascal remi
sylvain thierry william anthony dylan jordan bryan steven mohamed mehdi karim
youssef ahmed ali omar rayan sofiane yanis ibrahim moussa mamadou
marie camille lea manon chloe emma sarah laura julie pauline marine marion
mathilde charlotte lucie clara louise alice jade lina ines lola zoe eva anna
juliette margaux oceane amelie audrey aurelie caroline catherine cecile celine
christine claire delphine elodie emilie estelle fanny florence gaelle helene
isabelle jessica justine karine laetitia laurence melanie morgane nathalie
noemie patricia sabrina sandrine sophie stephanie sylvie valerie vanessa
veronique virginie elise agathe romane ambre rose mila nina fatima yasmine
nadia samia leila aicha amina
michael james john robert william richard joseph charles christopher matthew
andrew joshua ryan brandon jason justin kevin brian george edward peter mark
steven jennifer jessica ashley amanda sarah emily elizabeth megan lauren rachel
hannah samantha nicole stephanie melissa michelle kimberly amy angela mary linda
barbara susan maria emma olivia sophia isabella charlotte amelia
paris lyon marseille toulouse nice nantes strasbourg montpellier bordeaux lille
rennes reims toulon grenoble dijon angers nimes brest limoges tours amiens
perpignan metz besancon orleans rouen caen nancy avignon cannes
france bretagne normandie alsace provence corse belgique suisse quebec canada
espagne italie portugal maroc algerie tunisie senegal allemagne angleterre
londres berlin madrid rome lisbonne bruxelles geneve montreal newyork tokyo
tintin asterix obelix titeuf mickey minnie donald pikachu mario zelda sonic
harrypotter gandalf frodon skywalker yoda vador spiderman ironman batman
''';
