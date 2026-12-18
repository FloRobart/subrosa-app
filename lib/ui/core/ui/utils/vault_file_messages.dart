import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';

/// Explains what happens to the current file when the user switches to another one,
/// shown by the unlock screen and by the settings.
String useAnotherFileMessage(VaultFileInfo? file) {
  const consequences =
      'Son déverrouillage biométrique sera désactivé. Son lien avec votre '
      'compte est conservé : la synchronisation reprendra quand vous le rouvrirez.';

  if (file != null && file.isExternal) {
    return 'Le fichier actuel reste à son emplacement : vous pourrez le rouvrir avec '
        '« Ouvrir un fichier KeePass existant ». $consequences';
  }

  return 'Le coffre actuel reste dans le stockage privé de l\'application : vous pourrez '
      'le rouvrir depuis l\'écran d\'accueil, dans « Coffres de cet appareil ». $consequences';
}

/// Explains what happens to the vault of the web version when the user opens another
/// one: the page forgets it, the server keeps it with the changes it received.
String openAnotherVaultOnWebMessage({required bool hasUnsentChanges}) {
  const keptOnServer =
      'Ce coffre est fermé dans ce navigateur. Il reste sur le serveur : vous pourrez le '
      'rouvrir depuis la liste de vos coffres.';
  if (!hasUnsentChanges) {
    return keptOnServer;
  }

  return '$keptOnServer Attention : des modifications ne sont pas encore envoyées au '
      'serveur, elles seront perdues. Déverrouillez le coffre et attendez leur envoi '
      'pour les garder.';
}
