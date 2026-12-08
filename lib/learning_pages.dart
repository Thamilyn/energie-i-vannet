import 'package:material_ui/material_ui.dart';

import 'learning_content.dart';

class CoursePage extends StatelessWidget {
  const CoursePage({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
        children: children,
      ),
    ),
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(this.title, {super.key, this.description});
  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (description != null)
          Text(
            description!,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.completed,
    required this.onOpenActivity,
    required this.onOpenModules,
    required this.onOpenProgress,
  });

  final Map<Activity, DateTime> completed;
  final ValueChanged<Activity> onOpenActivity;
  final VoidCallback onOpenModules;
  final VoidCallback onOpenProgress;

  @override
  Widget build(BuildContext context) {
    final copy = Copy(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final remaining = Activity.values.where(
      (item) => !completed.containsKey(item),
    );
    final next = remaining.firstOrNull;
    return CoursePage(
      children: [
        PageHeading(
          copy.t('Ready to guide?', 'Klar til å formidle?'),
          description: copy.t(
            'Learn how water drives a turbine and practice explaining it to visitors.',
            'Lær hvordan vann driver en turbin, og øv på å forklare det for besøkende.',
          ),
        ),
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          color: colors.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Row(
                  children: [
                    _ActivityIcon(
                      icon: next?.icon ?? Icons.verified_outlined,
                      foreground: colors.onPrimaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        next == null
                            ? copy.t('Module complete', 'Modulen er fullført')
                            : copy.t('Next activity', 'Neste aktivitet'),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  next?.title(copy) ?? copy.module,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (next != null)
                  Text(
                    next.description(copy),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                FilledButton(
                  onPressed: next == null
                      ? onOpenModules
                      : () => onOpenActivity(next),
                  child: Text(
                    next == null
                        ? copy.t('Review module', 'Se modulen igjen')
                        : completed.isEmpty
                        ? copy.t('Start learning', 'Begynn å lære')
                        : copy.t('Continue learning', 'Fortsett å lære'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card.outlined(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpenProgress,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: _ProgressSummary(
                      title: copy.module,
                      done: completed.length,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        ListTile(
          leading: Icon(Icons.lightbulb_outline, color: colors.tertiary),
          contentPadding: EdgeInsets.zero,
          title: Text(copy.t('On the museum floor', 'Ute i utstillingen')),
          subtitle: Text(
            copy.t(
              'Ask visitors what they notice before explaining how the turbine works.',
              'Spør hva de besøkende legger merke til før du forklarer hvordan turbinen virker.',
            ),
          ),
        ),
      ],
    );
  }
}

class ModulesPage extends StatelessWidget {
  const ModulesPage({
    super.key,
    required this.completed,
    required this.onOpenActivity,
  });
  final Map<Activity, DateTime> completed;
  final ValueChanged<Activity> onOpenActivity;

  @override
  Widget build(BuildContext context) {
    final copy = Copy(context);
    return CoursePage(
      children: [
        PageHeading(copy.t('Modules', 'Moduler')),
        const SizedBox(height: 16),
        Card.outlined(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(18),
                child: _ProgressSummary(
                  title: copy.module,
                  done: completed.length,
                ),
              ),
              const Divider(height: 1),
              for (final activity in Activity.values)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: _ActivityIcon(icon: activity.icon),
                  title: Text(activity.title(copy)),
                  subtitle: Text(activity.description(copy)),
                  trailing: completed.containsKey(activity)
                      ? Icon(
                          Icons.check_circle_outline,
                          semanticLabel: copy.completed,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: () => onOpenActivity(activity),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class ProgressPage extends StatelessWidget {
  const ProgressPage({
    super.key,
    required this.completed,
    required this.saveFailed,
  });
  final Map<Activity, DateTime> completed;
  final bool saveFailed;

  @override
  Widget build(BuildContext context) {
    final copy = Copy(context);
    final dates = MaterialLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final badgeEarned = completed.length == Activity.values.length;
    return CoursePage(
      children: [
        PageHeading(
          copy.t('My Progress', 'Min fremdrift'),
          description: saveFailed
              ? copy.t(
                  'Local storage is unavailable. Progress may be lost when you close the app.',
                  'Lokal lagring er utilgjengelig. Fremdriften kan gå tapt når du lukker appen.',
                )
              : copy.t(
                  'Your progress is saved on this device.',
                  'Fremdriften din lagres på denne enheten.',
                ),
        ),
        const SizedBox(height: 20),
        Card.outlined(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(18),
                child: _ProgressSummary(
                  title: copy.module,
                  done: completed.length,
                ),
              ),
              const Divider(height: 1),
              for (final activity in Activity.values)
                ListTile(
                  leading: Icon(
                    completed.containsKey(activity)
                        ? Icons.check_circle_outline
                        : Icons.radio_button_unchecked,
                    color: completed.containsKey(activity)
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                  title: Text(activity.title(copy)),
                  subtitle: Text(switch (completed[activity]) {
                    final date? => dates.formatCompactDate(date.toLocal()),
                    null => copy.t('Pending', 'Gjenstår'),
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          child: Text(
            copy.t('Badges', 'Merker'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 8),
        Card.outlined(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: _ActivityIcon(
              icon: badgeEarned
                  ? Icons.workspace_premium_outlined
                  : Icons.lock_outline,
            ),
            title: Text(copy.module),
            subtitle: Text(
              badgeEarned
                  ? copy.t('Module badge earned', 'Modulmerke oppnådd')
                  : copy.t(
                      'Complete all activities to earn this badge.',
                      'Fullfør alle aktivitetene for å få dette merket.',
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressSummary extends StatelessWidget {
  const _ProgressSummary({required this.title, required this.done});
  final String title;
  final int done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = Copy(context).activityCount(done);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(title, style: theme.textTheme.titleLarge),
        Text(count, style: theme.textTheme.bodyMedium),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: done / Activity.values.length,
            minHeight: 7,
            borderRadius: const BorderRadius.all(Radius.circular(8)),
          ),
        ),
      ],
    );
  }
}

class _ActivityIcon extends StatelessWidget {
  const _ActivityIcon({required this.icon, this.foreground});
  final IconData icon;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: 42,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: foreground == null
              ? colors.secondaryContainer
              : colors.surface.withValues(alpha: .32),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: foreground ?? colors.onSecondaryContainer),
      ),
    );
  }
}
