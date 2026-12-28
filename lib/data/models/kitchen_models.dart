class KitchenDayInfo {
  final int day;
  final String title;
  final String date;
  final String level;

  const KitchenDayInfo({
    required this.day,
    required this.title,
    required this.date,
    required this.level,
  });

  factory KitchenDayInfo.fromJson(Map<String, dynamic> json) {
    return KitchenDayInfo(
      day: (json['day'] as num?)?.toInt() ?? 1,
      title: json['title']?.toString() ?? 'Festival Day',
      date: json['date']?.toString() ?? '',
      level: json['level']?.toString() ?? '',
    );
  }
}

class KitchenConfig {
  final String day1SchoolEntryFee;
  final String day1SchoolMealPolicy;
  final int day2FreeMealMinCompetitions;
  final int day2FreeConcertMinCompetitions;
  final bool day2PaidMealAllowedForBelowThreshold;
  final List<KitchenDayInfo> days;

  const KitchenConfig({
    required this.day1SchoolEntryFee,
    required this.day1SchoolMealPolicy,
    required this.day2FreeMealMinCompetitions,
    required this.day2FreeConcertMinCompetitions,
    required this.day2PaidMealAllowedForBelowThreshold,
    required this.days,
  });

  factory KitchenConfig.fromJson(Map<String, dynamic> json) {
    final cfg = json['config'] is Map<String, dynamic>
        ? json['config'] as Map<String, dynamic>
        : json;
    final rawDays = cfg['days'];
    final days = rawDays is List
        ? rawDays
            .whereType<Map<String, dynamic>>()
            .map(KitchenDayInfo.fromJson)
            .toList()
        : const [
            KitchenDayInfo(
              day: 1,
              title: 'Day 1 – School Festival',
              date: '2027-01-15',
              level: 'SCHOOL',
            ),
            KitchenDayInfo(
              day: 2,
              title: 'Day 2 – College Festival',
              date: '2027-01-16',
              level: 'COLLEGE',
            ),
          ];

    return KitchenConfig(
      day1SchoolEntryFee: cfg['day1_school_entry_fee']?.toString() ?? '100.00',
      day1SchoolMealPolicy: cfg['day1_school_meal_policy']?.toString() ?? 'PAID_ONLY',
      day2FreeMealMinCompetitions:
          (cfg['day2_free_meal_min_competitions'] as num?)?.toInt() ?? 2,
      day2FreeConcertMinCompetitions:
          (cfg['day2_free_concert_min_competitions'] as num?)?.toInt() ?? 3,
      day2PaidMealAllowedForBelowThreshold:
          cfg['day2_paid_meal_allowed_for_below_threshold'] != false,
      days: days,
    );
  }
}

enum KitchenEligibilityStatus {
  freeMeal,
  paidMeal,
  notEligible,
  alreadyClaimed,
  claimed,
}

class TeamRosterMember {
  final int memberIndex;
  final bool isLeader;
  final String name;
  final String classCourseDept;
  final bool hasParticipantAccount;

  const TeamRosterMember({
    required this.memberIndex,
    required this.isLeader,
    required this.name,
    required this.classCourseDept,
    required this.hasParticipantAccount,
  });

  factory TeamRosterMember.fromJson(Map<String, dynamic> json) {
    return TeamRosterMember(
      memberIndex: (json['member_index'] as num?)?.toInt() ?? 0,
      isLeader: json['is_leader'] == true,
      name: json['name']?.toString() ?? 'Member',
      classCourseDept: json['class_course_dept']?.toString() ?? '',
      hasParticipantAccount: json['has_participant_account'] == true,
    );
  }
}

class KitchenCompetitionSummary {
  final int eventId;
  final String eventName;
  final String ticketId;

  const KitchenCompetitionSummary({
    required this.eventId,
    required this.eventName,
    required this.ticketId,
  });

  factory KitchenCompetitionSummary.fromJson(Map<String, dynamic> json) {
    return KitchenCompetitionSummary(
      eventId: (json['event_id'] as num?)?.toInt() ?? 0,
      eventName: json['event_name']?.toString() ?? '',
      ticketId: json['ticket_id']?.toString() ?? '',
    );
  }
}

class KitchenScanResult {
  final bool success;
  final KitchenEligibilityStatus status;
  final String reason;
  final String message;
  final int day;
  final String dayLabel;
  final String festivalLevel;
  final String ticketId;
  final String eventName;
  final String registrationType;
  final String teamName;
  final String participantName;
  final String institutionName;
  final int selectedMemberIndex;
  final List<TeamRosterMember> teamRoster;
  final int competitionCount;
  final List<KitchenCompetitionSummary> competitions;
  final bool freeFoodCoupon;
  final bool freeConcertEntry;
  final bool canConfirm;
  final bool alreadyClaimed;
  final String? claimedAt;
  final String? claimedByGroup;

  const KitchenScanResult({
    required this.success,
    required this.status,
    required this.reason,
    required this.message,
    required this.day,
    required this.dayLabel,
    required this.festivalLevel,
    required this.ticketId,
    required this.eventName,
    required this.registrationType,
    required this.teamName,
    required this.participantName,
    required this.institutionName,
    required this.selectedMemberIndex,
    required this.teamRoster,
    required this.competitionCount,
    required this.competitions,
    required this.freeFoodCoupon,
    required this.freeConcertEntry,
    required this.canConfirm,
    required this.alreadyClaimed,
    this.claimedAt,
    this.claimedByGroup,
  });

  factory KitchenScanResult.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status']?.toString() ?? 'not_eligible').toLowerCase();
    final KitchenEligibilityStatus parsed;
    switch (rawStatus) {
      case 'free_meal':
        parsed = KitchenEligibilityStatus.freeMeal;
        break;
      case 'paid_meal':
        parsed = KitchenEligibilityStatus.paidMeal;
        break;
      case 'already_claimed':
        parsed = KitchenEligibilityStatus.alreadyClaimed;
        break;
      case 'claimed':
        parsed = KitchenEligibilityStatus.claimed;
        break;
      default:
        parsed = KitchenEligibilityStatus.notEligible;
    }

    final participant = (json['participant'] as Map<String, dynamic>?) ?? const {};
    final rawRoster = json['team_roster'];
    final roster = rawRoster is List
        ? rawRoster
            .whereType<Map<String, dynamic>>()
            .map(TeamRosterMember.fromJson)
            .toList()
        : <TeamRosterMember>[];

    final rawComps = json['competitions'];
    final comps = rawComps is List
        ? rawComps
            .whereType<Map<String, dynamic>>()
            .map(KitchenCompetitionSummary.fromJson)
            .toList()
        : <KitchenCompetitionSummary>[];

    return KitchenScanResult(
      success: json['success'] == true,
      status: parsed,
      reason: json['reason']?.toString() ?? rawStatus,
      message: json['message']?.toString() ?? 'Eligibility check complete.',
      day: (json['day'] as num?)?.toInt() ?? 1,
      dayLabel: json['day_label']?.toString() ?? 'Festival Day',
      festivalLevel: json['festival_level']?.toString() ?? '',
      ticketId: json['ticket_id']?.toString() ?? participant['ticket_id']?.toString() ?? '',
      eventName: json['event_name']?.toString() ?? '',
      registrationType: json['registration_type']?.toString() ?? 'INDIVIDUAL',
      teamName: json['team_name']?.toString() ?? '',
      participantName: participant['name']?.toString() ?? 'Participant',
      institutionName: participant['institution_name']?.toString() ?? '',
      selectedMemberIndex: (participant['member_index'] as num?)?.toInt() ?? 0,
      teamRoster: roster,
      competitionCount: (json['competition_count'] as num?)?.toInt() ?? 0,
      competitions: comps,
      freeFoodCoupon: json['free_food_coupon'] == true,
      freeConcertEntry: json['free_concert_entry'] == true,
      canConfirm: json['can_confirm'] == true,
      alreadyClaimed: json['already_claimed'] == true,
      claimedAt: json['claimed_at']?.toString(),
      claimedByGroup: json['claimed_by_group']?.toString(),
    );
  }
}
