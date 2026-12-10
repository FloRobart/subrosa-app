/// Public links shown in the "À propos" section of the settings and required by the
/// stores (Google Play asks for a public privacy policy URL).
///
/// Every value is a compile time constant: the section is built without any I/O.
class LegalLinks {
  LegalLinks._();

  /* Privacy policy */
  /// Page of the website of SubRosa (subrosa-vitrine) that publishes PRIVACY_POLICY.md.
  /// The same URL is declared in the Play Console.
  static const String privacyPolicyUrl =
      'https://subrosa.florobart.fr/confidentialite/';

  /* Source code */
  static const String sourceCodeUrl =
      'https://github.com/FloRobart/subrosa-app';

  /* Licence */
  /// Name of the licence, as shown to the user. The full text is in COPYING.md.
  static const String licenseName = 'GNU General Public License v3.0';

  /// Official text of the licence, published by the Free Software Foundation.
  static const String licenseTextUrl =
      'https://www.gnu.org/licenses/gpl-3.0.html';
}
