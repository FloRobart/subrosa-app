import 'package:flutter/foundation.dart';
import 'package:subrosa_app/config/constantes.dart';

/// The icon of a website, ready to be shown in the round avatar of an account.
@immutable
class WebsiteIcon {
  const WebsiteIcon({required this.pngBytes, required this.isOpaque});

  /// The icon re-encoded by the application as a square PNG, whatever the website sent.
  final Uint8List pngBytes;

  /// True when no corner of the icon is transparent: a square tile, like the
  /// `apple-touch-icon` of most websites. Such an icon fills the whole circle, while a
  /// transparent one is drawn smaller on a plain background.
  final bool isOpaque;
}

/// How the request of the icon of a website ended.
enum WebsiteIconOutcome {
  /// The website has an icon the application can show.
  found,

  /// The website answered, but none of its icons can be shown (an SVG icon only, or
  /// no icon at all).
  missing,

  /// The website could not be reached: no network, unknown name, no HTTPS...
  unreachable,
}

/// The result of the request of the icon of a website, kept by the cache of the
/// device until it is too old (see [isExpiredAt]).
@immutable
class WebsiteIconLookup {
  const WebsiteIconLookup.found(
    WebsiteIcon this.icon, {
    required this.checkedAt,
  }) : outcome = WebsiteIconOutcome.found;

  const WebsiteIconLookup.missing({required this.checkedAt})
    : outcome = WebsiteIconOutcome.missing,
      icon = null;

  const WebsiteIconLookup.unreachable({required this.checkedAt})
    : outcome = WebsiteIconOutcome.unreachable,
      icon = null;

  final WebsiteIconOutcome outcome;

  /// The icon, only when [outcome] is [WebsiteIconOutcome.found].
  final WebsiteIcon? icon;

  /// When the website was asked for its icon.
  final DateTime checkedAt;

  /// How long the lookup is trusted: an icon changes rarely, while a website that
  /// could not be reached may be back online tomorrow.
  Duration get lifetime {
    return switch (outcome) {
      WebsiteIconOutcome.found => Constantes.websiteIconFoundLifetime,
      WebsiteIconOutcome.missing => Constantes.websiteIconMissingLifetime,
      WebsiteIconOutcome.unreachable =>
        Constantes.websiteIconUnreachableLifetime,
    };
  }

  /// True once the lookup is older than its [lifetime]: the website is then asked
  /// again, so that a new icon, or a website back online, shows up.
  bool isExpiredAt(DateTime now) => !now.isBefore(checkedAt.add(lifetime));
}
