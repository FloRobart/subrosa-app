import 'package:clock/clock.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/website_icons/website_icon_cache_local.dart';
import 'package:subrosa_app/data/repositories/website_icons/website_icon_repository.dart';
import 'package:subrosa_app/data/services/website_icons/website_icon_downloader.dart';
import 'package:subrosa_app/data/services/website_icons/website_icon_normalizer.dart';
import 'package:subrosa_app/domain/models/website_icons/website_icon.dart';
import 'package:subrosa_app/utils/concurrency_limiter.dart';

/// The icons of the websites: the cache of the device first, the website itself when the
/// cache has nothing recent enough.
class WebsiteIconRepositoryImpl implements WebsiteIconRepository {
  WebsiteIconRepositoryImpl({
    required this.cache,
    required this.downloader,
    required this.normalizer,
  });

  final WebsiteIconCacheLocal cache;
  final WebsiteIconDownloader downloader;
  final WebsiteIconNormalizer normalizer;

  /// A long list of accounts asks a few websites at a time, not all of them at once.
  final ConcurrencyLimiter _downloads = ConcurrencyLimiter(
    Constantes.websiteIconMaxParallelDownloads,
  );

  /// The lookups in progress, by website: two accounts of the same website share one.
  final Map<String, Future<WebsiteIcon?>> _lookupsInProgress = {};

  /// Increased by [clear]: a lookup started before it is not kept after it.
  int _clearCount = 0;

  @override
  Future<WebsiteIcon?> iconOf(String website) {
    final inProgress = _lookupsInProgress[website];
    if (inProgress != null) {
      return inProgress;
    }

    final lookup = _iconFromCacheOrWebsite(website);
    _lookupsInProgress[website] = lookup;

    return lookup.whenComplete(() => _lookupsInProgress.remove(website));
  }

  @override
  Future<void> clear() {
    _clearCount++;

    return cache.clear();
  }

  Future<WebsiteIcon?> _iconFromCacheOrWebsite(String website) async {
    // Taken before the first await: a clear that happens while the cache is being read
    // must also discard the answer of the website
    final clearCountAtStart = _clearCount;

    final cached = await cache.read(website);
    if (cached != null) {
      return cached.icon;
    }

    final lookup = await _downloads.run(() => _askWebsite(website));
    if (clearCountAtStart == _clearCount) {
      await cache.write(website, lookup);
    }

    return lookup.icon;
  }

  /// Asks [website] for its icon: its candidates are tried in order, until one of them
  /// is an image the application can show.
  Future<WebsiteIconLookup> _askWebsite(String website) async {
    final List<Uri> addresses;
    try {
      addresses = await downloader.iconAddressesOf(website);
    } on WebsiteUnreachableException {
      return WebsiteIconLookup.unreachable(checkedAt: clock.now());
    }

    for (final address in addresses) {
      final bytes = await downloader.downloadImage(address);
      if (bytes == null) {
        continue;
      }

      final icon = await normalizer.normalize(bytes);
      if (icon != null) {
        return WebsiteIconLookup.found(icon, checkedAt: clock.now());
      }
    }

    return WebsiteIconLookup.missing(checkedAt: clock.now());
  }
}
