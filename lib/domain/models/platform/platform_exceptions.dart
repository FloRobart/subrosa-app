/// The secure storage of the platform cannot be reached: the values of the FlorAccess
/// account (JWT, email, token of a pending login code) can neither be read nor kept.
///
/// On Linux it means that no Secret Service (gnome-keyring, KWallet) answers on D-Bus,
/// or that its keyring is locked. The vault itself does not depend on it: only the
/// account and the synchronisation are unavailable until a keyring runs.
class SecureStorageUnavailableException implements Exception {
  const SecureStorageUnavailableException(this.code);

  /// The error code reported by the platform, for the logs.
  final String code;

  @override
  String toString() => 'SecureStorageUnavailableException($code)';
}

/// The file dialog of the platform could not be shown. On Linux the dialog is provided
/// by the XDG desktop portal (xdg-desktop-portal and a backend such as
/// xdg-desktop-portal-gtk), a separate program reached over D-Bus that may be missing.
class FileDialogException implements Exception {
  const FileDialogException(this.cause);

  /// The error raised by the file picker.
  final Object cause;

  @override
  String toString() => 'FileDialogException($cause)';
}
