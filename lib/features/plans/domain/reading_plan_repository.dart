import 'reading_plan.dart';
import 'reading_passage.dart';

abstract interface class ReadingPlanRepository {
  Stream<List<ReadingPlan>> watchPlans();
  Future<void> startPlan(String planId);
  Future<void> completeDay(String planId, int day);
  Stream<Map<String, Object?>?> watchActivePlan();
  Future<List<ReadingPassage>> getDayReadings(String planId, int day);
}
