import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../core/theme/vibranza_theme.dart';
import '../../data/models/attendance_result.dart';

class AttendanceResultScreen extends StatelessWidget {
  final AttendanceScanResult result;

  const AttendanceResultScreen({super.key, required this.result});

  String _formatTimestamp(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw)?.toLocal();
    if (parsed == null) return raw;
    return DateFormat('dd MMM yyyy, hh:mm a').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final Color statusColor;
    final IconData statusIcon;
    final String statusHeadline;
    final String statusBadge;

    switch (result.status) {
      case AttendanceScanStatus.valid:
        statusColor = VibranzaTheme.successGreen;
        statusIcon = Icons.check_circle_rounded;
        statusHeadline = 'Attendance Confirmed';
        statusBadge = 'VALID';
        break;
      case AttendanceScanStatus.alreadyCheckedIn:
        statusColor = VibranzaTheme.warningAmber;
        statusIcon = Icons.warning_amber_rounded;
        statusHeadline = 'Already Checked In';
        statusBadge = 'ALREADY CHECKED IN';
        break;
      case AttendanceScanStatus.invalid:
        statusColor = VibranzaTheme.errorRed;
        statusIcon = Icons.cancel_rounded;
        statusHeadline = 'Invalid Ticket';
        statusBadge = 'INVALID';
        break;
    }

    final participant = result.participant;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan Result')),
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
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: statusColor, width: 2),
                        ),
                        child: Column(
                          children: [
                            Icon(statusIcon, size: 72, color: statusColor),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                statusBadge,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              statusHeadline,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: statusColor,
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
                          ],
                        ),
                      ),
                      if (participant != null) ...[
                        const SizedBox(height: 18),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _DetailRow(
                                  label: 'Participant',
                                  value: participant.name,
                                ),
                                if (participant.ticketId.isNotEmpty)
                                  _DetailRow(
                                    label: 'Ticket ID',
                                    value: participant.ticketId,
                                    mono: true,
                                  ),
                                if (result.eventName != null &&
                                    result.eventName!.isNotEmpty)
                                  _DetailRow(
                                    label: 'Event',
                                    value: result.eventName!,
                                  ),
                                if (participant.institutionName.isNotEmpty)
                                  _DetailRow(
                                    label: 'Institution',
                                    value: participant.institutionName,
                                  ),
                                if (participant.registrationType == 'TEAM')
                                  _DetailRow(
                                    label: 'Team Size',
                                    value: '${participant.teamSize} members',
                                  ),
                                if (participant.paymentStatus.isNotEmpty)
                                  _DetailRow(
                                    label: 'Payment',
                                    value: participant.paymentStatus,
                                  ),
                                if (result.checkedInAt != null &&
                                    result.checkedInAt!.isNotEmpty)
                                  _DetailRow(
                                    label: 'Check-In Time',
                                    value: _formatTimestamp(result.checkedInAt),
                                  ),
                                if (result.checkedInBy != null &&
                                    result.checkedInBy!.isNotEmpty)
                                  _DetailRow(
                                    label: 'Checked In By',
                                    value: result.checkedInBy!,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                key: const Key('scan_next_qr_button'),
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('SCAN NEXT QR'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Back to Event'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool mono;

  const _DetailRow({
    required this.label,
    required this.value,
    this.mono = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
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
