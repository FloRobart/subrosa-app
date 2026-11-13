/// Public links shown in the "À propos" section of the settings and required by the
/// stores (Google Play asks for a public privacy policy URL).
///
/// Every value is a compile time constant: the section is built without any I/O.
class LegalLinks {
  LegalLinks._();

  /* Privacy policy */
  // TODO(publication): replace with the public URL where PRIVACY_POLICY.md is hosted
  // (GitHub Pages, or the raw file of the repository) and declare the same URL in the
  // Play Console. The value below assumes the repository https://github.com/FloRobart/subrosa-app.
  static const String privacyPolicyUrl =
      'https://github.com/FloRobart/subrosa-app/blob/main/PRIVACY_POLICY.md';

  /* Source code */
  // TODO(publication): confirm the public repository of the application.
  static const String sourceCodeUrl = 'https://github.com/FloRobart/subrosa-app';

  /* Licence */
  /// Name of the licence, as shown to the user. The full text is in COPYING.md.
  static const String licenseName = 'GNU General Public License v3.0';

  /// Official text of the licence, published by the Free Software Foundation.
  static const String licenseTextUrl = 'https://www.gnu.org/licenses/gpl-3.0.html';
}
