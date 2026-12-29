import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/vibranza_theme.dart';
import '../../data/models/spot_registration_models.dart';
import '../../data/models/staff_group.dart';
import '../../state/event_duty_controller.dart';

const List<String> _schoolClasses = [
  'Class 9',
  'Class 10',
  'Class 11 (+1)',
  'Class 12 (+2)',
];

const List<String> _collegeSemesters = [
  '1st Year',
  '2nd Year',
  '3rd Year',
  '4th Year',
  'PG 1st Year',
  'PG 2nd Year',
];

class SpotRegistrationScreen extends StatefulWidget {
  final AssignedEvent event;

  const SpotRegistrationScreen({super.key, required this.event});

  @override
  State<SpotRegistrationScreen> createState() => _SpotRegistrationScreenState();
}

class _SpotRegistrationScreenState extends State<SpotRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();
  final _institutionCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();
  final _teamNameCtrl = TextEditingController();
  final _altContactCtrl = TextEditingController();
  final _paymentRefCtrl = TextEditingController();

  late String _category;
  String _selectedClass = '';
  String _selectedSemester = '';
  late String _registrationType;
  late int _teamSize;
  final List<TextEditingController> _memberNameCtrls = [];
  SpotRegistrationResult? _createdResult;

  @override
  void initState() {
    super.initState();
    final audience = widget.event.audienceMode.toUpperCase();
    _category = audience == 'SCHOOL' ? 'SCHOOL' : 'COLLEGE';
    final pType = widget.event.participationType.toUpperCase();
    _registrationType = pType == 'TEAM' ? 'TEAM' : 'INDIVIDUAL';
    _teamSize = _registrationType == 'TEAM' ? widget.event.minTeamSize : 1;
    _syncMemberControllers();
  }

  void _syncMemberControllers() {
    final needed = _registrationType == 'TEAM' ? (_teamSize - 1).clamp(0, 20) : 0;
    while (_memberNameCtrls.length < needed) {
      _memberNameCtrls.add(TextEditingController());
    }
    while (_memberNameCtrls.length > needed) {
      _memberNameCtrls.removeLast().dispose();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _whatsappCtrl.dispose();
    _institutionCtrl.dispose();
    _deptCtrl.dispose();
    _teamNameCtrl.dispose();
    _altContactCtrl.dispose();
    _paymentRefCtrl.dispose();
    for (final c in _memberNameCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final duty = context.read<EventDutyController>();
    final members = _registrationType == 'TEAM'
        ? _memberNameCtrls
            .map((c) => SpotMemberInput(name: c.text.trim()))
            .toList()
        : const <SpotMemberInput>[];

    final req = SpotRegistrationRequest(
      eventId: widget.event.id,
      fullName: _nameCtrl.text,
      email: _emailCtrl.text,
      whatsappNumber: _whatsappCtrl.text,
      category: _category,
      institutionName: _institutionCtrl.text,
      classCourseDept: _category == 'SCHOOL' ? _selectedClass : _deptCtrl.text,
      semester: _category == 'COLLEGE' ? _selectedSemester : '',
      registrationType: _registrationType,
      teamName: _teamNameCtrl.text,
      teamSize: _registrationType == 'TEAM' ? _teamSize : 1,
      teamMembers: members,
      alternativeContact: _altContactCtrl.text,
      paymentReference: _paymentRefCtrl.text,
    );

    final res = await duty.submitSpotRegistration(req);
    if (!mounted) return;
    if (res != null) {
      setState(() => _createdResult = res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final duty = context.watch<EventDutyController>();
    final scheme = Theme.of(context).colorScheme;
    final ev = widget.event;
    final allowDualCategory = ev.audienceMode.toUpperCase() == 'BOTH';
    final allowDualType = ev.participationType.toUpperCase() == 'BOTH';

    if (_createdResult != null) {
      final res = _createdResult!;
      return Scaffold(
        appBar: AppBar(title: const Text('Spot Ticket Minted')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: VibranzaTheme.successGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: VibranzaTheme.successGreen, width: 2),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.confirmation_number_rounded,
                      size: 64,
                      color: VibranzaTheme.successGreen,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'SPOT REGISTRATION CONFIRMED',
                      style: TextStyle(
                        color: VibranzaTheme.successGreen,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      res.ticketId,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(res.participantName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('${res.eventName} • Fee ₹${res.calculatedFee} (${res.paymentStatus})'),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: VibranzaTheme.successGreen.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: VibranzaTheme.successGreen.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        'ATTENDANCE: ${res.attendanceStatus}',
                        style: const TextStyle(
                          color: VibranzaTheme.successGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (res.emailMessage.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        res.emailMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('DONE'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Spot Registration')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ev.displayTitle,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Calculated Fee: ${ev.feeDisplay}',
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (duty.errorMessage != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: VibranzaTheme.errorRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: VibranzaTheme.errorRed),
                ),
                child: Text(
                  duty.errorMessage!,
                  style: const TextStyle(color: VibranzaTheme.errorRed, fontWeight: FontWeight.w600),
                ),
              ),
            ],
            if (allowDualCategory) ...[
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Participant Category *'),
                items: const [
                  DropdownMenuItem(value: 'COLLEGE', child: Text('College Student')),
                  DropdownMenuItem(value: 'SCHOOL', child: Text('School Student (Classes 9–12)')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _category = v;
                    _selectedClass = '';
                    _selectedSemester = '';
                  });
                },
              ),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: _registrationType == 'TEAM'
                    ? 'Team Leader Full Name *'
                    : 'Full Name *',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Full name is required' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Address *'),
              validator: (v) {
                if (v == null || !v.contains('@')) {
                  return 'Valid email is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _whatsappCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'WhatsApp Number *'),
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                if (digits.length < 10 || digits.length > 15) {
                  return 'Enter a valid 10–15 digit phone number';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _institutionCtrl,
              decoration: InputDecoration(
                labelText: _category == 'SCHOOL' ? 'School Name *' : 'College Name *',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Institution name is required' : null,
            ),
            const SizedBox(height: 14),
            if (_category == 'SCHOOL')
              DropdownButtonFormField<String>(
                initialValue: _selectedClass.isEmpty ? null : _selectedClass,
                decoration: const InputDecoration(labelText: 'Class (9–12) *'),
                items: _schoolClasses
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedClass = v ?? ''),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Select Class 9–12' : null,
              )
            else ...[
              TextFormField(
                controller: _deptCtrl,
                decoration: const InputDecoration(
                  labelText: 'Course / Department *',
                  hintText: 'e.g. BCA, BSc CS, BCom',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Department is required' : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _selectedSemester.isEmpty ? null : _selectedSemester,
                decoration: const InputDecoration(labelText: 'Year / Semester *'),
                items: _collegeSemesters
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedSemester = v ?? ''),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Select Year / Semester' : null,
              ),
            ],
            if (allowDualType) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _registrationType,
                decoration: const InputDecoration(labelText: 'Participation Mode'),
                items: const [
                  DropdownMenuItem(value: 'INDIVIDUAL', child: Text('Individual')),
                  DropdownMenuItem(value: 'TEAM', child: Text('Team')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _registrationType = v;
                    _teamSize = v == 'TEAM'
                        ? (ev.minTeamSize < 2 ? 2 : ev.minTeamSize)
                        : 1;
                    _syncMemberControllers();
                  });
                },
              ),
            ],
            if (_registrationType == 'TEAM') ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _teamNameCtrl,
                decoration: const InputDecoration(labelText: 'Team Name *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Team name is required' : null,
              ),
              if (!ev.isFixedTeamSize && ev.maxTeamSize > ev.minTeamSize) ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: _teamSize,
                  decoration: InputDecoration(
                    labelText: 'Team Size (${ev.minTeamSize}–${ev.maxTeamSize})',
                  ),
                  items: List.generate(
                    ev.maxTeamSize - ev.minTeamSize + 1,
                    (i) => ev.minTeamSize + i,
                  )
                      .map((n) => DropdownMenuItem(value: n, child: Text('$n Members')))
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() {
                      _teamSize = val;
                      _syncMemberControllers();
                    });
                  },
                ),
              ],
              for (var i = 0; i < _memberNameCtrls.length; i++) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _memberNameCtrls[i],
                  decoration: InputDecoration(
                    labelText: 'Teammate #${i + 2} Full Name *',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter teammate #${i + 2} name'
                      : null,
                ),
              ],
            ],
            if (ev.paymentRequired) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _paymentRefCtrl,
                decoration: const InputDecoration(
                  labelText: 'Receipt / UPI Reference (Optional)',
                  hintText: 'Cash receipt or UPI ref',
                ),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton.icon(
              key: const Key('submit_spot_registration_button'),
              onPressed: duty.isSubmittingSpot ? null : _submit,
              icon: duty.isSubmittingSpot
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Text(
                duty.isSubmittingSpot
                    ? 'CREATING REGISTRATION...'
                    : 'CREATE SPOT REGISTRATION',
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }
}
