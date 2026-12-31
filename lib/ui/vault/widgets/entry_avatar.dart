import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/models/website_icons/website_icon.dart';
import 'package:subrosa_app/domain/use_cases/website_icons/website_icons_usecase.dart';
import 'package:subrosa_app/ui/core/themes/avatar_colors.dart';
import 'package:subrosa_app/ui/vault/view_models/website_icons_viewmodel.dart';

/// The round avatar of an account: the icon of its website once the user turned the
/// icons on and the website has one, the first letter of its title otherwise (and
/// while the icon loads).
class EntryAvatar extends ConsumerWidget {
  const EntryAvatar({super.key, required this.entry});

  final EntrySummary entry;

  /// Same size as the default [CircleAvatar], the avatar of the first letter.
  static const double _diameter = 40;

  /// A transparent icon is drawn smaller than the circle, which stays visible around it.
  static const double _transparentIconSide = 26;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final icon = _iconOf(ref);
    if (icon == null) {
      return _buildFirstLetter();
    }

    return icon.isOpaque
        ? _buildOpaqueIcon(icon)
        : _buildTransparentIcon(context, icon);
  }

  WebsiteIcon? _iconOf(WidgetRef ref) {
    if (!ref.watch(websiteIconsEnabledProvider)) {
      return null;
    }

    final website = ref.watch(websiteIconsUseCaseProvider).websiteOf(entry);
    if (website == null) {
      return null;
    }

    return ref.watch(websiteIconProvider(website)).value;
  }

  Widget _buildFirstLetter() {
    return CircleAvatar(
      backgroundColor: avatarColorOf(entry.title),
      foregroundColor: Colors.white,
      child: Text(
        entry.title.isEmpty ? '?' : entry.title.characters.first.toUpperCase(),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }

  /// A square tile, like the icon of an application, fills the whole circle.
  Widget _buildOpaqueIcon(WebsiteIcon icon) {
    return CircleAvatar(
      backgroundColor: Colors.transparent,
      backgroundImage: MemoryImage(icon.pngBytes),
    );
  }

  /// A transparent icon is drawn on a white disc, whatever the theme: most icons are
  /// made for the light tabs of a browser, and a black logo would vanish on a dark disc.
  Widget _buildTransparentIcon(BuildContext context, WebsiteIcon icon) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: _diameter,
      height: _diameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Image.memory(
        icon.pngBytes,
        width: _transparentIconSide,
        height: _transparentIconSide,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        excludeFromSemantics: true,
      ),
    );
  }
}
