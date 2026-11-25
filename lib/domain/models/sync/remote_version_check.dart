/// What the device learnt from the server about its vault while the vault was locked,
/// shown on the unlock screen.
enum RemoteVersionCheck {
  /// Nothing to say: the synchronisation is off, the user is logged out, the vault was
  /// never sent to the server, or the check did not start yet.
  notChecked,

  /// The version of the vault is being asked to the server.
  checking,

  /// The server holds the version this device synchronised last.
  upToDate,

  /// The server holds a newer version, already downloaded: the synchronisation that
  /// follows the unlock merges it without downloading it again.
  newerVersionDownloaded,

  /// The server could not answer: a newer version, if any, comes with a later
  /// synchronisation.
  failed,
}
