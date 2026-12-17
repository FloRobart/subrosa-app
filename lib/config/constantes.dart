/// Constants of the application: defaults, limits and formats.
class Constantes {
  Constantes._();

  /* Vault file */
  /// The default file is named `subrosa_keepass_<creation date>.kdbx`.
  static const String vaultFileNamePrefix = 'subrosa_keepass_';
  static const String vaultFileNameDateFormat = 'yyyy-MM-dd_HH-mm-ss';
  static const String vaultFileExtension = '.kdbx';
  static const String vaultsFolderName = 'vaults';
  static const String vaultBackupExtension = '.bak';
  static const String vaultTemporaryExtension = '.tmp';

  /// Folder of the private storage under %LOCALAPPDATA% on Windows.
  static const String windowsLocalFolderName = 'SubRosa';
  static const int maxVaultFileNameLength = 100;
  static const String importedThemesFolderName = 'themes';

  /* KeePass database */
  static const String databaseGenerator = 'SubRosa';
  static const String defaultDatabaseName = 'SubRosa';
  static const String recycleBinGroupName = 'Corbeille';

  /* Key derivation function defaults (Argon2id, as strong as the KeePassDX defaults) */
  static const int defaultKdfMemoryMebibytes = 64;
  static const int defaultKdfIterations = 10;
  static const int defaultKdfParallelism = 2;
  static const int defaultAesKdfRounds = 600000;
  static const int minKdfMemoryMebibytes = 32;
  static const int maxKdfMemoryMebibytes = 1024;

  /// Above this memory, a phone with little RAM may fail to open the file: the user confirms.
  static const int kdfMemoryConfirmationMebibytes = 256;
  static const int minKdfIterations = 2;

  /// Limit of the Argon2 cost, the memory in mebibytes times the iterations: the time of
  /// the derivation grows with this product. The iterations have no limit of their own,
  /// so a file with less memory may use more of them, as KeePassDX does (64 MiB and 125
  /// iterations). The value is the cost of 512 MiB with 100 iterations, far above any
  /// legitimate setting: from 30 seconds to one minute on a recent computer depending on
  /// the parallelism, several minutes on a phone. The largest memory is still accepted,
  /// with fewer iterations.
  static const int maxKdfCostMebibyteIterations = 512 * 100;
  static const int minKdfParallelism = 1;
  static const int maxKdfParallelism = 16;
  static const int minAesKdfRounds = 10000;
  static const int maxAesKdfRounds = 100000000;

  /* Master password */
  static const int minMasterPasswordLength = 8;

  /* Automatic lock, in seconds. 0 means "immediately" and -1 means "never" */
  static const int lockNever = -1;
  static const int lockImmediately = 0;
  static const int defaultLockAfterBackgroundSeconds = 30;
  static const List<int> lockAfterBackgroundChoicesSeconds = [
    0,
    30,
    60,
    300,
    900,
    -1,
  ];
  static const int defaultLockAfterInactivitySeconds = 300;
  static const List<int> lockAfterInactivityChoicesSeconds = [
    60,
    300,
    900,
    1800,
    3600,
    -1,
  ];

  /* Clipboard, in seconds. 0 means "never cleared" */
  static const int defaultClipboardClearSeconds = 30;
  static const List<int> clipboardClearChoicesSeconds = [10, 30, 60, 120, 0];

  /* Password generator */
  static const int defaultGeneratedPasswordLength = 20;
  static const int minGeneratedPasswordLength = 8;
  static const int maxGeneratedPasswordLength = 64;
  static const String lowercaseCharacters = 'abcdefghijklmnopqrstuvwxyz';
  static const String uppercaseCharacters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String digitCharacters = '0123456789';
  static const String symbolCharacters = '!@#\$%^&*()-_=+[]{};:,.<>?/';

  /* Synchronisation */
  static const Duration syncDebounce = Duration(seconds: 5);
  static const int maxSyncAttempts = 3;
  static const int maxVaultSizeBytes = 32 * 1024 * 1024;

  /// Delay before trying again when the server is busy and gave none, doubled at each
  /// new refusal up to the maximum.
  static const Duration syncBusyRetryDelay = Duration(seconds: 30);
  static const Duration syncMaxBusyRetryDelay = Duration(minutes: 10);

  /// Names tried (`vault.kdbx`, `vault (2).kdbx`...) when the account already has a
  /// remote vault with the name of the file.
  static const int maxRemoteVaultNameAttempts = 5;

  /* Envelope wrapping the vault sent to the server (see VaultEnvelopeService).
     The key derivation parameters are fixed by the version of the envelope: the server
     never sees which parameters protect a vault. They match the default KDF of a vault
     (a test checks it): a vault whose KDF the user strengthened is better protected than
     its envelope. Once the application is released, changing them makes the envelopes
     already on the server unreadable: the envelope version must change with them. */
  static const int envelopeVersion = 2;
  static const int envelopeSaltLength = 32;
  static const int envelopeNonceLength = 12;
  static const int envelopeTagLength = 16;
  static const int envelopePaddingBlockBytes = 64 * 1024;
  static const int envelopeKdfMemoryMebibytes = 64;
  static const int envelopeKdfIterations = 10;
  static const int envelopeKdfParallelism = 2;

  /* Autofill: the longest wait for the server before the window closes, once an account
     was saved from it. An account not sent in time is sent later by the application */
  static const Duration autofillSyncTimeout = Duration(seconds: 8);

  /* Icons of the websites, downloaded from each website once the user turned them on */
  static const String websiteIconsFolderName = 'website_icons';

  /// Side in pixels of the PNG kept for each icon: sharp in a round avatar of 40 dp
  /// up to the xxhdpi density, whatever the size of the icon sent by the website.
  static const int websiteIconSide = 128;

  /// Smaller images are spacers or tracking pixels, not icons.
  static const int websiteIconMinSourceSide = 16;

  /// Larger images are refused before being decoded: a small compressed file could
  /// otherwise fill the memory once decoded.
  static const int websiteIconMaxSourceSide = 4096;
  static const int websiteIconMaxPageBytes = 512 * 1024;
  static const int websiteIconMaxImageBytes = 512 * 1024;

  /// Images tried for one website: the best icons named by its home page, then /favicon.ico.
  static const int websiteIconMaxCandidates = 4;
  static const int websiteIconMaxRedirects = 3;

  /// Websites asked at the same time, so that a long list does not flood the network.
  static const int websiteIconMaxParallelDownloads = 4;
  static const Duration websiteIconConnectTimeout = Duration(seconds: 6);

  /// Longest wait between two pieces of an answer.
  static const Duration websiteIconReceiveTimeout = Duration(seconds: 10);

  /// Longest wait for one whole answer, however slowly the website sends it.
  static const Duration websiteIconRequestTimeout = Duration(seconds: 15);

  /// How long the cache trusts a lookup, by outcome (see WebsiteIconLookup).
  static const Duration websiteIconFoundLifetime = Duration(days: 60);
  static const Duration websiteIconMissingLifetime = Duration(days: 14);
  static const Duration websiteIconUnreachableLifetime = Duration(days: 1);

  /* Autofill: KeePassDX and Keepass2Android store the Android package in the URL with this scheme */
  static const String androidAppUrlScheme = 'androidapp://';
  static const String androidAppCustomFieldName = 'AndroidApp';
}
