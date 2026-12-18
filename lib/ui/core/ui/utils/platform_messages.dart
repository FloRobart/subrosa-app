/// Shown when the secure storage of the platform cannot be reached
/// (SecureStorageUnavailableException): on Linux, no keyring runs or it is locked.
const String secureStorageUnavailableMessage =
    'Le stockage sécurisé du système est indisponible. Sur Linux, un trousseau de clés '
    '(gnome-keyring ou KWallet) doit être installé et déverrouillé pour utiliser un compte.';

/// Shown when the browser cannot derive the key of a vault (Argon2UnavailableException):
/// it blocks WebAssembly, or refuses the memory the key derivation of the vault asks for.
const String argon2UnavailableMessage =
    'Ce navigateur ne peut ni chiffrer ni déchiffrer le coffre : il bloque WebAssembly ou '
    'manque de mémoire. Essayez un navigateur récent, ou l\'application SubRosa.';

/// Shown when the file dialog of the platform cannot be shown (FileDialogException).
const String fileDialogUnavailableMessage =
    'Impossible d\'ouvrir le sélecteur de fichiers. Sur Linux, le portail de bureau '
    '(xdg-desktop-portal avec xdg-desktop-portal-gtk ou xdg-desktop-portal-kde) doit être installé.';
