import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/assets.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';
import 'package:subrosa_app/utils/public_suffix_list.dart';

/// Provides the public suffix list of the application. The list is parsed once at
/// startup from the bundled asset and injected with [loadBundledPublicSuffixList].
final publicSuffixListProvider = Provider<PublicSuffixList>((ref) {
  throw StateError(
    'The public suffix list is loaded at startup, see loadBundledPublicSuffixList.',
  );
});

/// Provides the [DomainMatcher] of the application.
final domainMatcherProvider = Provider<DomainMatcher>((ref) {
  return DomainMatcher(ref.read(publicSuffixListProvider));
});

/// Reads and parses the public suffix list bundled with the application.
Future<PublicSuffixList> loadBundledPublicSuffixList() async {
  final text = await rootBundle.loadString(Assets.publicSuffixList);

  return PublicSuffixList.parse(text);
}
