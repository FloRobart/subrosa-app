#!/usr/bin/env python3
"""
Builds every image of the SubRosa brand from the original artwork, branding/subrosa-logo.jpg:
a crimson shield holding a rose and a keyhole, on a navy square.

Written into the application:
  - assets/icons/
      icon-1024.png, icon-512.png, icon-192.png, icon-32.png   the icon as a rounded square: logo of
                                                               the application and legacy Android icon
      icon_foreground_transparent.png                          foreground layer of the Android adaptive icon
      icon_foreground_transparent_monochrome.png               monochrome layer (themed icons of Android 13+)
  - android/app/src/main/res/drawable-<density>/ic_subrosa_autofill.png
                                                               emblem of the autofill suggestions (24 dp)
  - windows/runner/resources/app_icon.ico                      every size Windows asks for, 16 to 256 pixels
  - fastlane/metadata/android/<language>/images/               icon.png and featureGraphic.png, read by F-Droid

The Android resources (mipmaps, drawables and ic_launcher.xml) are generated from assets/icons/ by
flutter_launcher_icons, configured in pubspec.yaml: scripts/generate_icons_from_assets.sh runs both.

Optional targets, the other repositories of the ecosystem:
  --vitrine <folder of subrosa-vitrine>   public/favicon.ico, public/icons/ and src/assets/logo.png
  --api <folder of subrosa-api>           public/icons/favicon.ico and favicon.png

Needs Pillow (pip install pillow). Run it from anywhere, after a change of the artwork:

    python3 scripts/generate_brand_icons.py
    python3 scripts/generate_brand_icons.py --vitrine ../subrosa-vitrine --api ../subrosa-api
"""
import argparse
import math
import statistics
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

APP_FOLDER = Path(__file__).resolve().parent.parent
ARTWORK_PATH = APP_FOLDER / 'branding' / 'subrosa-logo.jpg'
ICONS_FOLDER = APP_FOLDER / 'assets' / 'icons'
FONTS_FOLDER = APP_FOLDER / 'assets' / 'fonts'
WINDOWS_ICON_PATH = APP_FOLDER / 'windows' / 'runner' / 'resources' / 'app_icon.ico'
ANDROID_RESOURCES_FOLDER = APP_FOLDER / 'android' / 'app' / 'src' / 'main' / 'res'
FASTLANE_FOLDER = APP_FOLDER / 'fastlane' / 'metadata' / 'android'

# Every image is drawn at this size, then reduced: smooth edges at every size
MASTER_SIZE = 1024

# Rounded corners of the square icons, as a share of their side (same as the previous icon)
CORNER_RADIUS_RATIO = 0.22

# Width of the border of the artwork read to find the color of its background
BACKGROUND_SAMPLE_BORDER = 24

# Distance to the background color, in RGB units, under which a pixel is background. The noise of the
# JPEG compression stays under 10. Between both values the pixel is a blend: the edge of the emblem.
TRANSPARENT_DISTANCE = 12
OPAQUE_DISTANCE = 100

# The lightest channel of a pixel above this is part of the white keyhole, below it part of the
# crimson shield (whose green and blue channels stay low). Used by the monochrome layer.
KEYHOLE_LIGHTNESS_START = 110
KEYHOLE_LIGHTNESS_END = 190

# The emblem fills 54 % of the height of the artwork: a little small next to the other icons of a
# launcher. The icons enlarge it, and enlarge it more at the small sizes (favicons, Windows title bar)
# where its drawing would otherwise vanish. It still fits the safe circle of the maskable icons.
EMBLEM_SCALE = 1.15
SMALL_ICON_EMBLEM_SCALE = 1.4
SMALL_ICON_LARGEST_SIDE = 48

# flutter_launcher_icons draws the foreground of the adaptive icon with an inset of 16 % on each
# side of the 108 dp layer: the image covers 73.44 dp, while Android shows the 72 dp in the middle.
# The emblem keeps the size it has in the icons, relative to what Android shows.
ADAPTIVE_LAYER_DP = 108
ADAPTIVE_VISIBLE_DP = 72
ADAPTIVE_FOREGROUND_INSET = 0.16

# Icon of the autofill suggestions, loaded by name by flutter_autofill_service (see AndroidManifest.xml):
# 24 dp per screen density, the emblem drawn in the 22 dp in the middle
AUTOFILL_ICON_FILE_NAME = 'ic_subrosa_autofill.png'
AUTOFILL_ICON_DENSITY_SIZES = {'mdpi': 24, 'hdpi': 36, 'xhdpi': 48, 'xxhdpi': 72, 'xxxhdpi': 96}
AUTOFILL_ICON_CONTENT_RATIO = 22 / 24

# Sizes of the Windows icon: title bar, taskbar, Explorer views and high density screens
WINDOWS_ICON_SIZES = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]

# Sizes of the favicon.ico of the websites
FAVICON_SIZES = [16, 32, 48]

# Banner of the store listing (F-Droid, Google Play): 1024 x 500, no transparency
FEATURE_GRAPHIC_SIZE = (1024, 500)
FEATURE_GRAPHIC_TAGLINES = {
    'fr-FR': ['Gestionnaire de mots de passe', 'compatible KeePass'],
    'en-US': ['KeePass-compatible', 'password manager'],
}


def load_artwork() -> Image.Image:
    """The original artwork, as a square of MASTER_SIZE pixels."""
    artwork = Image.open(ARTWORK_PATH).convert('RGB')
    if artwork.size != (MASTER_SIZE, MASTER_SIZE):
        artwork = artwork.resize((MASTER_SIZE, MASTER_SIZE), Image.LANCZOS)

    return artwork


def find_background_color(artwork: Image.Image) -> tuple[int, int, int]:
    """The navy of the artwork: the median color of its border, which only holds background."""
    pixels = artwork.load()
    size = artwork.width
    border = BACKGROUND_SAMPLE_BORDER

    border_colors = [
        pixels[x, y]
        for y in range(size)
        for x in range(size)
        if x < border or y < border or x >= size - border or y >= size - border
    ]

    return tuple(int(statistics.median(channel)) for channel in zip(*border_colors))


def extract_emblem(artwork: Image.Image, background: tuple[int, int, int]) -> Image.Image:
    """
    The emblem alone, on a transparent background, at its place in the artwork.

    The lines between the petals are the navy of the background: they become transparent too,
    so the emblem keeps its drawing on any background. On the edges, the blend with the navy is
    removed from the color: drawn back on the navy, the emblem gives exactly the artwork again.
    """
    source_pixels = artwork.load()
    emblem = Image.new('RGBA', artwork.size, (0, 0, 0, 0))
    emblem_pixels = emblem.load()

    for y in range(artwork.height):
        for x in range(artwork.width):
            color = source_pixels[x, y]
            opacity = _opacity_from_distance(math.dist(color, background))
            if opacity == 0:
                continue

            emblem_pixels[x, y] = (*_remove_background_blend(color, background, opacity), round(opacity * 255))

    return emblem


def _opacity_from_distance(distance: float) -> float:
    """Opacity of a pixel, from 0 (background) to 1 (emblem), given its distance to the background."""
    if distance <= TRANSPARENT_DISTANCE:
        return 0.0

    if distance >= OPAQUE_DISTANCE:
        return 1.0

    return (distance - TRANSPARENT_DISTANCE) / (OPAQUE_DISTANCE - TRANSPARENT_DISTANCE)


def _remove_background_blend(
    color: tuple[int, int, int],
    background: tuple[int, int, int],
    opacity: float,
) -> tuple[int, int, int]:
    """The color of the emblem alone, knowing that the pixel shows it over the background."""
    return tuple(
        max(0, min(255, round((channel - (1 - opacity) * background_channel) / opacity)))
        for channel, background_channel in zip(color, background)
    )


def monochrome_emblem(emblem: Image.Image) -> Image.Image:
    """
    The emblem in white, for the themed icons of Android: Android only reads the opacity and
    paints it with the colors of the theme. The keyhole is cut out of the shield, like the lines
    between the petals, or it would disappear into the shield.
    """
    emblem_pixels = emblem.load()
    opacity = Image.new('L', emblem.size, 0)
    opacity_pixels = opacity.load()

    for y in range(emblem.height):
        for x in range(emblem.width):
            red, green, blue, alpha = emblem_pixels[x, y]
            if alpha == 0:
                continue

            keyhole_share = _keyhole_share(min(red, green, blue))
            opacity_pixels[x, y] = round(alpha * (1 - keyhole_share))

    monochrome = Image.new('RGBA', emblem.size, (255, 255, 255, 0))
    monochrome.putalpha(opacity)
    return monochrome


def _keyhole_share(lightest_channel: int) -> float:
    """How much a pixel belongs to the white keyhole, from 0 (crimson) to 1 (white)."""
    if lightest_channel <= KEYHOLE_LIGHTNESS_START:
        return 0.0

    if lightest_channel >= KEYHOLE_LIGHTNESS_END:
        return 1.0

    return (lightest_channel - KEYHOLE_LIGHTNESS_START) / (KEYHOLE_LIGHTNESS_END - KEYHOLE_LIGHTNESS_START)


def scaled_around_center(image: Image.Image, scale: float) -> Image.Image:
    """The image enlarged or reduced around its center, on a transparent canvas of the same size."""
    scaled_size = round(image.width * scale)
    scaled = image.resize((scaled_size, scaled_size), Image.LANCZOS)

    canvas = Image.new('RGBA', image.size, (0, 0, 0, 0))
    offset = (image.width - scaled_size) // 2
    if scale <= 1:
        canvas.paste(scaled, (offset, offset))
    else:
        canvas.paste(scaled.crop((-offset, -offset, -offset + image.width, -offset + image.height)), (0, 0))

    return canvas


def square_icon(emblem: Image.Image, background: tuple[int, int, int], emblem_scale: float) -> Image.Image:
    """The artwork redrawn without the JPEG noise: the emblem, enlarged, on a plain navy square."""
    square = Image.new('RGBA', emblem.size, (*background, 255))
    square.alpha_composite(scaled_around_center(emblem, emblem_scale))
    return square


def rounded_square_icon(square: Image.Image) -> Image.Image:
    """The square icon with rounded corners, transparent outside."""
    supersampling = 4
    big_size = square.width * supersampling
    big_mask = Image.new('L', (big_size, big_size), 0)
    ImageDraw.Draw(big_mask).rounded_rectangle(
        (0, 0, big_size - 1, big_size - 1),
        radius=round(big_size * CORNER_RADIUS_RATIO),
        fill=255,
    )

    rounded = square.copy()
    rounded.putalpha(big_mask.resize(square.size, Image.LANCZOS))
    return rounded


def fitted_in_square(image: Image.Image, side: int) -> Image.Image:
    """The visible part of the image, reduced to fit a transparent square of this side."""
    cropped = image.crop(image.getbbox())
    scale = side / max(cropped.size)
    resized = cropped.resize((round(cropped.width * scale), round(cropped.height * scale)), Image.LANCZOS)

    square = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    square.paste(resized, ((side - resized.width) // 2, (side - resized.height) // 2))
    return square


def fitted_with_margin(image: Image.Image, side: int, content_ratio: float) -> Image.Image:
    """The visible part of the image, fitted in the middle of a transparent square, with a margin."""
    content_side = round(side * content_ratio)
    square = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    offset = (side - content_side) // 2
    square.paste(fitted_in_square(image, content_side), (offset, offset))
    return square


def resized(image: Image.Image, side: int) -> Image.Image:
    return image.resize((side, side), Image.LANCZOS)


def save_png(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)
    print(f'  {path}  ({image.width}x{image.height})')


def save_ico(icons: 'RoundedIcons', sizes: list[int], path: Path) -> None:
    """An .ico holding one image per size, each reduced from the icon drawn for its size."""
    path.parent.mkdir(parents=True, exist_ok=True)
    frames = [icons.at(size) for size in sorted(sizes)]
    largest = frames[-1]
    largest.save(path, sizes=[frame.size for frame in frames], append_images=frames[:-1])
    print(f'  {path}  ({", ".join(str(size) for size in sorted(sizes))})')


class RoundedIcons:
    """The icon as a rounded square, drawn with a larger emblem for the small sizes."""

    def __init__(self, emblem: Image.Image, background: tuple[int, int, int]):
        self.large = rounded_square_icon(square_icon(emblem, background, EMBLEM_SCALE))
        self.small = rounded_square_icon(square_icon(emblem, background, SMALL_ICON_EMBLEM_SCALE))

    def at(self, side: int) -> Image.Image:
        source = self.small if side <= SMALL_ICON_LARGEST_SIDE else self.large
        return resized(source, side)


def feature_graphic(emblem: Image.Image, background: tuple[int, int, int], taglines: list[str]) -> Image.Image:
    """The banner of the store listing: the emblem on the left, the name and the tagline on the right."""
    width, height = FEATURE_GRAPHIC_SIZE
    banner = Image.new('RGBA', FEATURE_GRAPHIC_SIZE, (*background, 255))

    emblem_height = 340
    emblem_center = (250, height // 2)

    # A faint crimson glow behind the emblem, blurred by a reduction then an enlargement
    glow_radius = 230
    glow = Image.new('L', FEATURE_GRAPHIC_SIZE, 0)
    ImageDraw.Draw(glow).ellipse(
        (
            emblem_center[0] - glow_radius,
            emblem_center[1] - glow_radius,
            emblem_center[0] + glow_radius,
            emblem_center[1] + glow_radius,
        ),
        fill=70,
    )
    glow = glow.resize((width // 32, height // 32), Image.BOX).resize(FEATURE_GRAPHIC_SIZE, Image.BICUBIC)
    crimson_layer = Image.new('RGBA', FEATURE_GRAPHIC_SIZE, (165, 25, 55, 255))
    crimson_layer.putalpha(glow)
    banner.alpha_composite(crimson_layer)

    cropped_emblem = emblem.crop(emblem.getbbox())
    emblem_width = round(cropped_emblem.width * emblem_height / cropped_emblem.height)
    sized_emblem = cropped_emblem.resize((emblem_width, emblem_height), Image.LANCZOS)
    banner.alpha_composite(sized_emblem, (emblem_center[0] - emblem_width // 2, emblem_center[1] - emblem_height // 2))

    draw = ImageDraw.Draw(banner)
    title_font = ImageFont.truetype(str(FONTS_FOLDER / 'Roboto-Bold.ttf'), 120)
    tagline_font = ImageFont.truetype(str(FONTS_FOLDER / 'Roboto-Medium.ttf'), 38)

    text_left = 470
    draw.text((text_left, 120), 'SubRosa', font=title_font, fill=(255, 255, 255))
    for line_index, line in enumerate(taglines):
        draw.text((text_left + 4, 284 + line_index * 50), line, font=tagline_font, fill=(242, 196, 206))

    return banner.convert('RGB')


def write_application_images(emblem: Image.Image, background: tuple[int, int, int], icons: RoundedIcons) -> None:
    """Writes the images of this repository."""
    print('Application:')
    for side in [1024, 512, 192, 32]:
        save_png(icons.at(side), ICONS_FOLDER / f'icon-{side}.png')

    adaptive_scale = EMBLEM_SCALE * ADAPTIVE_VISIBLE_DP / (ADAPTIVE_LAYER_DP * (1 - 2 * ADAPTIVE_FOREGROUND_INSET))
    adaptive_foreground = scaled_around_center(emblem, adaptive_scale)
    save_png(adaptive_foreground, ICONS_FOLDER / 'icon_foreground_transparent.png')
    save_png(monochrome_emblem(adaptive_foreground), ICONS_FOLDER / 'icon_foreground_transparent_monochrome.png')

    for density, side in AUTOFILL_ICON_DENSITY_SIZES.items():
        autofill_icon_path = ANDROID_RESOURCES_FOLDER / f'drawable-{density}' / AUTOFILL_ICON_FILE_NAME
        save_png(fitted_with_margin(emblem, side, AUTOFILL_ICON_CONTENT_RATIO), autofill_icon_path)

    save_ico(icons, WINDOWS_ICON_SIZES, WINDOWS_ICON_PATH)

    for language, taglines in FEATURE_GRAPHIC_TAGLINES.items():
        images_folder = FASTLANE_FOLDER / language / 'images'
        save_png(icons.at(512), images_folder / 'icon.png')
        save_png(feature_graphic(emblem, background, taglines), images_folder / 'featureGraphic.png')


def write_vitrine_images(
    vitrine_folder: Path,
    emblem: Image.Image,
    background: tuple[int, int, int],
    icons: RoundedIcons,
) -> None:
    """
    The images of the presentation website. The maskable icon is the plain square: browsers cut it
    to their own shape, and the emblem stays inside the safe circle (80 % of the side).
    apple-touch-icon.png and og-image.png are made by the website itself (npm run og), from logo.png.
    """
    print('Vitrine:')
    public_folder = vitrine_folder / 'public'
    save_ico(icons, FAVICON_SIZES, public_folder / 'favicon.ico')
    for side in [32, 192, 512]:
        save_png(icons.at(side), public_folder / 'icons' / f'icon-{side}.png')

    save_png(resized(square_icon(emblem, background, EMBLEM_SCALE), 512), public_folder / 'icons' / 'icon-maskable-512.png')
    save_png(fitted_in_square(emblem, 512), vitrine_folder / 'src' / 'assets' / 'logo.png')


def write_api_images(api_folder: Path, icons: RoundedIcons) -> None:
    """The favicon served by the synchronisation API (GET /favicon.ico)."""
    print('API:')
    icons_folder = api_folder / 'public' / 'icons'
    save_ico(icons, FAVICON_SIZES + [64], icons_folder / 'favicon.ico')
    save_png(icons.at(64), icons_folder / 'favicon.png')


def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description='Builds every image of the SubRosa brand from its artwork.')
    parser.add_argument('--vitrine', type=Path, help='folder of the subrosa-vitrine repository')
    parser.add_argument('--api', type=Path, help='folder of the subrosa-api repository')
    return parser.parse_args()


def main() -> None:
    arguments = parse_arguments()

    artwork = load_artwork()
    background = find_background_color(artwork)
    emblem = extract_emblem(artwork, background)
    print(f'Background of the artwork: #{background[0]:02X}{background[1]:02X}{background[2]:02X}')

    icons = RoundedIcons(emblem, background)
    write_application_images(emblem, background, icons)

    if arguments.vitrine:
        write_vitrine_images(arguments.vitrine.resolve(), emblem, background, icons)

    if arguments.api:
        write_api_images(arguments.api.resolve(), icons)


if __name__ == '__main__':
    main()
