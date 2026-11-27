import 'package:logit/database/database_helper.dart';
import 'package:logit/models/calorie_record.dart';

typedef LogitStore = DatabaseHelper;

// The shared Calories screen selects these actions only on the web.
extension PwaCalorieEdits on DatabaseHelper {
  Future<void> updateCycleStartWeight(
    String recordId,
    double weight, {
    required double? expectedWeight,
  }) => throw UnsupportedError('Cycle weight editing is available on the web.');

  Future<void> insertCycleStartWeight(CalorieRecord newRecord) =>
      throw UnsupportedError('Cycle weight editing is available on the web.');

  Future<void> updateCalorieIntake(CalorieRecord record) =>
      throw UnsupportedError('This intake action is available on the web.');
}
