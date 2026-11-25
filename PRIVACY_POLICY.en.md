# SubRosa privacy policy

*Last updated: 25 November 2026 — version 1.1 of this policy.*
*[Version française](PRIVACY_POLICY.md).*

SubRosa is a free and open source password manager (GPL-3.0 licence), compatible with the KeePass format. This policy describes what the application does with the data it handles. It is short because the application does little: **no data is sold, rented or shared** with anyone, and **your master password never leaves your device**.

The source code is public and can be audited: <https://github.com/FloRobart/subrosa-app> (`<repository URL to confirm>`).

# Table of contents

- [Who is responsible](#who-is-responsible)
- [In short](#in-short)
- [Data processed on your device](#data-processed-on-your-device)
- [Data sent to servers (optional account)](#data-sent-to-servers-optional-account)
- [Retention](#retention)
- [Deleting your data](#deleting-your-data)
- [Android permissions](#android-permissions)
- [What the application does not do](#what-the-application-does-not-do)
- [Children](#children)
- [Changes](#changes)
- [Contact](#contact)

# Who is responsible

SubRosa is developed and published by Floris Robart, an independent developer. Contact: [florobart.github@gmail.com](mailto:florobart.github@gmail.com).

# In short

| | |
| --- | --- |
| Master password | Never stored, never transmitted. It only encrypts and decrypts your vault, on your device. |
| Your vault (accounts, passwords, notes) | An encrypted KeePass file (`.kdbx`) in the private storage of the application, excluded from the Android backups. |
| Account and synchronisation | **Optional.** Without an account, the application connects to no server at all. |
| With an account | Your email address is used to log in; the synchronisation server receives **only your vault wrapped in an envelope encrypted on your device**, which it cannot read. |
| Tracking, advertising, analytics | None. No third-party SDK, no crash reporting, no logs in the published builds. |
| Selling or sharing data | Never. |

# Data processed on your device

Everything below stays on your device and is sent nowhere, except through the optional synchronisation described further down.

- **The vault.** Your accounts (user name, password, website, notes, extra fields, modification history) are saved in a KeePass 4 file, encrypted with AES-256 (or ChaCha20) using a key derived from your master password (Argon2id by default). The file lives in the private storage of the application: other applications cannot read it, and it is excluded from the Android backups and device transfers (`allowBackup="false"`). On a computer you may also use a KeePass file at the location of your choice.
- **The master password.** It is never stored. It stays in memory while the vault is unlocked, and the key derived from it is erased (overwritten with zeros) when the vault locks.
- **The biometric key (optional).** If you enable the biometric unlock, the key of the vault is stored encrypted by an Android Keystore key that can only be used after a successful fingerprint or face authentication. It is deleted when you disable the option, and becomes unusable if the biometrics enrolled on the device change.
- **The preferences.** Theme, lock delays, clipboard clearing delay, password generator options, synchronisation state (identifier and version of the vault on the server, date of the last synchronisation). None of these values is a secret.
- **The account (optional).** Your email address, the session token (JWT) and, while you log in, the token of the login code are kept in the secure storage of the platform (Android Keystore). An unconfirmed login code is forgotten at the next start.
- **The clipboard.** A copied password is flagged as sensitive (Android 13 and later: it does not appear in the clipboard preview) and cleared after the delay you chose.
- **Autofill (optional, Android).** If you choose SubRosa as your autofill service, Android tells it which application or website the form being filled belongs to. SubRosa uses this only to suggest the matching accounts, after you unlock the vault; the account you pick is handed to the form by Android. Credentials typed in another application may be offered for saving, and are kept only if you accept. None of this leaves the device.
- **The screen.** By default, screenshots are forbidden and the application is hidden in the recent applications list (can be disabled).
- **Logs.** The published build of the application writes nothing to the system log.

# Data sent to servers (optional account)

The application connects to no server until you create an account. If you do, two servers are involved, always over HTTPS (a published build refuses to start with an unencrypted address). They are operated by the author of the application (`<hosting location to specify>`):

- **FlorAccess** (authentication server, `<production URL of FlorAccess>`) receives your **email address** to send you a login code, then issues a session token. It is the only personal data transmitted. Source code: <https://github.com/FloRobart/FlorAccess_server>.
- **SubRosa API** (synchronisation server, `<production URL of SubRosa API>`) receives **your vault wrapped in an envelope encrypted on your device**: before sending, the application adds a second layer of encryption around the KeePass file (AES-256-GCM, key derived from your master password), so that the server sees neither the file, nor its header, nor its exact size (rounded up to 64 KiB). For each vault it stores: your FlorAccess user identifier (a number), the file name (by default `subrosa_keepass_<creation date>.kdbx`), the bytes of the envelope, their size and SHA-256 digest, a version number, the creation, update and deletion dates, and the last 10 versions of the file (to go back after an unfortunate synchronisation). The server **knows neither your master password, nor the encryption key, nor the content of the vault**: it cannot read it, and a leak of its database would only expose encrypted envelopes, at least as hard to break as the file itself. Its access log records each request with at most your user identifier, never your email; your IP address is used to limit the request rate. When the synchronisation is on, the application also asks the server for the version of the vault each time it is opened or brought back to the foreground: the server therefore sees when you use the application, never what you do in it. Source code: <https://github.com/FloRobart/subrosa-api> and <https://github.com/FloRobart/subrosa-database>.

No other destination: the application calls no other service.

# Retention

- **On the device**: until you delete the vault or uninstall the application. The account session lasts until you log out or the token expires.
- **On the synchronisation server**: a vault is kept until you delete it. A deleted vault is kept for **30 days** (so that it can be restored), then permanently erased together with its previous versions. It is erased earlier, starting with the one deleted first, if you create a new vault while you already have 20 vaults on the server, the deleted ones included.
- **On FlorAccess**: your email address is kept as long as your account exists.

# Deleting your data

- **Delete the vault from the server**: in the application, *Settings > Account and synchronisation > Vaults on the server*, menu of the vault, *Delete from the server* (the vault must be unlocked). The file on the device is not touched. The permanent erasure on the server happens 30 days later.
- **Log out**: *Settings > Account and synchronisation > Log out*. The session token is removed from the device and the synchronisation stops; the vault stays on the device.
- **Delete the vault from the device**: *Settings > KeePass file > Delete the vault from this device* (irreversible, export a copy first if needed).
- **Uninstalling the application** removes everything it kept on the device: the vault, the preferences, the biometric key and the tokens. Since the Android backups are disabled, no copy remains in the cloud.
- **Delete your account**: in the application, *Settings > Account and synchronisation > Delete my account* (the master password of the open vault is asked). All your vaults are first erased from the synchronisation server, **at once and for good**, previous versions and vaults waiting for their deletion included, then your FlorAccess account is deleted. The vaults of the device are not touched. You can also write to the contact address below.

# Android permissions

| Permission or service | Why |
| --- | --- |
| `INTERNET` | Only for the account login and the synchronisation, both optional. |
| `USE_BIOMETRIC` | Optional biometric unlock. |
| Autofill service | Optional, enabled by you in the Android settings. |
| File access | No storage permission: importing and exporting a file go through the system file picker, for the single file you choose. |

# What the application does not do

- No analytics, no advertising, no crash reporting, no third-party SDK.
- No data sold, rented or shared with third parties.
- No access to the contacts, the location, the camera, the microphone or the SMS.
- No network connection without an account.

# Children

SubRosa is not aimed at children and knowingly collects no data about them.

# Changes

This policy is published with the source code of the application. Any change is published at the same place, with its update date.

# Contact

For any question about your data: [florobart.github@gmail.com](mailto:florobart.github@gmail.com).
