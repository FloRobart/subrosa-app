#!/bin/sh
# Regenerates every icon of the application from the artwork branding/subrosa-logo.jpg:
#   1. scripts/generate_brand_icons.py writes assets/icons/, the Windows icon and the F-Droid images;
#   2. flutter_launcher_icons (configured in pubspec.yaml) writes the Android icons from assets/icons/.
#
# To also update the website and the API: python3 scripts/generate_brand_icons.py --help

set -e

cd "$(dirname "$0")/.."

python3 scripts/generate_brand_icons.py
dart run flutter_launcher_icons
