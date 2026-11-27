import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/reading_plan.dart';

class PlansScreen extends ConsumerWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final plansStream = ref.watch(readingPlanRepositoryProvider).watchPlans();
    final user = ref.watch(authStateChangesProvider).valueOrNull;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.readingPlans)),
      body: StreamBuilder<List<ReadingPlan>>(
        stream: plansStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${l10n.error}: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final plans = snapshot.data!;
          if (plans.isEmpty) return Center(child: Text(l10n.readingPlans));
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (user != null) _ActivePlanCard(plans: plans),
              for (final plan in plans)
                Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                plan.title,
                                style: theme.textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Chip(label: Text(l10n.days(plan.durationDays))),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(plan.description),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () async {
                            if (FirebaseAuth.instance.currentUser == null) {
                              if (context.mounted) context.go('/login');
                              return;
                            }
                            try {
                              await ref
                                  .read(readingPlanRepositoryProvider)
                                  .startPlan(plan.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(plan.title)),
                                );
                              }
                            } catch (error) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(error.toString())),
                                );
                              }
                            }
                          },
                          child: Text(l10n.startPlan),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ActivePlanCard extends ConsumerWidget {
  const _ActivePlanCard({required this.plans});

  final List<ReadingPlan> plans;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(readingPlanRepositoryProvider);
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<Map<String, Object?>?>(
      stream: repository.watchActivePlan(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('${l10n.error}: ${snapshot.error}'),
            ),
          );
        }
        final active = snapshot.data;
        if (active == null) return const SizedBox.shrink();
        final planId = active['planId'];
        final matchingPlans = plans.where((item) => item.id == planId);
        final plan = matchingPlans.isEmpty ? null : matchingPlans.first;
        if (plan == null) return const SizedBox.shrink();
        final rawDays = active['completedDays'];
        final completedDays =
            rawDays is List ? rawDays.whereType<num>().length : 0;
        final nextDay = completedDays + 1;
        final progress =
            (completedDays / plan.dayCount).clamp(0.0, 1.0).toDouble();
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plan.title,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: progress),
                const SizedBox(height: 8),
                Text('$completedDays / ${plan.dayCount}'),
                if (nextDay <= plan.dayCount)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () async {
                        try {
                          await repository.completeDay(plan.id, nextDay);
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error.toString())),
                            );
                          }
                        }
                      },
                      child: Text(l10n.completeDay(nextDay)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
