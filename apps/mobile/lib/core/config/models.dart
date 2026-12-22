import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Philippine DOH Administrative Order No. 2018-0013 exposure categories.
enum DohCategory {
  cat1(
    shortCode: 'CAT I',
    badgeText: 'CAT I · Wash Only',
    urgencyLabel: 'Low Risk · Standard Care',
    clinicalSummary:
        'Touching/feeding animals or licks on intact skin. Immediate soap-and-water washing; no ARV/RIG usually required unless advised by clinician.',
    bgColor: VabcColors.cat1Bg,
    borderColor: VabcColors.cat1Border,
    fgColor: VabcColors.cat1Fg,
    icon: Icons.check_circle_outline_rounded,
  ),
  cat2(
    shortCode: 'CAT II',
    badgeText: 'CAT II · ARV Required',
    urgencyLabel: 'Moderate · Same-Day Visit',
    clinicalSummary:
        'Nibbling of uncovered skin, minor scratches, or abrasions without bleeding. Requires immediate wound washing and anti-rabies vaccine (ARV).',
    bgColor: VabcColors.cat2Bg,
    borderColor: VabcColors.cat2Border,
    fgColor: VabcColors.cat2Fg,
    icon: Icons.warning_amber_rounded,
  ),
  cat3(
    shortCode: 'CAT III',
    badgeText: 'CAT III · ARV + RIG Urgent',
    urgencyLabel: 'High Urgency · Immediate Clinic Care',
    clinicalSummary:
        'Single or multiple transdermal bites/scratches, licks on broken skin, or head/neck exposure. Requires immediate wound wash, ARV, and RIG.',
    bgColor: VabcColors.cat3Bg,
    borderColor: VabcColors.cat3Border,
    fgColor: VabcColors.cat3Fg,
    icon: Icons.gpp_maybe_rounded,
  );

  const DohCategory({
    required this.shortCode,
    required this.badgeText,
    required this.urgencyLabel,
    required this.clinicalSummary,
    required this.bgColor,
    required this.borderColor,
    required this.fgColor,
    required this.icon,
  });

  final String shortCode;
  final String badgeText;
  final String urgencyLabel;
  final String clinicalSummary;
  final Color bgColor;
  final Color borderColor;
  final Color fgColor;
  final IconData icon;
}

/// PEP dose schedule state across branches.
enum PepDoseStatus {
  completed('Completed', VabcColors.mintSoft, VabcColors.mintInk),
  dueToday('Due Today', VabcColors.ceruleanSoft, VabcColors.ceruleanHover),
  upcoming('Upcoming', VabcColors.ceruleanSoft, VabcColors.ceruleanHover),
  overdue('Overdue', VabcColors.cat3Bg, VabcColors.cat3Fg);

  const PepDoseStatus(this.label, this.bgColor, this.fgColor);

  final String label;
  final Color bgColor;
  final Color fgColor;
}

/// Dynamic clinic branch lifecycle status.
enum BranchStatus {
  active('Active', VabcColors.mintSoft, VabcColors.mintInk),
  tempClosed('Temp. Closed', VabcColors.cat2Bg, VabcColors.cat2Fg);

  const BranchStatus(this.label, this.bgColor, this.fgColor);

  final String label;
  final Color bgColor;
  final Color fgColor;
}

/// Four onboarding guide checkpoints shown in the bottom-right app guide.
enum OnboardingStep {
  viewQrPass(
    title: 'View Digital QR Pass',
    subtitle: 'Open QR Pass to see your < 3s check-in code & encoded medical summary.',
    actionLabel: 'Open QR Pass',
  ),
  findNearMe(
    title: 'Explore Victorio Near Me',
    subtitle: 'Find the nearest active Victorio ABC clinic by area.',
    actionLabel: 'Find Clinic',
  ),
  completeMedicalInfo(
    title: 'Save Patient Medical Info & Allergies',
    subtitle: 'Keep weight, allergies, and prior shots ready for nurse QR scanning.',
    actionLabel: 'Go to Profile',
  ),
  checkVisits(
    title: 'Review PEP Schedule & Appointments',
    subtitle: 'Check your Day 0–28 dose timeline or book a cross-branch visit.',
    actionLabel: 'Open Visits',
  );

  const OnboardingStep({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
}

/// Patient identity bound to Digital QR Vaccination Passport.
class PatientProfile {
  const PatientProfile({
    required this.patientUid,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.barangay,
    required this.municipality,
    required this.homeBranchCode,
    required this.homeBranchName,
    this.authProvider = 'email',
    this.profileCompleted = true,
  });

  final String patientUid;
  final String fullName;
  final String phone;
  final String email;
  final String barangay;
  final String municipality;
  final String homeBranchCode;
  final String homeBranchName;
  final String authProvider;
  final bool profileCompleted;

  PatientProfile copyWith({
    String? patientUid,
    String? fullName,
    String? phone,
    String? email,
    String? barangay,
    String? municipality,
    String? homeBranchCode,
    String? homeBranchName,
    String? authProvider,
    bool? profileCompleted,
  }) {
    return PatientProfile(
      patientUid: patientUid ?? this.patientUid,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      barangay: barangay ?? this.barangay,
      municipality: municipality ?? this.municipality,
      homeBranchCode: homeBranchCode ?? this.homeBranchCode,
      homeBranchName: homeBranchName ?? this.homeBranchName,
      authProvider: authProvider ?? this.authProvider,
      profileCompleted: profileCompleted ?? this.profileCompleted,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'patientUid': patientUid,
        'fullName': fullName,
        'phone': phone,
        'email': email,
        'barangay': barangay,
        'municipality': municipality,
        'homeBranchCode': homeBranchCode,
        'homeBranchName': homeBranchName,
        'authProvider': authProvider,
        'profileCompleted': profileCompleted,
      };

  factory PatientProfile.fromJson(Map<String, dynamic> json) {
    return PatientProfile(
      patientUid: (json['patientUid'] ?? 'VABC-2026-00481').toString(),
      fullName: (json['fullName'] ?? 'Maria Santos').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      barangay: (json['barangay'] ?? '').toString(),
      municipality: (json['municipality'] ?? '').toString(),
      homeBranchCode: (json['homeBranchCode'] ?? 'VABC-BLW').toString(),
      homeBranchName: (json['homeBranchName'] ?? 'Baliwag').toString(),
      authProvider: (json['authProvider'] ?? 'email').toString(),
      profileCompleted: json['profileCompleted'] != false,
    );
  }
}

/// Clinical intake details encoded into the patient's scannable medical QR.
class PatientMedicalInfo {
  const PatientMedicalInfo({
    required this.dateOfBirth,
    required this.ageYears,
    required this.sex,
    required this.weightKg,
    required this.bloodType,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.allergies,
    required this.otherAllergiesNotes,
    required this.hasPriorRabiesVaccine,
    required this.priorRabiesVaccineDetails,
    required this.lastTetanusShot,
    required this.currentMedications,
    required this.conditions,
  });

  final String dateOfBirth;
  final int ageYears;
  final String sex;
  final double weightKg;
  final String bloodType;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final List<String> allergies;
  final String otherAllergiesNotes;
  final bool hasPriorRabiesVaccine;
  final String priorRabiesVaccineDetails;
  final String lastTetanusShot;
  final String currentMedications;
  final List<String> conditions;

  String get allergiesDisplay {
    final items = <String>[
      ...allergies.where((a) => a != 'None Known'),
      if (otherAllergiesNotes.trim().isNotEmpty) otherAllergiesNotes.trim(),
    ];
    return items.isEmpty ? 'None known' : items.join(', ');
  }

  String get conditionsDisplay {
    return conditions.isEmpty ? 'None reported' : conditions.join(', ');
  }

  PatientMedicalInfo copyWith({
    String? dateOfBirth,
    int? ageYears,
    String? sex,
    double? weightKg,
    String? bloodType,
    String? emergencyContactName,
    String? emergencyContactPhone,
    List<String>? allergies,
    String? otherAllergiesNotes,
    bool? hasPriorRabiesVaccine,
    String? priorRabiesVaccineDetails,
    String? lastTetanusShot,
    String? currentMedications,
    List<String>? conditions,
  }) {
    return PatientMedicalInfo(
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      ageYears: ageYears ?? this.ageYears,
      sex: sex ?? this.sex,
      weightKg: weightKg ?? this.weightKg,
      bloodType: bloodType ?? this.bloodType,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
      allergies: allergies ?? this.allergies,
      otherAllergiesNotes: otherAllergiesNotes ?? this.otherAllergiesNotes,
      hasPriorRabiesVaccine:
          hasPriorRabiesVaccine ?? this.hasPriorRabiesVaccine,
      priorRabiesVaccineDetails:
          priorRabiesVaccineDetails ?? this.priorRabiesVaccineDetails,
      lastTetanusShot: lastTetanusShot ?? this.lastTetanusShot,
      currentMedications: currentMedications ?? this.currentMedications,
      conditions: conditions ?? this.conditions,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'dateOfBirth': dateOfBirth,
        'ageYears': ageYears,
        'sex': sex,
        'weightKg': weightKg,
        'bloodType': bloodType,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
        'allergies': allergies,
        'otherAllergiesNotes': otherAllergiesNotes,
        'hasPriorRabiesVaccine': hasPriorRabiesVaccine,
        'priorRabiesVaccineDetails': priorRabiesVaccineDetails,
        'lastTetanusShot': lastTetanusShot,
        'currentMedications': currentMedications,
        'conditions': conditions,
      };

  factory PatientMedicalInfo.fromJson(Map<String, dynamic> json) {
    return PatientMedicalInfo(
      dateOfBirth: (json['dateOfBirth'] ?? '').toString(),
      ageYears: (json['ageYears'] as num?)?.toInt() ?? 28,
      sex: (json['sex'] ?? 'Female').toString(),
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 56.0,
      bloodType: (json['bloodType'] ?? 'O+').toString(),
      emergencyContactName: (json['emergencyContactName'] ?? '').toString(),
      emergencyContactPhone: (json['emergencyContactPhone'] ?? '').toString(),
      allergies: (json['allergies'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      otherAllergiesNotes: (json['otherAllergiesNotes'] ?? '').toString(),
      hasPriorRabiesVaccine: json['hasPriorRabiesVaccine'] == true,
      priorRabiesVaccineDetails:
          (json['priorRabiesVaccineDetails'] ?? '').toString(),
      lastTetanusShot: (json['lastTetanusShot'] ?? '').toString(),
      currentMedications: (json['currentMedications'] ?? 'None').toString(),
      conditions: (json['conditions'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

/// Service pricing synced from `public.branches.branch_config.pricing`.
class BranchPricing {
  const BranchPricing({
    this.pvrvDose = 650,
    this.erig200Iu = 1800,
    this.tetanusWash = 350,
    this.day28PepPackage = 2400,
  });

  final int pvrvDose;
  final int erig200Iu;
  final int tetanusWash;
  final int day28PepPackage;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'pvrv_dose': pvrvDose,
        'erig_200iu': erig200Iu,
        'tetanus_wash': tetanusWash,
        'day28_pep_package': day28PepPackage,
      };

  factory BranchPricing.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BranchPricing();
    return BranchPricing(
      pvrvDose: (json['pvrv_dose'] as num?)?.toInt() ?? 650,
      erig200Iu: (json['erig_200iu'] as num?)?.toInt() ?? 1800,
      tetanusWash: (json['tetanus_wash'] as num?)?.toInt() ?? 350,
      day28PepPackage: (json['day28_pep_package'] as num?)?.toInt() ?? 2400,
    );
  }
}

/// Accepted payment channels synced from `public.branches.branch_config.pos_channels`.
class BranchPosChannels {
  const BranchPosChannels({
    this.cashGcashQr = true,
    this.mayaCardTerminal = true,
    this.hmoBilling = true,
    this.philhealthAbtp = true,
  });

  final bool cashGcashQr;
  final bool mayaCardTerminal;
  final bool hmoBilling;
  final bool philhealthAbtp;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'cash_gcash_qr': cashGcashQr,
        'maya_card_terminal': mayaCardTerminal,
        'hmo_billing': hmoBilling,
        'philhealth_abtp': philhealthAbtp,
      };

  factory BranchPosChannels.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BranchPosChannels();
    return BranchPosChannels(
      cashGcashQr: json['cash_gcash_qr'] != false,
      mayaCardTerminal: json['maya_card_terminal'] != false,
      hmoBilling: json['hmo_billing'] != false,
      philhealthAbtp: json['philhealth_abtp'] != false,
    );
  }
}

/// Victorio ABC clinic branch record synced with `public.branches`.
class ClinicBranch {
  const ClinicBranch({
    required this.id,
    required this.code,
    required this.name,
    required this.area,
    required this.municipality,
    required this.address,
    required this.hours,
    required this.contactNo,
    required this.status,
    required this.availableSlots,
    required this.lat,
    required this.lng,
    this.services = 'PEP · PrEP · Cat III ERIG/HRIG · Tetanus',
    this.mapsQuery = '',
    this.facebookUrl = '',
    this.pricing = const BranchPricing(),
    this.posChannels = const BranchPosChannels(),
  });

  final String id;
  final String code;
  final String name;
  final String area;
  final String municipality;
  final String address;
  final String hours;
  final String contactNo;
  final BranchStatus status;
  final List<String> availableSlots;
  final double lat;
  final double lng;
  final String services;
  final String mapsQuery;
  final String facebookUrl;
  final BranchPricing pricing;
  final BranchPosChannels posChannels;

  bool get isBookable => status == BranchStatus.active;

  String get displayName =>
      area.toLowerCase() == name.toLowerCase() ? name : '$name ($area)';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'branch_code': code,
        'short_name': name,
        'area': area,
        'municipality': municipality,
        'address': address,
        'hours': hours,
        'phone': contactNo,
        'is_active': isBookable,
        'availableSlots': availableSlots,
        'lat': lat,
        'lng': lng,
        'services': services,
        'maps_query': mapsQuery,
        'facebook_url': facebookUrl,
        'branch_config': <String, dynamic>{
          'pricing': pricing.toJson(),
          'pos_channels': posChannels.toJson(),
        },
      };

  factory ClinicBranch.fromSupabase(
    Map<String, dynamic> row, {
    List<String> defaultSlots = const <String>[
      '08:30 AM',
      '10:00 AM',
      '11:00 AM',
      '01:30 PM',
      '03:00 PM',
      '04:00 PM',
    ],
  }) {
    final id = (row['id'] ?? '').toString().trim();
    final rawName = (row['short_name'] ?? row['name'] ?? id)
        .toString()
        .replaceFirst(RegExp(r'^Victorio ABC\s*[—-]\s*'), '')
        .trim();
    final rawCode = (row['branch_code'] ?? '').toString().trim();
    final fallbackCode = rawCode.isNotEmpty
        ? rawCode
        : 'VABC-${id.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase().padRight(3, 'X').substring(0, 3)}';
    final area = (row['area'] ?? rawName).toString().trim();
    final config = row['branch_config'] is Map<String, dynamic>
        ? row['branch_config'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final pricingMap = config['pricing'] is Map<String, dynamic>
        ? config['pricing'] as Map<String, dynamic>
        : null;
    final posMap = config['pos_channels'] is Map<String, dynamic>
        ? config['pos_channels'] as Map<String, dynamic>
        : null;
    final slots = row['availableSlots'] is List<dynamic>
        ? (row['availableSlots'] as List<dynamic>)
            .map((e) => e.toString())
            .toList()
        : defaultSlots;

    return ClinicBranch(
      id: id,
      code: fallbackCode,
      name: rawName,
      area: area.isEmpty ? rawName : area,
      municipality: (row['municipality'] ?? area).toString(),
      address: (row['address'] ?? '').toString(),
      hours: (row['hours'] ?? 'Open Daily · 8:00 AM – 5:00 PM').toString(),
      contactNo: _formatPhone((row['phone'] ?? '').toString()),
      status: row['is_active'] == false
          ? BranchStatus.tempClosed
          : BranchStatus.active,
      availableSlots: slots,
      lat: (row['lat'] as num?)?.toDouble() ?? 14.8238,
      lng: (row['lng'] as num?)?.toDouble() ?? 120.9545,
      services:
          (row['services'] ?? 'PEP · PrEP · Cat III ERIG/HRIG · Tetanus')
              .toString(),
      mapsQuery: (row['maps_query'] ?? row['address'] ?? rawName).toString(),
      facebookUrl: (row['facebook_url'] ?? '').toString(),
      pricing: BranchPricing.fromJson(pricingMap),
      posChannels: BranchPosChannels.fromJson(posMap),
    );
  }

  static String _formatPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 11 && digits.startsWith('09')) {
      return '${digits.substring(0, 4)} ${digits.substring(4, 7)} ${digits.substring(7)}';
    }
    return raw.trim();
  }
}

/// Branch paired with estimated distance & travel time from a chosen area.
class BranchDistanceEstimate {
  const BranchDistanceEstimate({
    required this.branch,
    required this.distanceKm,
    required this.travelMinutes,
    required this.routeHint,
  });

  final ClinicBranch branch;
  final double distanceKm;
  final int travelMinutes;
  final String routeHint;
}

/// Single dose node inside a patient's cross-branch PEP regimen.
class PepDose {
  const PepDose({
    required this.doseNumber,
    required this.dayLabel,
    required this.scheduledDateLabel,
    required this.status,
    required this.branchCode,
    required this.branchName,
    required this.administeredBy,
    required this.channels,
    this.scheduledDate,
  });

  final int doseNumber;
  final String dayLabel;
  final String scheduledDateLabel;
  final PepDoseStatus status;
  final String branchCode;
  final String branchName;
  final String? administeredBy;
  final List<String> channels;
  final DateTime? scheduledDate;

  factory PepDose.fromSupabase(
    Map<String, dynamic> row, {
    List<ClinicBranch> branches = const <ClinicBranch>[],
    int fallbackDoseNumber = 1,
  }) {
    final doseDay = (row['dose_day'] as num?)?.toInt();
    final doseNumber =
        (row['dose_number'] as num?)?.toInt() ?? fallbackDoseNumber;
    final dayLabel = (row['day_label'] ?? 'Day ${doseDay ?? 0}').toString();
    final parsedDate = row['scheduled_date'] != null
        ? DateTime.tryParse(row['scheduled_date'].toString())
        : null;
    final dateLabel = (row['scheduled_date_label'] ??
            (parsedDate != null ? _formatDoseDate(parsedDate) : ''))
        .toString();

    final rawStatus = (row['status'] ?? 'scheduled').toString().toLowerCase();
    final PepDoseStatus status;
    if (rawStatus == 'completed' || row['administered_at'] != null) {
      status = PepDoseStatus.completed;
    } else if (rawStatus == 'overdue') {
      status = PepDoseStatus.overdue;
    } else if (rawStatus == 'due_today' || rawStatus == 'duetoday') {
      status = PepDoseStatus.dueToday;
    } else if (parsedDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final due = DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
      if (due.isBefore(today)) {
        status = PepDoseStatus.overdue;
      } else if (due.year == today.year &&
          due.month == today.month &&
          due.day == today.day) {
        status = PepDoseStatus.dueToday;
      } else {
        status = PepDoseStatus.upcoming;
      }
    } else {
      status = PepDoseStatus.upcoming;
    }

    final branchId = (row['branch_id'] ?? '').toString();
    ClinicBranch? matchedBranch;
    for (final b in branches) {
      if (b.id == branchId || b.code == branchId) {
        matchedBranch = b;
        break;
      }
    }

    final branchCode =
        (row['branch_code'] ?? matchedBranch?.code ?? 'VABC-BLW').toString();
    final branchName =
        (row['branch_name'] ?? matchedBranch?.name ?? 'Baliwag').toString();

    return PepDose(
      doseNumber: doseNumber,
      dayLabel: dayLabel,
      scheduledDateLabel: dateLabel,
      status: status,
      branchCode: branchCode,
      branchName: branchName,
      administeredBy: row['administered_by']?.toString(),
      channels: (row['channels'] as List<dynamic>? ??
              const <dynamic>['SMS', 'Email', 'Push'])
          .map((e) => e.toString())
          .toList(),
      scheduledDate: parsedDate,
    );
  }

  static String _formatDoseDate(DateTime date) {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final mon = months[date.month - 1];
    final day = date.day.toString().padLeft(2, '0');
    return '$mon $day, ${date.year}';
  }
}

/// Real-time seat availability for a single clinic slot on a given date.
class SlotAvailability {
  const SlotAvailability({
    required this.slotLabel,
    required this.startsAt,
    required this.endsAt,
    required this.totalCapacity,
    required this.bookedCount,
    required this.remainingSeats,
    required this.isAvailable,
  });

  final String slotLabel;
  final DateTime startsAt;
  final DateTime endsAt;
  final int totalCapacity;
  final int bookedCount;
  final int remainingSeats;
  final bool isAvailable;

  SlotAvailability copyWith({
    int? totalCapacity,
    int? bookedCount,
    int? remainingSeats,
    bool? isAvailable,
  }) {
    return SlotAvailability(
      slotLabel: slotLabel,
      startsAt: startsAt,
      endsAt: endsAt,
      totalCapacity: totalCapacity ?? this.totalCapacity,
      bookedCount: bookedCount ?? this.bookedCount,
      remainingSeats: remainingSeats ?? this.remainingSeats,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }

  factory SlotAvailability.fromRpcJson(Map<String, dynamic> json) {
    final total = (json['total_capacity'] as num?)?.toInt() ?? 4;
    final booked = (json['booked_count'] as num?)?.toInt() ?? 0;
    final remaining =
        (json['remaining_seats'] as num?)?.toInt() ?? (total - booked).clamp(0, total);
    final available = json['is_available'] is bool
        ? json['is_available'] as bool
        : remaining > 0;
    final now = DateTime.now();
    final startsAt = DateTime.tryParse((json['starts_at'] ?? '').toString()) ?? now;
    final endsAt = DateTime.tryParse((json['ends_at'] ?? '').toString()) ??
        startsAt.add(const Duration(minutes: 30));

    return SlotAvailability(
      slotLabel: (json['slot_label'] ?? '').toString(),
      startsAt: startsAt,
      endsAt: endsAt,
      totalCapacity: total,
      bookedCount: booked,
      remainingSeats: remaining,
      isAvailable: available,
    );
  }
}

/// Booked or completed clinic visit at any active Victorio ABC branch.
class ClinicAppointment {
  const ClinicAppointment({
    required this.id,
    required this.branchCode,
    required this.branchName,
    required this.visitType,
    required this.dateLabel,
    required this.timeSlot,
    required this.status,
    this.dependentName = '',
    this.visitNote = '',
    this.scheduledDate,
    this.seatNo,
    this.pepSeriesId,
    this.pepDayOffset,
  });

  final String id;
  final String branchCode;
  final String branchName;
  final String visitType;
  final String dateLabel;
  final String timeSlot;
  final String status;
  final String dependentName;
  final String visitNote;
  final DateTime? scheduledDate;
  final int? seatNo;
  final String? pepSeriesId;
  final int? pepDayOffset;

  ClinicAppointment copyWith({
    String? status,
    DateTime? scheduledDate,
    int? seatNo,
    String? pepSeriesId,
    int? pepDayOffset,
  }) {
    return ClinicAppointment(
      id: id,
      branchCode: branchCode,
      branchName: branchName,
      visitType: visitType,
      dateLabel: dateLabel,
      timeSlot: timeSlot,
      status: status ?? this.status,
      dependentName: dependentName,
      visitNote: visitNote,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      seatNo: seatNo ?? this.seatNo,
      pepSeriesId: pepSeriesId ?? this.pepSeriesId,
      pepDayOffset: pepDayOffset ?? this.pepDayOffset,
    );
  }
}

/// Multi-channel PEP or booking alert item.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestampLabel,
    required this.channels,
    this.isRead = false,
    this.isUrgent = false,
  });

  final String id;
  final String title;
  final String body;
  final String timestampLabel;
  final List<String> channels;
  final bool isRead;
  final bool isUrgent;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      timestampLabel: timestampLabel,
      channels: channels,
      isRead: isRead ?? this.isRead,
      isUrgent: isUrgent,
    );
  }
}

/// Clinic-wide CMS settings synced from `public.site_settings`.
class SiteSettings {
  const SiteSettings({
    this.announcementBanner = '',
    this.emergencyHotline = '0945 437 8284',
    this.contactEmail = 'care@victorioabc.ph',
    this.showFaq = false,
    this.showPartners = false,
    this.serviceHighlights = const <String>[],
  });

  final String announcementBanner;
  final String emergencyHotline;
  final String contactEmail;
  final bool showFaq;
  final bool showPartners;
  final List<String> serviceHighlights;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'announcement_banner': announcementBanner,
        'emergency_hotline': emergencyHotline,
        'contact_email': contactEmail,
        'show_faq': showFaq,
        'show_partners': showPartners,
        'service_highlights': serviceHighlights,
      };

  factory SiteSettings.fromJson(Map<String, dynamic>? row) {
    if (row == null) return const SiteSettings();
    return SiteSettings(
      announcementBanner: (row['announcement_banner'] ?? '').toString().trim(),
      emergencyHotline:
          (row['emergency_hotline'] ?? '0945 437 8284').toString().trim(),
      contactEmail:
          (row['contact_email'] ?? 'care@victorioabc.ph').toString().trim(),
      showFaq: row['show_faq'] == true,
      showPartners: row['show_partners'] == true,
      serviceHighlights:
          (row['service_highlights'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(),
    );
  }
}

/// Family or dependent profile managed under a guardian's Victorio ABC account.
class FamilyDependent {
  const FamilyDependent({
    required this.id,
    required this.dependentUid,
    required this.fullName,
    this.guardianUserId = '',
    this.primaryPatientId = '',
    this.relationship = 'Child',
    this.dateOfBirth = '',
    this.ageYears = 0,
    this.sex = 'Male',
    this.weightKg = 0.0,
    this.bloodType = '',
    this.allergies = const <String>[],
    this.otherAllergiesNotes = '',
    this.conditions = const <String>[],
    this.currentMedications = 'None',
    this.hasPriorRabiesVaccine = false,
    this.lastTetanusShot = '',
    this.avatarColor = '#0284C7',
  });

  final String id;
  final String guardianUserId;
  final String primaryPatientId;
  final String dependentUid;
  final String fullName;
  final String relationship;
  final String dateOfBirth;
  final int ageYears;
  final String sex;
  final double weightKg;
  final String bloodType;
  final List<String> allergies;
  final String otherAllergiesNotes;
  final List<String> conditions;
  final String currentMedications;
  final bool hasPriorRabiesVaccine;
  final String lastTetanusShot;
  final String avatarColor;

  String get allergiesDisplay {
    final items = <String>[
      ...allergies.where((a) => a != 'None Known'),
      if (otherAllergiesNotes.trim().isNotEmpty) otherAllergiesNotes.trim(),
    ];
    return items.isEmpty ? 'None known' : items.join(', ');
  }

  PatientMedicalInfo toMedicalInfo({
    required String emergencyContactName,
    required String emergencyContactPhone,
  }) {
    return PatientMedicalInfo(
      dateOfBirth: dateOfBirth,
      ageYears: ageYears,
      sex: sex,
      weightKg: weightKg,
      bloodType: bloodType,
      emergencyContactName: emergencyContactName,
      emergencyContactPhone: emergencyContactPhone,
      allergies: allergies,
      otherAllergiesNotes: otherAllergiesNotes,
      hasPriorRabiesVaccine: hasPriorRabiesVaccine,
      priorRabiesVaccineDetails: '',
      lastTetanusShot: lastTetanusShot,
      currentMedications: currentMedications,
      conditions: conditions,
    );
  }

  FamilyDependent copyWith({
    String? id,
    String? guardianUserId,
    String? primaryPatientId,
    String? dependentUid,
    String? fullName,
    String? relationship,
    String? dateOfBirth,
    int? ageYears,
    String? sex,
    double? weightKg,
    String? bloodType,
    List<String>? allergies,
    String? otherAllergiesNotes,
    List<String>? conditions,
    String? currentMedications,
    bool? hasPriorRabiesVaccine,
    String? lastTetanusShot,
    String? avatarColor,
  }) {
    return FamilyDependent(
      id: id ?? this.id,
      guardianUserId: guardianUserId ?? this.guardianUserId,
      primaryPatientId: primaryPatientId ?? this.primaryPatientId,
      dependentUid: dependentUid ?? this.dependentUid,
      fullName: fullName ?? this.fullName,
      relationship: relationship ?? this.relationship,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      ageYears: ageYears ?? this.ageYears,
      sex: sex ?? this.sex,
      weightKg: weightKg ?? this.weightKg,
      bloodType: bloodType ?? this.bloodType,
      allergies: allergies ?? this.allergies,
      otherAllergiesNotes: otherAllergiesNotes ?? this.otherAllergiesNotes,
      conditions: conditions ?? this.conditions,
      currentMedications: currentMedications ?? this.currentMedications,
      hasPriorRabiesVaccine:
          hasPriorRabiesVaccine ?? this.hasPriorRabiesVaccine,
      lastTetanusShot: lastTetanusShot ?? this.lastTetanusShot,
      avatarColor: avatarColor ?? this.avatarColor,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'guardian_user_id': guardianUserId,
        'primary_patient_id': primaryPatientId,
        'dependent_uid': dependentUid,
        'full_name': fullName,
        'relationship': relationship,
        'date_of_birth': dateOfBirth,
        'age_years': ageYears,
        'sex': sex,
        'weight_kg': weightKg,
        'blood_type': bloodType,
        'allergies': allergies,
        'other_allergies_notes': otherAllergiesNotes,
        'conditions': conditions,
        'current_medications': currentMedications,
        'has_prior_rabies_vaccine': hasPriorRabiesVaccine,
        'last_tetanus_shot': lastTetanusShot,
        'avatar_color': avatarColor,
      };

  factory FamilyDependent.fromSupabase(Map<String, dynamic> row) {
    return FamilyDependent(
      id: (row['id'] ?? '').toString(),
      guardianUserId: (row['guardian_user_id'] ?? '').toString(),
      primaryPatientId: (row['primary_patient_id'] ?? '').toString(),
      dependentUid: (row['dependent_uid'] ?? '').toString(),
      fullName: (row['full_name'] ?? '').toString(),
      relationship: (row['relationship'] ?? 'Child').toString(),
      dateOfBirth: (row['date_of_birth'] ?? '').toString(),
      ageYears: (row['age_years'] as num?)?.toInt() ?? 0,
      sex: (row['sex'] ?? 'Male').toString(),
      weightKg: (row['weight_kg'] as num?)?.toDouble() ?? 0.0,
      bloodType: (row['blood_type'] ?? '').toString(),
      allergies: (row['allergies'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      otherAllergiesNotes: (row['other_allergies_notes'] ?? '').toString(),
      conditions: (row['conditions'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      currentMedications: (row['current_medications'] ?? 'None').toString(),
      hasPriorRabiesVaccine: row['has_prior_rabies_vaccine'] == true,
      lastTetanusShot: (row['last_tetanus_shot'] ?? '').toString(),
      avatarColor: (row['avatar_color'] ?? '#0284C7').toString(),
    );
  }
}

/// Dynamic FAQ entry synced from `public.site_faqs`.
class SiteFaq {
  const SiteFaq({
    required this.id,
    required this.question,
    required this.answer,
  });

  final String id;
  final String question;
  final String answer;

  factory SiteFaq.fromJson(Map<String, dynamic> row) {
    return SiteFaq(
      id: (row['id'] ?? '').toString(),
      question: (row['question'] ?? '').toString(),
      answer: (row['answer'] ?? '').toString(),
    );
  }
}
