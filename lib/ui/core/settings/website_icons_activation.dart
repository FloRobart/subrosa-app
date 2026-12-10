import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/use_cases/website_icons/website_icons_usecase.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';

/// Provides the [WebsiteIconsActivation] shared by the proposal at the top of the vault
/// and the switch of the settings.
final websiteIconsActivationProvider = Provider<WebsiteIconsActivation>((ref) {
  return WebsiteIconsActivation(
    settingsController: ref.read(appSettingsProvider.notifier),
    websiteIconsUseCase: ref.read(websiteIconsUseCaseProvider),
  );
});

/// Turns the icons of the websites on or off, from the proposal shown at the top of the
/// vault or from the settings.
class WebsiteIconsActivation {
  WebsiteIconsActivation({
    required this.settingsController,
    required this.websiteIconsUseCase,
  });

  final AppSettingsController settingsController;
  final WebsiteIconsUseCase websiteIconsUseCase;

  /// Turns the icons on or off, which also answers the proposal for good. Turning them
  /// off forgets every icon kept on the device.
  Future<void> setEnabled(bool enabled) async {
    await settingsController.change((settings) {
      return settings.copyWith(
        websiteIconsEnabled: enabled,
        websiteIconsProposalAnswered: true,
      );
    });

    if (!enabled) {
      await websiteIconsUseCase.forgetIcons();
    }
  }

  /// The user said no to the proposal: it is never shown again, and the switch of the
  /// settings stays available.
  Future<void> declineProposal() {
    return settingsController.change((settings) {
      return settings.copyWith(websiteIconsProposalAnswered: true);
    });
  }
}
