class DateFormatter {
  static String formatDate(DateTime dateTime) {
    // Format date : JJ/MM/AAAA
    String day = dateTime.day.toString().padLeft(2, '0');
    String month = dateTime.month.toString().padLeft(2, '0');
    String year = dateTime.year.toString();
    return '$day/$month/$year';
  }

  static String formatTime(DateTime dateTime) {
    // Heure : 24h
    String hour = dateTime.hour.toString().padLeft(2, '0');
    String minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
