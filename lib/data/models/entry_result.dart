import 'attendance_result.dart';

enum SchoolEntryStatus {
  ready,
  verified,
  unpaid,
  alreadyVerified,
  notEligible,
  invalid,
}

class SchoolEntryResult {
  final bool success;
  final SchoolEntryStatus status;
  final bool canVerify;
  final bool entryFeePaid;
  final bool entryVerified;
  final String requiredEntryFee;
  final String message;
  final String? entryVerifiedAt;
  final String? entryVerifiedByGroup;
  final ParticipantTicketInfo? participant;

  const SchoolEntryResult({
    required this.success,
    required this.status,
    required this.canVerify,
    required this.entryFeePaid,
    required this.entryVerified,
    required this.requiredEntryFee,
    required this.message,
    this.entryVerifiedAt,
    this.entryVerifiedByGroup,
    this.participant,
  });

  factory SchoolEntryResult.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status']?.toString() ?? 'invalid').toLowerCase();
    final SchoolEntryStatus parsed;
    switch (rawStatus) {
      case 'ready':
        parsed = SchoolEntryStatus.ready;
        break;
      case 'verified':
        parsed = SchoolEntryStatus.verified;
        break;
      case 'unpaid':
        parsed = SchoolEntryStatus.unpaid;
        break;
      case 'already_verified':
        parsed = SchoolEntryStatus.alreadyVerified;
        break;
      case 'not_eligible':
        parsed = SchoolEntryStatus.notEligible;
        break;
      default:
        parsed = SchoolEntryStatus.invalid;
    }

    final rawParticipant = json['participant'];
    return SchoolEntryResult(
      success: json['success'] == true,
      status: parsed,
      canVerify: json['can_verify'] == true,
      entryFeePaid: json['entry_fee_paid'] == true,
      entryVerified: json['entry_verified'] == true,
      requiredEntryFee: json['required_entry_fee']?.toString() ?? '100.00',
      message: json['message']?.toString() ?? 'Entry check completed.',
      entryVerifiedAt: json['entry_verified_at']?.toString(),
      entryVerifiedByGroup: json['entry_verified_by_group']?.toString(),
      participant: rawParticipant is Map<String, dynamic>
          ? ParticipantTicketInfo.fromJson(rawParticipant)
          : null,
    );
  }
}
