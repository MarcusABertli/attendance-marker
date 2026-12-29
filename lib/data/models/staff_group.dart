class AssignedEvent {
  final int id;
  final String slug;
  final String eventName;
  final String title;
  final int day;
  final String? eventDate;
  final String dateDisplay;
  final String time;
  final String venue;
  final String category;
  final String programGroup;
  final String audienceMode;
  final String participationType;
  final String registrationMode;
  final int minTeamSize;
  final int maxTeamSize;
  final bool isFixedTeamSize;
  final double? registrationFee;
  final String feeNote;
  final bool isVisible;
  final bool isRegistrationOpen;
  final bool isSpotRegistrationOnly;
  final String spotRegistration;
  final bool allowsSpotRegistration;
  final bool paymentRequired;
  final int registrationCount;
  final int checkedInCount;

  const AssignedEvent({
    required this.id,
    required this.slug,
    required this.eventName,
    required this.title,
    required this.day,
    this.eventDate,
    required this.dateDisplay,
    required this.time,
    required this.venue,
    required this.category,
    required this.programGroup,
    required this.audienceMode,
    required this.participationType,
    required this.registrationMode,
    required this.minTeamSize,
    required this.maxTeamSize,
    required this.isFixedTeamSize,
    this.registrationFee,
    required this.feeNote,
    required this.isVisible,
    required this.isRegistrationOpen,
    required this.isSpotRegistrationOnly,
    required this.spotRegistration,
    required this.allowsSpotRegistration,
    required this.paymentRequired,
    required this.registrationCount,
    required this.checkedInCount,
  });

  String get displayTitle => title.isNotEmpty ? title : eventName;

  String get dayLabel {
    if (day == 1) return 'Day 1 • School Level';
    if (day == 2) return 'Day 2 • College Level';
    return 'Both Days';
  }

  String get feeDisplay {
    if (day == 1) return 'Free (School Entry ₹100 at Gate)';
    if (registrationFee == null) return feeNote.isNotEmpty ? feeNote : 'TBA';
    if (registrationFee == 0) return 'Free';
    return '₹${registrationFee!.toStringAsFixed(registrationFee! % 1 == 0 ? 0 : 2)}';
  }

  bool get supportsSchoolEntry =>
      day == 1 || day == 0 || audienceMode.toUpperCase() == 'SCHOOL';

  factory AssignedEvent.fromJson(Map<String, dynamic> json) {
    double? parsedFee;
    final rawFee = json['registration_fee'];
    if (rawFee is num) {
      parsedFee = rawFee.toDouble();
    } else if (rawFee is String && rawFee.trim().isNotEmpty) {
      parsedFee = double.tryParse(rawFee.trim());
    }

    return AssignedEvent(
      id: (json['id'] as num?)?.toInt() ?? 0,
      slug: json['slug']?.toString() ?? '',
      eventName: json['event_name']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      day: (json['day'] as num?)?.toInt() ?? 1,
      eventDate: json['event_date']?.toString(),
      dateDisplay: json['date_display']?.toString() ?? '',
      time: json['time']?.toString() ?? 'TBA',
      venue: json['venue']?.toString() ?? 'Christ College Campus',
      category: json['category']?.toString() ?? '',
      programGroup: json['program_group']?.toString() ?? '',
      audienceMode: json['audience_mode']?.toString() ?? 'BOTH',
      participationType: json['participation_type']?.toString() ?? 'INDIVIDUAL',
      registrationMode: json['registration_mode']?.toString() ?? 'SOLO',
      minTeamSize: (json['min_team_size'] as num?)?.toInt() ?? 1,
      maxTeamSize: (json['max_team_size'] as num?)?.toInt() ?? 1,
      isFixedTeamSize: json['is_fixed_team_size'] == true,
      registrationFee: parsedFee,
      feeNote: json['fee_note']?.toString() ?? '',
      isVisible: json['is_visible'] != false,
      isRegistrationOpen: json['is_registration_open'] != false,
      isSpotRegistrationOnly: json['is_spot_registration_only'] == true,
      spotRegistration: json['spot_registration']?.toString() ?? '',
      allowsSpotRegistration: json['allows_spot_registration'] == true,
      paymentRequired: json['payment_required'] == true,
      registrationCount: (json['registration_count'] as num?)?.toInt() ?? 0,
      checkedInCount: (json['checked_in_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class StaffGroup {
  final int id;
  final String name;
  final String username;
  final bool canDay1Kitchen;
  final bool canDay2Kitchen;
  final bool canEntryVerify;
  final bool isActive;
  final List<AssignedEvent> assignedEvents;

  const StaffGroup({
    required this.id,
    required this.name,
    required this.username,
    required this.canDay1Kitchen,
    required this.canDay2Kitchen,
    required this.canEntryVerify,
    required this.isActive,
    required this.assignedEvents,
  });

  bool get hasEventDuty => assignedEvents.isNotEmpty;
  bool get canKitchenDuty => canDay1Kitchen || canDay2Kitchen;
  List<int> get allowedKitchenDays => [
        if (canDay1Kitchen) 1,
        if (canDay2Kitchen) 2,
      ];

  factory StaffGroup.fromJson(Map<String, dynamic> json) {
    final rawEvents = json['assigned_events'];
    final events = rawEvents is List
        ? rawEvents
            .whereType<Map<String, dynamic>>()
            .map(AssignedEvent.fromJson)
            .toList()
        : <AssignedEvent>[];
    final canVerify = json['can_entry_verify'] == true ||
        events.any((e) => e.supportsSchoolEntry);

    return StaffGroup(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? 'Staff Group',
      username: json['username']?.toString() ?? '',
      canDay1Kitchen: json['can_day1_kitchen'] == true,
      canDay2Kitchen: json['can_day2_kitchen'] == true,
      canEntryVerify: canVerify,
      isActive: json['is_active'] != false,
      assignedEvents: events,
    );
  }
}
