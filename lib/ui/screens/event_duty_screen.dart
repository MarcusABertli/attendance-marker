import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/vibranza_theme.dart';
import '../../data/models/staff_group.dart';
import '../../state/auth_controller.dart';
import '../../state/event_duty_controller.dart';
import '../widgets/qr_scanner_view.dart';
import 'attendance_result_screen.dart';
import 'qr_scanner_screen.dart';
import 'school_entry_screen.dart';
import 'spot_registration_screen.dart';

class EventDutyScreen extends StatefulWidget {
  final QrScannerViewBuilder? scannerBuilder;

  const EventDutyScreen({super.key, this.scannerBuilder});

  @override
  State<EventDutyScreen> createState() => _EventDutyScreenState();
}

class _EventDutyScreenState extends State<EventDutyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final group = context.read<AuthController>().group;
      final duty = context.read<EventDutyController>();
      duty.syncFromGroup(group);
      duty.refreshAssignedEvents();
    });
  }

  Future<void> _startAttendanceScan() async {
    final duty = context.read<EventDutyController>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final event = duty.selectedEvent;
    if (event == null) return;

    while (mounted) {
      final qr = await navigator.push<String>(
        MaterialPageRoute(
          builder: (_) => QrScannerScreen(
            title: 'Scan Attendance QR',
            subtitle: 'Scanning for ${event.displayTitle}',
            scannerBuilder: widget.scannerBuilder,
          ),
        ),
      );
      if (qr == null || qr.trim().isEmpty || !mounted) return;

      final result = await duty.scanAttendance(qr);
      if (!mounted) return;
      if (result == null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(duty.errorMessage ?? 'Could not verify QR code.'),
            backgroundColor: VibranzaTheme.errorRed,
          ),
        );
        return;
      }

      final scanAnother = await navigator.push<bool>(
        MaterialPageRoute(
          builder: (_) => AttendanceResultScreen(result: result),
        ),
      );
      if (scanAnother != true) return;
    }
  }

  Future<void> _startSchoolEntryCheck(AssignedEvent event) async {
    final duty = context.read<EventDutyController>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final qr = await navigator.push<String>(
      MaterialPageRoute(
        builder: (_) => QrScannerScreen(
          title: 'School ₹100 Entry Check',
          subtitle: 'Scan Day 1 School student pass',
          scannerBuilder: widget.scannerBuilder,
        ),
      ),
    );
    if (qr == null || qr.trim().isEmpty || !mounted) return;

    final result = await duty.checkSchoolEntry(
      qr,
      eventId: event.supportsSchoolEntry ? event.id : null,
    );
    if (!mounted) return;
    if (result == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(duty.errorMessage ?? 'Entry check failed.'),
          backgroundColor: VibranzaTheme.errorRed,
        ),
      );
      return;
    }

    await navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => SchoolEntryScreen(
          initialResult: result,
          eventId: event.supportsSchoolEntry ? event.id : null,
          scannerBuilder: widget.scannerBuilder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final duty = context.watch<EventDutyController>();
    final group = auth.group;
    final events = duty.events;
    final selected = duty.selectedEvent;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Duty'),
        actions: [
          IconButton(
            tooltip: 'Refresh Events',
            onPressed: duty.isLoadingEvents ? null : duty.refreshAssignedEvents,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: duty.refreshAssignedEvents,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (duty.errorMessage != null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: VibranzaTheme.errorRed.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: VibranzaTheme.errorRed.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: VibranzaTheme.errorRed),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            duty.errorMessage!,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          onPressed: duty.clearError,
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ],
                    ),
                  ),
                ],
                Text(
                  'ASSIGNED EVENT',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: scheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 8),
                if (events.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        duty.isLoadingEvents
                            ? 'Loading assigned events...'
                            : 'No events are currently assigned to this group.',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  )
                else ...[
                  DropdownButtonFormField<int>(
                    key: const Key('assigned_event_dropdown'),
                    initialValue: selected?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.event_note_rounded),
                      labelText: 'Select Assigned Event',
                    ),
                    items: events
                        .map(
                          (ev) => DropdownMenuItem<int>(
                            value: ev.id,
                            child: Text(
                              '${ev.displayTitle} (${ev.dayLabel})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (id) {
                      if (id == null) return;
                      final match = events.firstWhere((e) => e.id == id);
                      duty.selectEvent(match);
                    },
                  ),
                  if (selected != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.primary.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    selected.dayLabel.toUpperCase(),
                                    style: TextStyle(
                                      color: scheme.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  selected.feeDisplay,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: scheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              selected.displayTitle,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            _InfoLine(
                              icon: Icons.calendar_today_outlined,
                              label: 'Date',
                              value: selected.dateDisplay.isNotEmpty
                                  ? selected.dateDisplay
                                  : (selected.eventDate ?? selected.dayLabel),
                            ),
                            _InfoLine(
                              icon: Icons.schedule_rounded,
                              label: 'Time',
                              value: selected.time,
                            ),
                            _InfoLine(
                              icon: Icons.location_on_outlined,
                              label: 'Venue',
                              value: selected.venue,
                            ),
                            _InfoLine(
                              icon: Icons.people_outline_rounded,
                              label: 'Type',
                              value: selected.participationType == 'TEAM'
                                  ? 'Team (${selected.minTeamSize}–${selected.maxTeamSize})'
                                  : (selected.participationType == 'BOTH'
                                      ? 'Individual / Team (${selected.minTeamSize}–${selected.maxTeamSize})'
                                      : 'Individual'),
                            ),
                            const Divider(height: 22),
                            Row(
                              children: [
                                Expanded(
                                  child: _MetricTile(
                                    label: 'Registered',
                                    value: '${selected.registrationCount}',
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _MetricTile(
                                    label: 'Checked In',
                                    value: '${selected.checkedInCount}',
                                    highlight: true,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      key: const Key('scan_qr_attendance_button'),
                      onPressed: duty.isScanning ? null : _startAttendanceScan,
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 24),
                      label: const Text('SCAN QR ATTENDANCE'),
                    ),
                    if (group?.canSpotRegister == true) ...[
                      const SizedBox(height: 12),
                      if (selected.allowsSpotRegistration)
                        OutlinedButton.icon(
                          key: const Key('open_spot_registration_button'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => SpotRegistrationScreen(
                                  event: selected,
                                ),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.person_add_alt_1_rounded),
                          label: const Text(
                            'SPOT REGISTRATION',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Spot registration is disabled or closed for this event.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                    ],
                    if (group?.canEntryVerify == true &&
                        selected.supportsSchoolEntry) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('school_entry_verify_button'),
                        onPressed: duty.isCheckingEntry
                            ? null
                            : () => _startSchoolEntryCheck(selected),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.verified_outlined),
                        label: const Text(
                          'VERIFY ₹100 SCHOOL ENTRY',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ],
            ),
          ),
          if (duty.isScanning || duty.isCheckingEntry)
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
                        SizedBox(height: 14),
                        Text(
                          'Verifying with VIBRANZA server...',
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

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _MetricTile({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: (highlight ? scheme.primary : scheme.onSurface)
            .withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: highlight ? scheme.primary : scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
