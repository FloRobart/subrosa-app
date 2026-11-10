import 'package:subrosa_app/config/constantes.dart';

/// Label of a lock delay chosen in the settings.
String lockDelayLabel(int seconds) {
  if (seconds == Constantes.lockNever) {
    return 'Jamais';
  }
  if (seconds == Constantes.lockImmediately) {
    return 'Immédiatement';
  }

  return _durationLabel(seconds);
}

/// Label of a clipboard delay chosen in the settings.
String clipboardDelayLabel(int seconds) {
  if (seconds <= 0) {
    return 'Ne jamais effacer';
  }

  return 'Après ${_durationLabel(seconds)}';
}

String _durationLabel(int seconds) {
  if (seconds < 60) {
    return '$seconds secondes';
  }

  final minutes = seconds ~/ 60;
  if (minutes < 60) {
    return minutes == 1 ? '1 minute' : '$minutes minutes';
  }

  final hours = minutes ~/ 60;
  return hours == 1 ? '1 heure' : '$hours heures';
}
