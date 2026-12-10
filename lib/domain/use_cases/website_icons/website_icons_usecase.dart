import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/data/repositories/website_icons/website_icon_repository.dart';
import 'package:subrosa_app/data/services/autofill/domain_matching_providers.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/models/website_icons/website_icon.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';

final _logger = Logger('WebsiteIconsUseCase');

/// Provides an instance of [WebsiteIconsUseCase].
final websiteIconsUseCaseProvider = Provider<WebsiteIconsUseCase>((ref) {
  return WebsiteIconsUseCase(
    websiteIconRepository: ref.read(websiteIconRepositoryProvider),
    domainMatcher: ref.read(domainMatcherProvider),
  );
});

/// The icons of the websites, shown in the round avatars of the accounts instead of the
/// first letter of their title, once the user turned them on.
class WebsiteIconsUseCase {
  WebsiteIconsUseCase({
    required this.websiteIconRepository,
    required this.domainMatcher,
  });

  final WebsiteIconRepository websiteIconRepository;
  final DomainMatcher domainMatcher;

  /// Characters found in an email or a web address, never in a domain name used as a
  /// title: the title `alice@example.com` does not name the website `example.com`.
  static final RegExp _nonDomainCharacters = RegExp(r'[\s@/:?#]');

  /*==========*/
  /* WEBSITES */
  /*==========*/
  /// The website whose icon stands for [entry]: the host of its address, else its title
  /// when the title is a domain name (`github.com`), else the website of its Android
  /// application (`com.github.android` gives `github.com`). Null when nothing in the
  /// account names a website of the public Internet: no request is then ever made.
  String? websiteOf(EntrySummary entry) {
    final urlHost = DomainMatcher.hostOf(entry.url);
    if (urlHost != null && domainMatcher.isPublicWebsiteHost(urlHost)) {
      return urlHost;
    }

    final titleHost = _websiteOfTitle(entry.title);
    if (titleHost != null) {
      return titleHost;
    }

    final androidPackage = entry.androidPackage;
    if (androidPackage == null) {
      return null;
    }

    return domainMatcher.websiteOfAndroidPackage(androidPackage);
  }

  /// The website named by a title that is a domain name, like `github.com` or
  /// `www.amazon.fr`: some KeePass clients name the accounts this way.
  String? _websiteOfTitle(String title) {
    final trimmed = title.trim();
    if (!trimmed.contains('.') || trimmed.contains(_nonDomainCharacters)) {
      return null;
    }

    final host = DomainMatcher.hostOf(trimmed);
    if (host == null || !domainMatcher.isPublicWebsiteHost(host)) {
      return null;
    }

    return host;
  }

  /*=======*/
  /* ICONS */
  /*=======*/
  /// The icon of [website], else the one of its registrable domain: a login page like
  /// `login.example.com` often has no icon of its own. Null when neither has an icon the
  /// application can show, the avatar then keeps the first letter. Never throws.
  Future<WebsiteIcon?> iconOf(String website) async {
    try {
      final icon = await websiteIconRepository.iconOf(website);
      if (icon != null) {
        return icon;
      }

      final domain = domainMatcher.registrableDomain(website);
      if (domain == website) {
        return null;
      }

      return await websiteIconRepository.iconOf(domain);
    } on Exception catch (error) {
      /* An icon is never worth an error shown to the user: the first letter stays */
      _logger.warning('Website icon lookup failed: ${error.runtimeType}');
      return null;
    }
  }

  /// Forgets every icon kept on the device, once the user turned the icons off.
  Future<void> forgetIcons() => websiteIconRepository.clear();
}
