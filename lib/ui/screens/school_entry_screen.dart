import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/vibranza_theme.dart';
import '../../data/models/entry_result.dart';
import '../../state/event_duty_controller.dart';
import '../widgets/qr_scanner_view.dart';
import 'qr_scanner_screen.dart';

class SchoolEntryScreen extends StatefulWidget {
  final SchoolEntryResult initialResult;
  final int? eventId;
  final QrScannerViewBuilder? scannerBuilder;

  const SchoolEntryScreen({
    super.key,
    required this.initialResult,
    this.eventId,
    this.scannerBuilder,
  });

  @override
  State<SchoolEntryScreen> createState() => _SchoolEntryScreenState();
}

class _SchoolEntryScreenState extends State<SchoolEntryScreen> {
  late SchoolEntryResult _result;

  @override
  void initState() {
    super.initState();
    _result = widget.initialResult;
  }

  String _formatTime(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    return DateFormat('dd MMM, hh:mm a').format(dt);
  }

  Future<void> _confirmEntry() async {
    final duty = context.read<EventDutyController>();
    final updated = await duty.confirmSchoolEntry(eventId: widget.eventId);
    if (!mounted) return;
    if (updated != null) {
      setState(() => _result = updated);
    } else if (duty.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(duty.errorMessage!),
          backgroundColor: VibranzaTheme.errorRed,
        ),
      );
    }
  }

  Future<void> _scanAnother() async {
    final duty = context.read<EventDutyController>();
    final qr = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => QrScannerScreen(
          title: 'School ₹100 Entry Check',
          subtitle: 'Scan next Day 1 School student ticket',
          scannerBuilder: widget.scannerBuilder,
        ),
      ),
    );
    if (qr == null || qr.trim().isEmpty || !mounted) return;
    final res = await duty.checkSchoolEntry(qr, eventId: widget.eventId);
    if (!mounted) return;
    if (res != null) {
      setState(() => _result = res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final duty = context.watch<EventDutyController>();
    final Color color;
    final IconData icon;
    final String badge;

    switch (_result.status) {
      case SchoolEntryStatus.ready:
        color = VibranzaTheme.infoBlue;
        icon = Icons.verified_user_outlined;
        badge = 'ENTRY FEE VERIFIED';
        break;
      case SchoolEntryStatus.verified:
        color = VibranzaTheme.successGreen;
        icon = Icons.check_circle_rounded;
        badge = 'ENTRY VERIFIED';
        break;
      case SchoolEntryStatus.alreadyVerified:
        color = VibranzaTheme.warningAmber;
        icon = Icons.warning_amber_rounded;
        badge = 'ALREADY ENTERED';
        break;
      case SchoolEntryStatus.unpaid:
        color = VibranzaTheme.errorRed;
        icon = Icons.currency_rupee_rounded;
        badge = 'ENTRY FEE UNPAID';
        break;
      case SchoolEntryStatus.notEligible:
      case SchoolEntryStatus.invalid:
        color = VibranzaTheme.errorRed;
        icon = Icons.cancel_rounded;
        badge = 'NOT ELIGIBLE';
        break;
    }

    final p = _result.participant;

    return Scaffold(
      appBar: AppBar(title: const Text('School Entry Verification')),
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
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: color, width: 2),
                        ),
                        child: Column(
                          children: [
                            Icon(icon, size: 64, color: color),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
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
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _result.message,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (p != null) ...[
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text('Ticket ID: ${p.ticketId}'),
                                if (p.institutionName.isNotEmpty)
                                  Text('School: ${p.institutionName}'),
                                Text(
                                  '₹${_result.requiredEntryFee} Entry Fee: ${_result.entryFeePaid ? 'Paid & Verified' : 'Not Verified'}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _result.entryFeePaid
                                        ? VibranzaTheme.successGreen
                                        : VibranzaTheme.errorRed,
                                  ),
                                ),
                                if (_result.entryVerifiedAt != null)
                                  Text('Verified at: ${_formatTime(_result.entryVerifiedAt)}'),
                                if (_result.entryVerifiedByGroup != null)
                                  Text('Verified by: ${_result.entryVerifiedByGroup}'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (_result.canVerify && _result.status == SchoolEntryStatus.ready) ...[
                ElevatedButton.icon(
                  key: const Key('confirm_school_entry_button'),
                  onPressed: duty.isCheckingEntry ? null : _confirmEntry,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('CONFIRM SCHOOL ENTRY'),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: duty.isCheckingEntry ? null : _scanAnother,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('Scan Next Entry Ticket'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
