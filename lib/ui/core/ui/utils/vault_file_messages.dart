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
