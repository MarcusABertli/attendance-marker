import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/vibranza_theme.dart';
import '../../state/auth_controller.dart';
import '../../state/event_duty_controller.dart';
import '../../state/kitchen_duty_controller.dart';
import '../widgets/qr_scanner_view.dart';
import 'event_duty_screen.dart';
import 'kitchen_duty_screen.dart';

class DashboardScreen extends StatelessWidget {
  final QrScannerViewBuilder? scannerBuilder;

  const DashboardScreen({super.key, this.scannerBuilder});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final group = auth.group;
    final scheme = Theme.of(context).colorScheme;

    if (group == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final hasEventDuty = group.hasEventDuty;
    final hasKitchenDuty = group.canKitchenDuty;
    final hasSpotEvents = group.assignedEvents.any((e) => e.allowsSpotRegistration);

    final String kitchenBadge;
    final String kitchenSubtitle;
    if (group.canDay1Kitchen && group.canDay2Kitchen) {
      kitchenBadge = 'DAY 1 & DAY 2';
      kitchenSubtitle =
          'Verify Day 1 School & Day 2 College food eligibility and confirm meal coupons.';
    } else if (group.canDay1Kitchen) {
      kitchenBadge = 'DAY 1 • SCHOOL';
      kitchenSubtitle =
          'Verify Day 1 School food eligibility and confirm meal coupons.';
    } else {
      kitchenBadge = 'DAY 2 • COLLEGE';
      kitchenSubtitle =
          'Verify Day 2 College food eligibility and confirm meal coupons.';
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'VIBRANZA // 27 STAFF',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.1),
            ),
            Text(
              group.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle Theme',
            onPressed: auth.toggleThemeMode,
            icon: Icon(
              auth.themeMode == ThemeMode.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Refresh Group Permissions',
            onPressed: auth.isBusy ? null : auth.refreshProfile,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: auth.isBusy
                ? null
                : () async {
                    context.read<EventDutyController>().reset();
                    context.read<KitchenDutyController>().reset();
                    await auth.logout();
                  },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: auth.refreshProfile,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (auth.errorMessage != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: VibranzaTheme.warningAmber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: VibranzaTheme.warningAmber.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off_rounded, color: VibranzaTheme.warningAmber),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        auth.errorMessage!,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: scheme.primary.withValues(alpha: 0.16),
                          child: Icon(Icons.verified_user_rounded, color: scheme.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.name,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              Text(
                                'Group ID: ${group.id} • @${group.username}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurface.withValues(alpha: 0.68),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PermissionChip(
                          label: '${group.assignedEvents.length} Assigned Events',
                          active: hasEventDuty,
                          icon: Icons.event_available,
                        ),
                        _PermissionChip(
                          label: 'Day 1 Kitchen',
                          active: group.canDay1Kitchen,
                          icon: Icons.restaurant_rounded,
                        ),
                        _PermissionChip(
                          label: 'Day 2 Kitchen',
                          active: group.canDay2Kitchen,
                          icon: Icons.restaurant_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'OPERATIONAL MODULES',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: scheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 12),
            if (hasEventDuty)
              _ModuleCard(
                key: const Key('module_event_duty'),
                title: 'Event Duty',
                subtitle: hasSpotEvents
                    ? 'Scan QR attendance, verify ₹100 school entry, and spot register enabled events.'
                    : 'Scan QR attendance and verify ₹100 school entry.',
                badge: '${group.assignedEvents.length} EVENT(S)',
                icon: Icons.qr_code_scanner_rounded,
                accentColor: scheme.primary,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EventDutyScreen(scannerBuilder: scannerBuilder),
                    ),
                  );
                },
              ),
            if (hasEventDuty && hasKitchenDuty) const SizedBox(height: 16),
            if (hasKitchenDuty)
              _ModuleCard(
                key: const Key('module_kitchen_duty'),
                title: 'Kitchen Duty',
                subtitle: kitchenSubtitle,
                badge: kitchenBadge,
                icon: Icons.restaurant_menu_rounded,
                accentColor: const Color(0xFFF59E0B),
                onTap: () {
                  context.read<KitchenDutyController>().syncFromGroup(group);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => KitchenDutyScreen(scannerBuilder: scannerBuilder),
                    ),
                  );
                },
              ),
            if (!hasEventDuty && !hasKitchenDuty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 48,
                        color: scheme.onSurface.withValues(alpha: 0.45),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No Modules Assigned',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Ask the administrator to assign events or enable Kitchen Duty for "${group.name}" in Django Admin.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: scheme.onSurface.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PermissionChip extends StatelessWidget {
  final String label;
  final bool active;
  final IconData icon;

  const _PermissionChip({
    required this.label,
    required this.active,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? VibranzaTheme.successGreen : Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? color : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _ModuleCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 32, color: accentColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
