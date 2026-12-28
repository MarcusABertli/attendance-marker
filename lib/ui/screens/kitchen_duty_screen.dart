import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/vibranza_theme.dart';
import '../../state/kitchen_duty_controller.dart';
import '../widgets/qr_scanner_view.dart';
import 'kitchen_result_screen.dart';
import 'qr_scanner_screen.dart';

class KitchenDutyScreen extends StatefulWidget {
  final QrScannerViewBuilder? scannerBuilder;

  const KitchenDutyScreen({super.key, this.scannerBuilder});

  @override
  State<KitchenDutyScreen> createState() => _KitchenDutyScreenState();
}

class _KitchenDutyScreenState extends State<KitchenDutyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<KitchenDutyController>().loadConfig();
    });
  }

  Future<void> _scanMealTicket() async {
    final kitchen = context.read<KitchenDutyController>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final dayLabel = kitchen.selectedDay == 1
        ? 'Day 1 – School Festival'
        : 'Day 2 – College Festival';

    while (mounted) {
      final qr = await navigator.push<String>(
        MaterialPageRoute(
          builder: (_) => QrScannerScreen(
            title: 'Scan Kitchen Ticket',
            subtitle: 'Checking meal eligibility for $dayLabel',
            scannerBuilder: widget.scannerBuilder,
          ),
        ),
      );
      if (qr == null || qr.trim().isEmpty || !mounted) return;

      final result = await kitchen.validateTicket(qr);
      if (!mounted) return;
      if (result == null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(kitchen.errorMessage ?? 'Could not validate ticket.'),
            backgroundColor: VibranzaTheme.errorRed,
          ),
        );
        return;
      }

      final scanAnother = await navigator.push<bool>(
        MaterialPageRoute(
          builder: (_) => KitchenResultScreen(initialResult: result),
        ),
      );
      if (scanAnother != true) return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final kitchen = context.watch<KitchenDutyController>();
    final scheme = Theme.of(context).colorScheme;
    final cfg = kitchen.config;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kitchen Duty'),
        actions: [
          IconButton(
            tooltip: 'Reload Policy',
            onPressed: kitchen.isLoadingConfig ? null : kitchen.loadConfig,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: kitchen.loadConfig,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (kitchen.errorMessage != null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: VibranzaTheme.errorRed.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: VibranzaTheme.errorRed),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: VibranzaTheme.errorRed),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            kitchen.errorMessage!,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          onPressed: kitchen.clearError,
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ],
                    ),
                  ),
                ],
                Text(
                  'SELECT FESTIVAL DAY',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: scheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 12),
                _DayCard(
                  key: const Key('kitchen_day_1_card'),
                  selected: kitchen.selectedDay == 1,
                  title: 'Day 1 – School Festival',
                  dateLabel: '15 January 2027 • School Level',
                  policyLabel: cfg == null
                      ? 'Loading Day 1 meal policy...'
                      : cfg.day1SchoolMealPolicy == 'FREE_FOR_VERIFIED_ENTRY'
                          ? 'Policy: Free meal for verified ₹${cfg.day1SchoolEntryFee} school entry.'
                          : cfg.day1SchoolMealPolicy == 'NOT_ELIGIBLE'
                              ? 'Policy: Food stalls only (no meal coupons).'
                              : 'Policy: Paid meal (₹${cfg.day1SchoolEntryFee} pass excludes free meal).',
                  icon: Icons.school_rounded,
                  onTap: () => kitchen.selectDay(1),
                ),
                const SizedBox(height: 12),
                _DayCard(
                  key: const Key('kitchen_day_2_card'),
                  selected: kitchen.selectedDay == 2,
                  title: 'Day 2 – College Festival',
                  dateLabel: '16 January 2027 • College Level',
                  policyLabel: cfg == null
                      ? 'Loading Day 2 eligibility thresholds...'
                      : '${cfg.day2FreeMealMinCompetitions}+ competitions: Free Meal • '
                          '${cfg.day2FreeConcertMinCompetitions}+ competitions: Free Meal & Concert.',
                  icon: Icons.apartment_rounded,
                  onTap: () => kitchen.selectDay(2),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  key: const Key('scan_kitchen_ticket_button'),
                  onPressed: kitchen.isValidating ? null : _scanMealTicket,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(62),
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 28),
                  label: Text(
                    'SCAN TICKET (DAY ${kitchen.selectedDay})',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline, size: 18, color: scheme.primary),
                            const SizedBox(width: 8),
                            const Text(
                              'Official Meal Verification Rules',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '• All eligibility checks and duplicate blocks run on the Django server.\n'
                          '• Day 2 counts active, verified non-concert competitions (including team members).\n'
                          '• A meal is recorded as claimed only when you tap "Confirm Meal Given".',
                          style: TextStyle(fontSize: 13, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (kitchen.isValidating || kitchen.isLoadingConfig)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text(
                          'Checking meal eligibility...',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  final bool selected;
  final String title;
  final String dateLabel;
  final String policyLabel;
  final IconData icon;
  final VoidCallback onTap;

  const _DayCard({
    super.key,
    required this.selected,
    required this.title,
    required this.dateLabel,
    required this.policyLabel,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderColor = selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.16);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: selected ? 2.2 : 1),
      ),
      color: selected ? scheme.primary.withValues(alpha: 0.10) : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor:
                    (selected ? scheme.primary : Colors.grey).withValues(alpha: 0.18),
                child: Icon(
                  icon,
                  color: selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      policyLabel,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurface.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? scheme.primary : Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
