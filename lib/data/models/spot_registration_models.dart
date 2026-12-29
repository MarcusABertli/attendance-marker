class SpotMemberInput {
  final String name;
  final String classCourseDept;
  final String semester;

  const SpotMemberInput({
    required this.name,
    this.classCourseDept = '',
    this.semester = '',
  });

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'class_course_dept': classCourseDept.trim(),
        'semester': semester.trim(),
      };
}

class SpotRegistrationRequest {
  final int eventId;
  final String fullName;
  final String email;
  final String whatsappNumber;
  final String category; // SCHOOL | COLLEGE
  final String institutionName;
  final String classCourseDept;
  final String semester;
  final String registrationType; // INDIVIDUAL | TEAM
  final String teamName;
  final int teamSize;
  final List<SpotMemberInput> teamMembers;
  final String alternativeContact;
  final String paymentReference;

  const SpotRegistrationRequest({
    required this.eventId,
    required this.fullName,
    required this.email,
    required this.whatsappNumber,
    required this.category,
    required this.institutionName,
    required this.classCourseDept,
    required this.semester,
    required this.registrationType,
    this.teamName = '',
    this.teamSize = 1,
    this.teamMembers = const [],
    this.alternativeContact = '',
    this.paymentReference = '',
  });

  Map<String, dynamic> toJson() => {
        'event': eventId,
        'full_name': fullName.trim(),
        'email': email.trim(),
        'whatsapp_number': whatsappNumber.trim(),
        'category': category,
        'institution_name': institutionName.trim(),
        'class_course_dept': classCourseDept.trim(),
        'semester': category == 'SCHOOL' ? '' : semester.trim(),
        'registration_type': registrationType,
        'team_name': registrationType == 'TEAM' ? teamName.trim() : '',
        'team_size': registrationType == 'TEAM' ? teamSize : 1,
        'team_members': registrationType == 'TEAM'
            ? teamMembers.map((m) => m.toJson()).toList()
            : <Map<String, dynamic>>[],
        'alternative_contact': alternativeContact.trim(),
        'payment_reference': paymentReference.trim(),
        'accepted_rules': true,
      };
}

class SpotRegistrationResult {
  final bool success;
  final String message;
  final String calculatedFee;
  final String paymentStatus;
  final String attendanceStatus;
  final String ticketId;
  final String participantName;
  final String eventName;
  final String? qrCodeUrl;
  final bool emailSent;
  final String emailMessage;

  const SpotRegistrationResult({
    required this.success,
    required this.message,
    required this.calculatedFee,
    required this.paymentStatus,
    required this.attendanceStatus,
    required this.ticketId,
    required this.participantName,
    required this.eventName,
    this.qrCodeUrl,
    required this.emailSent,
    required this.emailMessage,
  });

  factory SpotRegistrationResult.fromJson(Map<String, dynamic> json) {
    final reg = (json['registration'] as Map<String, dynamic>?) ?? const {};
    final ev = (reg['event'] as Map<String, dynamic>?) ?? const {};
    return SpotRegistrationResult(
      success: json['success'] == true,
      message: json['message']?.toString() ?? 'Spot registration completed.',
      calculatedFee: json['calculated_fee']?.toString() ?? '0.00',
      paymentStatus: json['payment_status']?.toString() ??
          reg['payment_status']?.toString() ??
          '',
      attendanceStatus: json['attendance_status']?.toString() ??
          reg['attendance_status']?.toString() ??
          'PRESENT',
      ticketId: reg['ticket_id']?.toString() ?? '',
      participantName: reg['team_name']?.toString().isNotEmpty == true
          ? '${reg['team_name']} (${reg['leader_name'] ?? ''})'
          : (reg['leader_name']?.toString() ?? ''),
      eventName: ev['title']?.toString() ?? ev['event_name']?.toString() ?? '',
      qrCodeUrl: reg['qr_code_url']?.toString(),
      emailSent: json['email_sent'] == true,
      emailMessage: json['email_message']?.toString() ?? '',
    );
  }
}
