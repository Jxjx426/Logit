class RunLog {
  final String id;
  final double distanceInKm;
  final int durationInSeconds;
  final String pace;
  final int avgHeartRate;
  final DateTime date;

  RunLog({
    required this.id,
    required this.distanceInKm,
    required this.durationInSeconds,
    required this.pace,
    required this.avgHeartRate,
    required this.date,
  });
}