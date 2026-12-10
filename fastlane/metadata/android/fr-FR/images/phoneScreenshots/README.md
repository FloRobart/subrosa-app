# Captures d'écran (téléphone)

Ce dossier est lu par F-Droid et accepté par la Play Console (format fastlane). Les captures `1.png` à `8.png` (1080 × 1920, données fictives) ont été rendues à partir des vrais écrans de l'application avec le moteur de test Flutter.

## Ce qui est attendu

- **Au moins 2 captures** (la Play Console en exige 2 à 8 par type d'appareil, F-Droid en affiche autant qu'il en trouve).
- Format **PNG ou JPEG**, sans transparence.
- Ratio **16:9 ou 9:16** (portrait recommandé), chaque côté entre **320 et 3840 px**. Par exemple 1080 × 1920 ou 1080 × 2400.
- Nommées dans l'ordre d'affichage : `1.png`, `2.png`, `3.png`...
- Les mêmes fichiers peuvent être copiés dans `../../../en-US/images/phoneScreenshots/` si les écrans sont identiques (l'interface de l'application est en français).

## Écrans suggérés

1. Le coffre ouvert, avec quelques dossiers et comptes (données fictives).
2. Le détail d'un compte, avec le bouton de copie du mot de passe.
3. Le générateur de mots de passe.
4. Les paramètres (verrouillage automatique, biométrie, remplissage automatique).
5. L'écran « Compte et synchronisation » (optionnel).

## Comment les faire

La protection de l'écran interdit les captures sur Android : désactivez-la le temps des captures dans *Paramètres > Sécurité > Protection de l'écran*, ou utilisez un émulateur et `adb exec-out screencap -p > 1.png`. Utilisez un coffre de démonstration : jamais de vrais mots de passe.
