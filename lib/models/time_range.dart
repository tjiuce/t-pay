enum TimeRange {
  oneDay('1D', 'Last 24 hours'),
  oneWeek('1W', 'Last 7 days'),
  oneMonth('1M', 'Last 30 days'),
  all('All', 'All time');

  const TimeRange(this.shortLabel, this.description);

  final String shortLabel;
  final String description;

  /// Returns the inclusive lower-bound timestamp for this slicer, or null for [all].
  DateTime? startDate(DateTime now) {
    switch (this) {
      case TimeRange.oneDay:
        return now.subtract(const Duration(hours: 24));
      case TimeRange.oneWeek:
        return now.subtract(const Duration(days: 7));
      case TimeRange.oneMonth:
        return now.subtract(const Duration(days: 30));
      case TimeRange.all:
        return null;
    }
  }
}
