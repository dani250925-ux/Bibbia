import 'reading_plan.dart';

abstract interface class ReadingPlanRepository {
  Stream<List<ReadingPlan>> watchPlans();
  Future<void> startPlan(String planId);
  Future<void> completeDay(String planId, int day);
  Stream<Map<String, Object?>?> watchActivePlan();
}
