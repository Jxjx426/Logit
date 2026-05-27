class RunLog {
  final String id;
  final double distanceInKm;
  final int durationInMinutes;
  final String pace;
  final int avgHeartRate;
  final DateTime date;

  RunLog({
    required this.id,
    required this.distanceInKm,
    required this.durationInMinutes,
    required this.pace,
    required this.avgHeartRate,
    required this.date,
  });
}