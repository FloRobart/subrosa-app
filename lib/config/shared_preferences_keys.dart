/// Keys of the values stored in the shared preferences (never sensitive data).
class SharedPreferencesKeys {
  SharedPreferencesKeys._();

  /* Theme */
  static const String themeMode = 'theme_mode';
  static const String lightThemeId = 'light_theme_id';
  static const String darkThemeId = 'dark_theme_id';

  /* Vault file */
  static const String vaultFilePath = 'vault_file_path';
  static const String vaultFileIsExternal = 'vault_file_is_external';

  /// Start of the keys holding the digest of each vault file, as SubRosa last wrote it:
  /// the path of the file follows.
  static const String writtenVaultFileDigestPrefix =
      'written_vault_file_digest:';

  /* Security */
  static const String lockAfterBackgroundSeconds =
      'lock_after_background_seconds';
  static const String lockAfterInactivitySeconds =
      'lock_after_inactivity_seconds';
  static const String clipboardClearSeconds = 'clipboard_clear_seconds';
  static const String biometricUnlockEnabled = 'biometric_unlock_enabled';
  static const String screenProtectionEnabled = 'screen_protection_enabled';

  /* Password generator */
  static const String generatedPasswordLength = 'generated_password_length';
  static const String generatedPasswordUppercase =
      'generated_password_uppercase';
  static const String generatedPasswordLowercase =
      'generated_password_lowercase';
  static const String generatedPasswordDigits = 'generated_password_digits';
  static const String generatedPasswordSymbols = 'generated_password_symbols';

  /* Synchronisation */
  static const String syncEnabled = 'sync_enabled';
  static const String syncProposalAnswered = 'sync_proposal_answered';
  static const String syncPausedByLogout = 'sync_paused_by_logout';
  static const String syncVaultId = 'sync_vault_id';
  static const String syncLastVersion = 'sync_last_version';
  static const String syncLastContentSha256 = 'sync_last_content_sha256';
  static const String syncLastAt = 'sync_last_at';
  static const String syncHasLocalChanges = 'sync_has_local_changes';
  static const String syncEnvelopeSalt = 'sync_envelope_salt';
  static const String syncLocalVaultUuid = 'sync_local_vault_uuid';

  /// The links with the server of the other vaults this device used, set aside while
  /// another file is open (JSON, by uuid of the root folder of each vault).
  static const String syncArchivedLinks = 'sync_archived_links';

  /// The browsers the user chose to trust for the autofill, with the certificates that
  /// signed them on that day (JSON, by package name).
  static const String autofillTrustedBrowsers = 'autofill_trusted_browsers';

  /* Icons of the websites */
  static const String websiteIconsEnabled = 'website_icons_enabled';
  static const String websiteIconsProposalAnswered =
      'website_icons_proposal_answered';

  /* Web version */
  /// The id of the vault of the server opened last in this browser, listed first after
  /// a reload. The vault itself never stays in the browser.
  static const String webLastOpenedVaultId = 'web_last_opened_vault_id';
}
