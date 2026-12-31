import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/ui/core/themes/status_colors.dart';

/// Shows how far getting a vault of the server is: the steps done, the one running and
/// the ones to come.
class RemoteVaultAdoptionProgress extends StatelessWidget {
  const RemoteVaultAdoptionProgress({super.key, required this.runningStep});

  final RemoteVaultAdoptionStep runningStep;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        for (final step in RemoteVaultAdoptionStep.values)
          _StepRow(step: step, runningStep: runningStep),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.runningStep});

  final RemoteVaultAdoptionStep step;
  final RemoteVaultAdoptionStep runningStep;

  static const double _markerSize = 24;

  bool get _isDone => step.index < runningStep.index;
  bool get _isRunning => step == runningStep;

  String get _label {
    return switch (step) {
      RemoteVaultAdoptionStep.downloading => 'Téléchargement depuis le serveur',
      RemoteVaultAdoptionStep.decrypting => 'Déchiffrement du coffre',
      RemoteVaultAdoptionStep.saving => 'Enregistrement sur cet appareil',
    };
  }

  Widget _buildMarker(BuildContext context) {
    if (_isRunning) {
      return const CircularProgressIndicator(
        strokeWidth: 3,
        semanticsLabel: 'En cours',
      );
    }
    if (_isDone) {
      return Icon(
        Icons.check_circle,
        color: StatusColors.of(context).success,
        semanticLabel: 'Terminé',
      );
    }

    return Icon(
      Icons.circle_outlined,
      color: Theme.of(context).colorScheme.outline,
      semanticLabel: 'À venir',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    /* A screen reader announces each step when it starts, without being asked */
    return Semantics(
      container: true,
      liveRegion: _isRunning,
      child: Row(
        children: [
          SizedBox.square(dimension: _markerSize, child: _buildMarker(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: _isRunning ? null : theme.colorScheme.onSurfaceVariant,
                fontWeight: _isRunning ? FontWeight.w700 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
