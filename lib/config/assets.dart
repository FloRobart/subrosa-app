/// Paths of the assets bundled with the application.
class Assets {
  Assets._();

  static const dotEnvPath = '.env';

  /* Icons */
  static const logo32 = 'assets/icons/icon-32.png';
  static const logo192 = 'assets/icons/icon-192.png';
  static const logo512 = 'assets/icons/icon-512.png';
  static const logo1024 = 'assets/icons/icon-1024.png';

  /* Public suffix list (publicsuffix.org), used to compare the websites of the autofill */
  static const publicSuffixList = 'assets/public_suffix_list.dat';

  /* Themes bundled with the application, every file follows the schema of ThemeDefinition */
  static const bundledThemes = [
    'assets/themes/subrosa_light.json',
    'assets/themes/subrosa_dark.json',
    'assets/themes/ocean_light.json',
    'assets/themes/ocean_dark.json',
    'assets/themes/forest_light.json',
    'assets/themes/forest_dark.json',
  ];
}
