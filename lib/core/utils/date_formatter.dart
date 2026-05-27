import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  /// Returns a human-friendly relative presence status (e.g., "Active now", "Active 5m ago")
  static String formatLastActive(DateTime dateTime) {
    final now = DateTime.now().toUtc();
    final difference = now.difference(dateTime.toUtc());

    if (difference.inSeconds < 45) {
      return 'Active now';
    } else if (difference.inMinutes < 60) {
      final mins = difference.inMinutes;
      return 'Active $mins ${mins == 1 ? 'min' : 'mins'} ago';
    } else if (difference.inHours < 24) {
      final hrs = difference.inHours;
      return 'Active $hrs ${hrs == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inDays == 1) {
      return 'Active yesterday at ${DateFormat.jm().format(dateTime.toLocal())}';
    } else if (difference.inDays < 7) {
      return 'Active ${DateFormat('EEEE').format(dateTime.toLocal())} at ${DateFormat.jm().format(dateTime.toLocal())}';
    } else {
      return 'Active on ${DateFormat('MMM d').format(dateTime.toLocal())} at ${DateFormat.jm().format(dateTime.toLocal())}';
    }
  }

  /// Returns exact short clock time (e.g., "4:45 PM")
  static String formatTime(DateTime dateTime) {
    return DateFormat.jm().format(dateTime.toLocal());
  }

  /// Returns fully detailed date time string for log logs
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('MMM d, yyyy - h:mm a').format(dateTime.toLocal());
  }
}
