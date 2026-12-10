import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/domain/models/website_icons/website_icon.dart';
import 'package:subrosa_app/domain/use_cases/website_icons/website_icons_usecase.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';
import 'package:subrosa_app/ui/vault/view_models/sync_proposal_viewmodel.dart';

/// True when the user turned the icons of the websites on. False while the settings
/// load: no website is asked before the choice of the user is known.
final websiteIconsEnabledProvider = Provider<bool>((ref) {
  return ref.watch(
    appSettingsProvider.select(
      (settings) => settings.value?.websiteIconsEnabled ?? false,
    ),
  );
});

/// The icon of [website]: null while it loads, when the icons are off, or when the
/// website has no icon the application can show. Kept until the application closes, so
/// that the lists scroll without reloading the icons.
final websiteIconProvider = FutureProvider.family<WebsiteIcon?, String>((
  ref,
  website,
) async {
  if (!ref.watch(websiteIconsEnabledProvider)) {
    return null;
  }

  return ref.read(websiteIconsUseCaseProvider).iconOf(website);
});

/// True while the proposal of the icons of the websites is to be shown: in the
/// application itself, not in the autofill window, once the proposal of the
/// synchronisation is answered (one proposal at a time), until the user answers it or
/// chooses in the settings. Hidden while the settings load, so that it never flashes.
final showWebsiteIconsProposalProvider = Provider<bool>((ref) {
  if (ref.watch(appModeProvider) != AppMode.standard) {
    return false;
  }

  if (ref.watch(showSyncProposalProvider)) {
    return false;
  }

  final settings = ref.watch(appSettingsProvider).value;
  if (settings == null) {
    return false;
  }

  return !settings.websiteIconsEnabled &&
      !settings.websiteIconsProposalAnswered;
});
