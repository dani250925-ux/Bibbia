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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.readingPlans)),
      body: StreamBuilder<List<ReadingPlan>>(
        stream: plansStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _PlansStateCard(
              icon: Icons.cloud_off_outlined,
              title: l10n.error,
              message: snapshot.error.toString(),
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            );
          }
          final plans = snapshot.data!;
          if (plans.isEmpty) {
            return _PlansStateCard(
              icon: Icons.menu_book_outlined,
              title: l10n.readingPlans,
              message: l10n.noOfflinePlans,
              action: FilledButton.icon(
                onPressed: () => context.go('/bible'),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(l10n.bible),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 32),
            children: [
              _ActivePlanCard(plans: plans),
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 8, 2, 14),
                child: Text(
                  l10n.readingPlans,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final plan in plans)
                _PlanCard(
                  plan: plan,
                  onStart: () async {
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
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PlansStateCard extends StatelessWidget {
  const _PlansStateCard({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Icon(
                      icon,
                      size: 30,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  if (action != null) ...[
                    const SizedBox(height: 22),
                    action!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.onStart});

  final ReadingPlan plan;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 76,
              height: 66,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 19,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.days(plan.durationDays),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (plan.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      plan.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: onStart,
                    icon: const Icon(Icons.play_arrow_rounded, size: 19),
                    label: Text(l10n.startPlan),
                  ),
                ],
              ),
            ),
          ],
        ),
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
        final theme = Theme.of(context);
        return Card(
          margin: const EdgeInsets.only(bottom: 18),
          color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        plan.title,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: theme.colorScheme.surface,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '$completedDays / ${plan.dayCount} · ${(progress * 100).round()}%',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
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
