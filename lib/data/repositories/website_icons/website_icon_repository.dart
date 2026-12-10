import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/website_icons/website_icon_cache_local.dart';
import 'package:subrosa_app/data/repositories/website_icons/website_icon_repository_impl.dart';
import 'package:subrosa_app/data/services/security/secure_storage_service.dart';
import 'package:subrosa_app/data/services/website_icons/website_icon_downloader.dart';
import 'package:subrosa_app/data/services/website_icons/website_icon_normalizer.dart';
import 'package:subrosa_app/domain/models/website_icons/website_icon.dart';

/// Provides an instance of [WebsiteIconRepository].
final websiteIconRepositoryProvider = Provider<WebsiteIconRepository>((ref) {
  return WebsiteIconRepositoryImpl(
    cache: WebsiteIconCacheLocal(
      secureStorage: ref.read(secureStorageServiceProvider),
    ),
    downloader: ref.read(websiteIconDownloaderProvider),
    normalizer: ref.read(websiteIconNormalizerProvider),
  );
});

/// Repository interface for the icons of the websites.
abstract class WebsiteIconRepository {
  /// The icon of [website], from the cache of the device, else from the website itself.
  /// Null when the website has no icon the application can show, or cannot be reached.
  Future<WebsiteIcon?> iconOf(String website);

  /// Forgets every icon kept on the device.
  Future<void> clear();
}
