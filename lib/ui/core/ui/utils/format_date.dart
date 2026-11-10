import 'package:intl/intl.dart';

/// Formats a date for the user, in the local time zone.
String formatDate(DateTime date, {String pattern = 'dd MMMM yyyy à HH:mm'}) {
  return DateFormat(pattern).format(date.toLocal());
}
