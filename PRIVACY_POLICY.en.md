# SubRosa privacy policy

*Last updated: 18 December 2026 — version 1.3 of this policy.*
*[Version française](PRIVACY_POLICY.md).*

SubRosa is a free and open source password manager (GPL-3.0 licence), compatible with the KeePass format. This policy describes what the application does with the data it handles. It is short because the application does little: **no data is sold, rented or shared** with anyone, and **your master password never leaves your device**.

The source code is public and can be audited: <https://github.com/FloRobart/subrosa-app> (`<repository URL to confirm>`).

# Table of contents

- [Who is responsible](#who-is-responsible)
- [In short](#in-short)
- [Data processed on your device](#data-processed-on-your-device)
- [Data sent to servers (optional account)](#data-sent-to-servers-optional-account)
- [Website icons (optional)](#website-icons-optional)
- [Web version](#web-version)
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
| Account and synchronisation | **Optional.** Without an account, the application connects to no server at all (except the websites of your accounts if you turn their icons on). |
| With an account | Your email address is used to log in; the synchronisation server receives **only your vault wrapped in an envelope encrypted on your device**, which it cannot read. |
| Web version | **Account required.** The vault is downloaded encrypted from the server and opened in the browser, which keeps no copy of it. The session token and your email address stay in the browser. |
| Website icons | **Optional, off by default.** If you turn them on, the application asks each website for its icon directly, without any server in between. |
| Tracking, advertising, analytics | None. No third-party SDK, no crash reporting, no logs in the published builds. |
| Selling or sharing data | Never. |

# Data processed on your device

Everything below stays on your device and is sent nowhere, except through the optional synchronisation described further down. The web version, in a browser, works differently: see [Web version](#web-version).

- **The vault.** Your accounts (user name, password, website, notes, extra fields, modification history) are saved in a KeePass 4 file, encrypted with AES-256 (or ChaCha20) using a key derived from your master password (Argon2id by default). The file lives in the private storage of the application: other applications cannot read it, and it is excluded from the Android backups and device transfers (`allowBackup="false"`). On a computer you may also use a KeePass file at the location of your choice.
- **The master password.** It is never stored. It stays in memory while the vault is unlocked, and the key derived from it is erased (overwritten with zeros) when the vault locks.
- **The biometric key (optional).** If you enable the biometric unlock, the key of the vault is stored encrypted by an Android Keystore key that can only be used after a successful fingerprint or face authentication. It is deleted when you disable the option, and becomes unusable if the biometrics enrolled on the device change.
- **The preferences.** Theme, display of the website icons, lock delays, clipboard clearing delay, password generator options, synchronisation state (identifier and version of the vault on the server, date of the last synchronisation). None of these values is a secret.
- **The account (optional).** Your email address, the session token (JWT) and, while you log in, the token of the login code are kept in the secure storage of the platform (Android Keystore). An unconfirmed login code is forgotten at the next start.
- **The website icons (optional).** If you turn them on, the downloaded icons are kept in the cache of the application, encrypted (AES-256-GCM) with a random key stored in the secure storage of the platform. Each file is named by a digest (HMAC) of its website: without that key, the cache does not reveal which websites you use. The icons are never written into your vault.
- **The clipboard.** A copied password is flagged as sensitive (Android 13 and later: it does not appear in the clipboard preview) and cleared after the delay you chose.
- **Autofill (optional, Android).** If you choose SubRosa as your autofill service, Android tells it which application or website the form being filled belongs to. SubRosa uses this only to suggest the matching accounts, after you unlock the vault; the account you pick is handed to the form by Android. Credentials typed in another application may be offered for saving, and are kept only if you accept. None of this leaves the device.
- **The screen.** By default, screenshots are forbidden and the application is hidden in the recent applications list (can be disabled).
- **Logs.** The published build of the application writes nothing to the system log.

# Data sent to servers (optional account)

The application connects to no server until you create an account (the web version requires one). If you do, two servers are involved, always over HTTPS (a published build refuses to start with an unencrypted address). They are operated by the author of the application (`<hosting location to specify>`):

- **FlorAccess** (authentication server, `https://api.floraccess.florobart.fr`) receives your **email address** to send you a login code, then issues a session token. It is the only personal data transmitted. Source code: <https://github.com/FloRobart/FlorAccess_server>.
- **SubRosa API** (synchronisation server, `https://api.subrosa.florobart.fr`) receives **your vault wrapped in an envelope encrypted on your device**: before sending, the application adds a second layer of encryption around the KeePass file (AES-256-GCM, key derived from your master password), so that the server sees neither the file, nor its header, nor its exact size (rounded up to 64 KiB). For each vault it stores: your FlorAccess user identifier (a number), the file name (by default `subrosa_keepass_<creation date>.kdbx`), the bytes of the envelope, their size and SHA-256 digest, a version number, and the creation and update dates. It only keeps the last version sent. The server **knows neither your master password, nor the encryption key, nor the content of the vault**: it cannot read it, and a leak of its database would only expose encrypted envelopes, which only your master password opens: choose a strong one. Its access log records each request with at most your user identifier, never your email; your IP address is used to limit the request rate. When the synchronisation is on, the application also asks the server for the version of the vault each time it is opened or brought back to the foreground: the server therefore sees when you use the application, never what you do in it. Source code: <https://github.com/FloRobart/subrosa-api> and <https://github.com/FloRobart/subrosa-database>.

No other destination: apart from these two servers, the server that delivers the web version and, if you turn their icons on, the websites of your accounts, the application calls no other service.

# Website icons (optional)

The application can show the icon of the website of each account instead of its first letter. This option is **off by default**: the application proposes it once, and you can change it at any time in *Settings > Icônes des sites* (website icons).

When it is on:

- For each account whose address (or else its title or its Android application) names a public website, the application asks **that website directly**, over HTTPS, for its home page then its icon, the way a browser does. No SubRosa server and no third-party icon service is involved.
- The website sees what any visitor shows: your IP address, the time of the request and a generic browser identity (no cookie, no account). It may infer that someone at your IP address probably has an account there. As for any connection, your Internet or DNS provider sees the name of the website.
- **Nothing from the vault is sent**: no user name, no password, no full address of the account, only the name of the website needed to reach it.
- The application never contacts an IP address, `localhost` or a local network name (`.local`, `.lan`, `.home.arpa`…), and only follows redirections towards other public websites over HTTPS.
- Each website is asked again only after 60 days (14 days if it had no icon, 1 day if it could not be reached).

Turning the option off erases at once every icon kept and their key.

# Web version

The web version (<https://app.subrosa.florobart.fr>) is the same application, opened in a browser. It requires an account: it only works with the synchronisation.

- **The vault is never stored in the browser.** It is downloaded from the synchronisation server in its encrypted envelope, then opened in the page with your master password. Each change is sent back to the server at once, encrypted the same way. The vault only stays in the memory of the page: closing or reloading the page forgets it. The synchronisation server receives nothing more than with the installed application.
- **What the browser keeps**, in the local storage of the website: your email address and the session token, encrypted with a key that the browser keeps as well; your preferences (theme, delays, password generator options); the synchronisation state of the open vault and the identifier of the vault opened last, to offer it first. This encryption keeps them from being read at a glance, not from being read by a program running in the page: only use the web version on a computer you trust.
- **Logging out** removes from the browser the session token, the open vault and what linked it to the server. Your email address stays, to fill in the next login.
- **The server of the web version** (`app.subrosa.florobart.fr`) sends the code of the application to the browser at each visit. Like any website, it sees your IP address, the time, the files requested and the name of your browser, and records them in an access log limited in size, which only keeps the most recent requests. It receives nothing from your vault or your account: the page itself calls FlorAccess and the synchronisation server.
- **The code comes from the server.** This is how every website works: you trust its author to serve the published code. The installed application only changes with its updates.
- **No cookie, no resource from another website**: the web version sets no cookie and loads no script, font or image from another website.

# Retention

- **On the device**: until you delete the vault or uninstall the application. The account session lasts until you log out or the token expires.
- **In the browser (web version)**: the vault, until the page is closed; the session token, until you log out or it expires; your email address and your preferences, until the account is deleted or the data of the website is cleared in the browser.
- **On the synchronisation server**: a vault is kept until you delete it. A deleted vault is erased **at once and for good**: the server keeps no copy of it, and it cannot be restored.
- **On FlorAccess**: your email address is kept as long as your account exists.
- **Website icons**: in the cache of the application, asked again after 60 days at most, and erased as soon as you turn the option off (the system may also empty this cache to free space).

# Deleting your data

- **Delete the vault from the server**: in the installed application (the web version does not offer it), *Settings > Account and synchronisation > Vaults on the server*, menu of the vault, *Delete from the server* (the vault must be unlocked). The file on the device is not touched. The erasure on the server is immediate and permanent.
- **Log out**: *Settings > Account and synchronisation > Log out*. The session token is removed from the device and the synchronisation stops; the vault stays on the device.
- **Web version**: *Settings > Account and synchronisation > Log out* removes the session token and the open vault from the browser. Clearing the data of the website `app.subrosa.florobart.fr` in the settings of the browser removes the rest (email address, preferences).
- **Delete the vault from the device**: *Settings > KeePass file > Delete the vault from this device* (irreversible, export a copy first if needed).
- **Erase the website icons**: *Settings > Icônes des sites* (website icons), turn the option off.
- **Uninstalling the application** removes everything it kept on the device: the vault, the preferences, the website icons, the biometric key and the tokens. Since the Android backups are disabled, no copy remains in the cloud.
- **Delete your account**: in the application, *Settings > Account and synchronisation > Delete my account* (the master password of the open vault is asked). All your vaults are first erased from the synchronisation server, **at once and for good**, then your FlorAccess account is deleted. The vaults of the device are not touched. You can also write to the contact address below.

# Android permissions

| Permission or service | Why |
| --- | --- |
| `INTERNET` | Only for the account login, the synchronisation and the website icons, all optional. |
| `USE_BIOMETRIC` | Optional biometric unlock. |
| Autofill service | Optional, enabled by you in the Android settings. |
| File access | No storage permission: importing and exporting a file go through the system file picker, for the single file you choose. |

# What the application does not do

- No analytics, no advertising, no crash reporting, no third-party SDK.
- No data sold, rented or shared with third parties.
- No access to the contacts, the location, the camera, the microphone or the SMS.
- No network connection without an account, except to the websites of your accounts if you turn their icons on (the web version requires an account).
- No cookie in the web version.

# Children

SubRosa is not aimed at children and knowingly collects no data about them.

# Changes

This policy is published with the source code of the application. Any change is published at the same place, with its update date.

# Contact

For any question about your data: [florobart.github@gmail.com](mailto:florobart.github@gmail.com).
