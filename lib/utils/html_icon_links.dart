/// Reads the icons named by the `<link>` tags of a web page, the way a browser finds the
/// icon of a tab, and sorts them for a small round avatar.
///
/// Only the `<head>` of the page is read, with simple patterns: the page comes from any
/// website, nothing in it is ever run, and an unexpected markup only means that fewer
/// icons are found. The SVG icons are left out, since the engine of the application
/// cannot decode them, and so are the icons made for a dark theme only.
library;

/// Icons that declare a smaller side are tried after the large ones and the tiles.
const int _minLargeIconSide = 48;

final RegExp _headEndPattern = RegExp(r'</head\s*>', caseSensitive: false);
final RegExp _commentPattern = RegExp(r'<!--.*?-->', dotAll: true);
final RegExp _baseTagPattern = RegExp(r'<base\b[^>]*>', caseSensitive: false);
final RegExp _linkTagPattern = RegExp(r'<link\b[^>]*>', caseSensitive: false);
final RegExp _attributePattern = RegExp(
  r'''([^\s"'<>/=]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+)))?''',
);
final RegExp _whitespacePattern = RegExp(r'\s+');
final RegExp _sizePattern = RegExp(
  r'^(\d{1,5})x(\d{1,5})$',
  caseSensitive: false,
);
final RegExp _entityPattern = RegExp(
  r'&(#[xX][0-9a-fA-F]{1,6}|#[0-9]{1,7}|amp|quot|apos|lt|gt);',
);

const Map<String, String> _namedEntities = {
  'amp': '&',
  'quot': '"',
  'apos': "'",
  'lt': '<',
  'gt': '>',
};

/// How well the declared size of an icon suits the avatar, the best first.
enum _SizeFit {
  /// At least as large as the avatar: reduced without loss, the smallest of them is
  /// the lightest to download.
  largeEnough,

  /// No size declared: often an ICO file that holds several sizes.
  unknown,

  /// Smaller than the avatar: enlarged, so blurred, the largest of them the least.
  tooSmall,
}

/// What a `<link>` tag says about the icon it names.
enum _IconRelation {
  /// `rel="icon"` or `rel="shortcut icon"`: the icon of the tabs of a browser.
  icon,

  /// `rel="apple-touch-icon"`: a large square tile, made for the home screen of a phone.
  appleTouchIcon,
}

/// An icon found in the page, with what is needed to sort it.
class _IconCandidate {
  const _IconCandidate({
    required this.address,
    required this.relation,
    required this.declaredSide,
    required this.positionInPage,
  });

  final Uri address;
  final _IconRelation relation;

  /// The largest side declared by the `sizes` attribute, null when none is declared.
  final int? declaredSide;
  final int positionInPage;

  /// 0 for the icons of at least [_minLargeIconSide] pixels, 1 for the tiles of the
  /// phones, 2 for the small icons and the ones whose size is unknown.
  int get group {
    final side = declaredSide;
    if (relation == _IconRelation.icon &&
        side != null &&
        side >= _minLargeIconSide) {
      return 0;
    }

    return relation == _IconRelation.appleTouchIcon ? 1 : 2;
  }

  _SizeFit sizeFitFor(int targetSide) {
    final side = declaredSide;
    if (side == null) {
      return _SizeFit.unknown;
    }

    return side >= targetSide ? _SizeFit.largeEnough : _SizeFit.tooSmall;
  }
}

/// The addresses of the icons named by the page [html] served at [pageAddress], the
/// most suitable for an avatar of [targetSide] pixels first:
/// 1. the icons that declare a side of at least 48 pixels;
/// 2. the `apple-touch-icon` tiles, large but square;
/// 3. the icons without a declared size, or smaller than 48 pixels.
///
/// Within each group, the smallest icon at least as large as [targetSide] comes first,
/// then the icons without a declared size, then the largest of the smaller ones.
///
/// The addresses are absolute, in HTTPS (an `http:` address is upgraded) or `data:`.
List<Uri> iconAddressesOfPage(
  String html, {
  required Uri pageAddress,
  required int targetSide,
}) {
  final head = _headOf(html).replaceAll(_commentPattern, '');
  final baseAddress = _baseAddressOf(head, pageAddress);

  final candidates = <_IconCandidate>[];
  for (final tagMatch in _linkTagPattern.allMatches(head)) {
    final candidate = _candidateOfTag(
      tagMatch.group(0)!,
      baseAddress: baseAddress,
      positionInPage: candidates.length,
    );
    if (candidate != null) {
      candidates.add(candidate);
    }
  }

  candidates.sort(
    (first, second) => _compareCandidates(first, second, targetSide),
  );

  return candidates.map((candidate) => candidate.address).toSet().toList();
}

/// The part of the page before `</head>`, or the whole page when it has none.
String _headOf(String html) {
  final headEnd = _headEndPattern.firstMatch(html);

  return headEnd == null ? html : html.substring(0, headEnd.start);
}

/// The address the relative links of the page are read from: the `<base href>` of the
/// page when it has one, its own address otherwise.
Uri _baseAddressOf(String head, Uri pageAddress) {
  final baseTag = _baseTagPattern.firstMatch(head);
  if (baseTag == null) {
    return pageAddress;
  }

  final href = _attributesOf(baseTag.group(0)!)['href'];
  if (href == null || href.isEmpty) {
    return pageAddress;
  }

  return _resolve(pageAddress, href) ?? pageAddress;
}

/// The icon named by one `<link>` tag, null when the tag names no icon the
/// application can show.
_IconCandidate? _candidateOfTag(
  String tag, {
  required Uri baseAddress,
  required int positionInPage,
}) {
  final attributes = _attributesOf(tag);
  final relation = _relationOf(attributes['rel'] ?? '');
  final href = attributes['href'] ?? '';
  if (relation == null || href.isEmpty) {
    return null;
  }

  if (_isForDarkThemeOnly(attributes['media']) ||
      _isSvg(attributes['type'], href)) {
    return null;
  }

  final address = _iconAddressOf(baseAddress, href);
  if (address == null) {
    return null;
  }

  return _IconCandidate(
    address: address,
    relation: relation,
    declaredSide: _largestDeclaredSide(attributes['sizes']),
    positionInPage: positionInPage,
  );
}

/// The attributes of a tag, by lowercased name. When an attribute is repeated, its
/// first value wins, as in a browser.
Map<String, String> _attributesOf(String tag) {
  /* Without "<link" or "<base" (5 characters) and the closing ">" */
  final inner = tag.substring(5, tag.length - 1);
  final attributes = <String, String>{};

  for (final match in _attributePattern.allMatches(inner)) {
    final name = match.group(1)!.toLowerCase();
    final value = match.group(2) ?? match.group(3) ?? match.group(4) ?? '';
    attributes.putIfAbsent(name, () => _decodeEntities(value.trim()));
  }

  return attributes;
}

_IconRelation? _relationOf(String rel) {
  final tokens = rel.toLowerCase().split(_whitespacePattern);
  if (tokens.contains('icon')) {
    return _IconRelation.icon;
  }

  if (tokens.contains('apple-touch-icon') ||
      tokens.contains('apple-touch-icon-precomposed')) {
    return _IconRelation.appleTouchIcon;
  }

  return null;
}

/// True for an icon meant for a dark theme only, like
/// `media="(prefers-color-scheme: dark)"`: it is often white on transparent.
bool _isForDarkThemeOnly(String? media) {
  final normalised = (media ?? '').toLowerCase();

  return normalised.contains('prefers-color-scheme') &&
      normalised.contains('dark');
}

bool _isSvg(String? type, String href) {
  if ((type ?? '').toLowerCase().contains('svg')) {
    return true;
  }

  final normalisedHref = href.toLowerCase();
  final pathEnd = normalisedHref.indexOf(RegExp(r'[?#]'));
  final hrefPath = pathEnd == -1
      ? normalisedHref
      : normalisedHref.substring(0, pathEnd);

  return hrefPath.endsWith('.svg') ||
      hrefPath.endsWith('.svgz') ||
      normalisedHref.startsWith('data:image/svg');
}

/// The absolute address of an icon: HTTPS (an `http:` link is upgraded, so that the
/// request never travels in clear) or `data:`. Null for any other scheme.
Uri? _iconAddressOf(Uri baseAddress, String href) {
  final address = _resolve(baseAddress, href);
  if (address == null) {
    return null;
  }

  switch (address.scheme) {
    case 'https':
    case 'data':
      return address;
    case 'http':
      return address.replace(scheme: 'https');
    default:
      return null;
  }
}

Uri? _resolve(Uri baseAddress, String href) {
  try {
    return baseAddress.resolve(href);
  } on FormatException {
    return null;
  }
}

/// The largest side declared by a `sizes` attribute like `16x16 32x32`, null when it
/// declares none (or `any`, the size of a vector image).
int? _largestDeclaredSide(String? sizes) {
  int? largestSide;

  for (final token in (sizes ?? '').split(_whitespacePattern)) {
    final match = _sizePattern.firstMatch(token);
    if (match == null) {
      continue;
    }

    final width = int.parse(match.group(1)!);
    final height = int.parse(match.group(2)!);
    final side = width < height ? width : height;
    if (largestSide == null || side > largestSide) {
      largestSide = side;
    }
  }

  return largestSide;
}

int _compareCandidates(
  _IconCandidate first,
  _IconCandidate second,
  int targetSide,
) {
  final byGroup = first.group.compareTo(second.group);
  if (byGroup != 0) {
    return byGroup;
  }

  final firstFit = first.sizeFitFor(targetSide);
  final bySizeFit = firstFit.index.compareTo(
    second.sizeFitFor(targetSide).index,
  );
  if (bySizeFit != 0) {
    return bySizeFit;
  }

  final bySide = _compareSidesWithinFit(
    first.declaredSide,
    second.declaredSide,
    firstFit,
  );
  if (bySide != 0) {
    return bySide;
  }

  return first.positionInPage.compareTo(second.positionInPage);
}

/// Among the icons large enough, the smallest first; among the too small ones, the
/// largest first.
int _compareSidesWithinFit(int? firstSide, int? secondSide, _SizeFit sizeFit) {
  if (firstSide == null || secondSide == null) {
    return 0;
  }

  return sizeFit == _SizeFit.largeEnough
      ? firstSide.compareTo(secondSide)
      : secondSide.compareTo(firstSide);
}

/// [text] with the few character references found in the addresses of the links
/// decoded: `&amp;`, `&quot;`, `&apos;`, `&lt;`, `&gt;` and the numeric ones. A
/// reference to an invalid character is kept as written.
String _decodeEntities(String text) {
  if (!text.contains('&')) {
    return text;
  }

  return text.replaceAllMapped(_entityPattern, (match) {
    final entity = match.group(1)!;
    final namedCharacter = _namedEntities[entity];
    if (namedCharacter != null) {
      return namedCharacter;
    }

    final isHexadecimal = entity.startsWith('#x') || entity.startsWith('#X');
    final codePoint = isHexadecimal
        ? int.tryParse(entity.substring(2), radix: 16)
        : int.tryParse(entity.substring(1));
    if (codePoint == null || codePoint <= 0 || codePoint > 0x10FFFF) {
      return match.group(0)!;
    }

    return String.fromCharCode(codePoint);
  });
}
