enum AttendanceScanStatus {
  valid,
  alreadyCheckedIn,
  invalid,
}

class ParticipantTicketInfo {
  final String name;
  final String leaderName;
  final String ticketId;
  final String institutionName;
  final String category;
  final String registrationType;
  final String teamName;
  final int teamSize;
  final String paymentStatus;

  const ParticipantTicketInfo({
    required this.name,
    required this.leaderName,
    required this.ticketId,
    required this.institutionName,
    required this.category,
    required this.registrationType,
    required this.teamName,
    required this.teamSize,
    required this.paymentStatus,
  });

  factory ParticipantTicketInfo.fromJson(Map<String, dynamic> json) {
    return ParticipantTicketInfo(
      name: json['name']?.toString() ?? 'Participant',
      leaderName: json['leader_name']?.toString() ?? '',
      ticketId: json['ticket_id']?.toString() ?? '',
      institutionName: json['institution_name']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      registrationType: json['registration_type']?.toString() ?? 'INDIVIDUAL',
      teamName: json['team_name']?.toString() ?? '',
      teamSize: (json['team_size'] as num?)?.toInt() ?? 1,
      paymentStatus: json['payment_status']?.toString() ?? '',
    );
  }
}

class AttendanceScanResult {
  final bool success;
  final AttendanceScanStatus status;
  final String reason;
  final String message;
  final ParticipantTicketInfo? participant;
  final String? eventName;
  final String? checkedInAt;
  final String? checkedInBy;

  const AttendanceScanResult({
    required this.success,
    required this.status,
    required this.reason,
    required this.message,
    this.participant,
    this.eventName,
    this.checkedInAt,
    this.checkedInBy,
  });

  factory AttendanceScanResult.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status']?.toString() ?? 'invalid').toLowerCase();
    AttendanceScanStatus parsedStatus;
    if (rawStatus == 'valid') {
      parsedStatus = AttendanceScanStatus.valid;
    } else if (rawStatus == 'already_checked_in') {
      parsedStatus = AttendanceScanStatus.alreadyCheckedIn;
    } else {
      parsedStatus = AttendanceScanStatus.invalid;
    }

    final rawParticipant = json['participant'];
    final rawEvent = json['event'];

    return AttendanceScanResult(
      success: json['success'] == true,
      status: parsedStatus,
      reason: json['reason']?.toString() ?? rawStatus,
      message: json['message']?.toString() ??
          json['detail']?.toString() ??
          'Ticket verification completed.',
      participant: rawParticipant is Map<String, dynamic>
          ? ParticipantTicketInfo.fromJson(rawParticipant)
          : null,
      eventName: rawEvent is Map<String, dynamic>
          ? rawEvent['name']?.toString()
          : null,
      checkedInAt: json['checked_in_at']?.toString(),
      checkedInBy: json['checked_in_by_group']?.toString() ??
          json['checked_in_by']?.toString(),
    );
  }
}

class AttendanceRecordItem {
  final String ticketId;
  final ParticipantTicketInfo participant;
  final String? checkedInAt;
  final String? checkedInByGroup;

  const AttendanceRecordItem({
    required this.ticketId,
    required this.participant,
    this.checkedInAt,
    this.checkedInByGroup,
  });

  factory AttendanceRecordItem.fromJson(Map<String, dynamic> json) {
    return AttendanceRecordItem(
      ticketId: json['ticket_id']?.toString() ?? '',
      participant: ParticipantTicketInfo.fromJson(
        (json['participant'] as Map<String, dynamic>?) ?? const {},
      ),
      checkedInAt: json['checked_in_at']?.toString(),
      checkedInByGroup: json['checked_in_by_group']?.toString(),
    );
  }
}
