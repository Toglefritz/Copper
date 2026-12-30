/// Contains extensions on the [DateTime] class.
extension DateTimeExtensions on DateTime {
  /// Returns a string representation of the date in the format 'yyyy-MM-dd \n HH:mm AM/PM'.
  ///
  /// The hour is 24-hour and zero-padded (00-23), and an AM or PM suffix is appended based on whether the hour is
  /// before or after noon.
  String get formattedDateTime {
    // Format the date portion of the DateTime object.
    final String formattedDate = '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
    
    // Formate the time portion of the DateTime object using a zero-padded 24-hour clock.
    final String formattedTime = '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

    // Determine if the time is in the AM or PM period.
    final String period = hour >= 12 ? 'PM' : 'AM';

    final String formattedTimeWithPeriod = '$formattedTime $period';

    // Return the formatted date and time.
    return '$formattedDate \n $formattedTimeWithPeriod';
  }
}
