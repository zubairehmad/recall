class DateFormatter {
  DateFormatter._();

  static final _monthPrefix = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String formatDate(DateTime dateTime) {
    final monthPrefix = _monthPrefix[dateTime.month - 1];
    final day = dateTime.day;
    final year = dateTime.year;
    final hour = (dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12)
        .toString()
        .padLeft(2, '0');
    final min = dateTime.minute.toString().padLeft(2, '0');
    final amPmSuff = dateTime.hour >= 12 ? 'PM' : 'AM';

    return "$monthPrefix $day, $year, $hour:$min $amPmSuff";
  }

  static String formatAsDuration(DateTime dateTime, {DateTime? from}) {
    from ??= DateTime.now();
    final duration = from.difference(dateTime);

    if (duration.inSeconds < 60) {
      return 'A moment ago';
    } else if (duration.inMinutes < 60) {
      return '${duration.inMinutes} min${duration.inMinutes == 1 ? '' : 's'} ago';
    } else if (duration.inHours < 24) {
      return '${duration.inHours} hour${duration.inHours == 1 ? '' : 's'} ago';
    } else if (duration.inHours < 48) {
      return 'Yesterday';
    } else if (duration.inDays < 7) {
      return '${duration.inDays} days ago';
    } else if (duration.inDays < 30) {
      final weeks = duration.inDays ~/ 7;
      return '$weeks week${weeks == 1 ? '' : 's'} ago';
    }

    final months =
        (from.year - dateTime.year) * 12 + from.month - dateTime.month;
    if (months < 12) {
      return '$months month${months == 1 ? '' : 's'} ago';
    }

    final years = months ~/ 12;
    return '$years year${years == 1 ? '' : 's'} ago';
  }
}
