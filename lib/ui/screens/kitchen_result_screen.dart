import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/vibranza_theme.dart';
import '../../data/models/kitchen_models.dart';
import '../../state/kitchen_duty_controller.dart';

class KitchenResultScreen extends StatelessWidget {
  final KitchenScanResult initialResult;

  const KitchenResultScreen({super.key, required this.initialResult});

  String _formatTime(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final kitchen = context.watch<KitchenDutyController>();
    final result = kitchen.lastResult ?? initialResult;

    final Color color;
    final IconData icon;
    final String badge;
    final String title;

    switch (result.status) {
      case KitchenEligibilityStatus.freeMeal:
        color = VibranzaTheme.successGreen;
        icon = Icons.restaurant_rounded;
        badge = 'FREE MEAL';
        title = 'Free Meal Eligible';
        break;
      case KitchenEligibilityStatus.claimed:
        color = VibranzaTheme.successGreen;
        icon = Icons.check_circle_rounded;
        badge = 'MEAL GIVEN';
        title = 'Meal Claim Confirmed';
        break;
      case KitchenEligibilityStatus.paidMeal:
        color = VibranzaTheme.infoBlue;
        icon = Icons.payments_outlined;
        badge = 'PAID MEAL';
        title = 'Paid Meal Required';
        break;
      case KitchenEligibilityStatus.alreadyClaimed:
        color = VibranzaTheme.warningAmber;
        icon = Icons.warning_amber_rounded;
        badge = 'ALREADY CLAIMED';
        title = 'Meal Already Collected';
        break;
      case KitchenEligibilityStatus.notEligible:
        color = VibranzaTheme.errorRed;
        icon = Icons.block_rounded;
        badge = 'NOT ELIGIBLE';
        title = 'Not Eligible for Meal';
        break;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Meal Verification')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (result.teamRoster.length > 1) ...[
                        const Text(
                          'TEAM PASS — SELECT MEMBER',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: result.teamRoster.map((member) {
                            final isSelected =
                                member.memberIndex == result.selectedMemberIndex;
                            return ChoiceChip(
                              selected: isSelected,
                              label: Text(
                                '${member.name}${member.isLeader ? ' (Lead)' : ''}',
                              ),
                              onSelected: kitchen.isValidating || kitchen.isConfirming
                                  ? null
                                  : (_) => kitchen.switchTeamMember(member.memberIndex),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: color, width: 2),
                        ),
                        child: Column(
                          children: [
                            Icon(icon, size: 68, color: color),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                badge,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: color,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              result.message,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (result.freeConcertEntry &&
                                (result.status == KitchenEligibilityStatus.freeMeal ||
                                    result.status == KitchenEligibilityStatus.claimed)) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.amber),
                                ),
                                child: const Text(
                                  'FREE CONCERT ENTRY INCLUDED (3+ COMPETITIONS)',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.amber,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _KitchenRow(
                                label: 'Participant',
                                value: result.participantName,
                              ),
                              _KitchenRow(
                                label: 'Ticket ID',
                                value: result.ticketId,
                                mono: true,
                              ),
                              _KitchenRow(
                                label: 'Festival Day',
                                value: result.dayLabel,
                              ),
                              if (result.festivalLevel.isNotEmpty)
                                _KitchenRow(
                                  label: 'Level',
                                  value: result.festivalLevel,
                                ),
                              if (result.institutionName.isNotEmpty)
                                _KitchenRow(
                                  label: 'Institution',
                                  value: result.institutionName,
                                ),
                              if (result.day == 2)
                                _KitchenRow(
                                  label: 'Active Comps',
                                  value: '${result.competitionCount}',
                                ),
                              if (result.status == KitchenEligibilityStatus.alreadyClaimed ||
                                  result.status == KitchenEligibilityStatus.claimed) ...[
                                _KitchenRow(
                                  label: 'Meal Status',
                                  value: 'Collected',
                                ),
                                if (result.claimedAt != null)
                                  _KitchenRow(
                                    label: 'Claimed At',
                                    value: _formatTime(result.claimedAt),
                                  ),
                                if (result.claimedByGroup != null)
                                  _KitchenRow(
                                    label: 'Claimed By',
                                    value: result.claimedByGroup!,
                                  ),
                              ],
                              if (result.competitions.isNotEmpty) ...[
                                const Divider(height: 20),
                                const Text(
                                  'Counted Competitions:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ...result.competitions.map(
                                  (c) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      '• ${c.eventName} (${c.ticketId})',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (kitchen.errorMessage != null) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    kitchen.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: VibranzaTheme.errorRed,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              if (result.status == KitchenEligibilityStatus.freeMeal &&
                  result.canConfirm) ...[
                ElevatedButton.icon(
                  key: const Key('confirm_meal_given_button'),
                  onPressed: kitchen.isConfirming
                      ? null
                      : () async {
                          await kitchen.confirmMealGiven();
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VibranzaTheme.successGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(60),
                  ),
                  icon: kitchen.isConfirming
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_rounded, size: 26),
                  label: Text(
                    kitchen.isConfirming
                        ? 'CONFIRMING...'
                        : 'CONFIRM MEAL GIVEN',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              ElevatedButton.icon(
                key: const Key('kitchen_scan_next_button'),
                onPressed: kitchen.isConfirming
                    ? null
                    : () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('SCAN NEXT TICKET'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: kitchen.isConfirming
                    ? null
                    : () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Back to Kitchen Duty'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KitchenRow extends StatelessWidget {
  final String label;
  final String value;
  final bool mono;

  const _KitchenRow({
    required this.label,
    required this.value,
    this.mono = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.65),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                fontFamily: mono ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
