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

/// Clinician verification state for AI wound triage outputs.
enum TriageVerificationStatus {
  pendingVerification(
    label: 'Pending Verification',
    bgColor: VabcColors.navySoft,
    fgColor: VabcColors.navy,
  ),
  providerVerified(
    label: 'Provider Verified',
    bgColor: VabcColors.mintSoft,
    fgColor: VabcColors.mintInk,
  ),
  overriddenByProvider(
    label: 'Overridden by Provider',
    bgColor: VabcColors.ceruleanSoft,
    fgColor: VabcColors.ceruleanHover,
  );

  const TriageVerificationStatus({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;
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

/// Five onboarding guide checkpoints shown in the bottom-right app guide.
enum OnboardingStep {
  viewQrPass(
    title: 'View Digital QR Pass',
    subtitle: 'Open QR Pass to see your < 3s check-in code & encoded medical summary.',
    actionLabel: 'Open QR Pass',
  ),
  tryWoundCheck(
    title: 'Try Wound Check / Cat I Screening',
    subtitle: 'Use the center scan button for Category I questions or wound preview.',
    actionLabel: 'Open Scanner',
  ),
  findNearMe(
    title: 'Explore Victorio Near Me',
    subtitle: 'Find the nearest active Victorio ABC clinic by Bulacan location.',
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
  });

  final String patientUid;
  final String fullName;
  final String phone;
  final String email;
  final String barangay;
  final String municipality;
  final String homeBranchCode;
  final String homeBranchName;

  PatientProfile copyWith({
    String? fullName,
    String? phone,
    String? email,
    String? barangay,
    String? municipality,
    String? homeBranchCode,
    String? homeBranchName,
  }) {
    return PatientProfile(
      patientUid: patientUid,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      barangay: barangay ?? this.barangay,
      municipality: municipality ?? this.municipality,
      homeBranchCode: homeBranchCode ?? this.homeBranchCode,
      homeBranchName: homeBranchName ?? this.homeBranchName,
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
}

/// Victorio ABC clinic branch record.
class ClinicBranch {
  const ClinicBranch({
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
  });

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

  bool get isBookable => status == BranchStatus.active;

  String get displayName =>
      area.toLowerCase() == name.toLowerCase() ? name : '$name ($area)';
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
  });

  final int doseNumber;
  final String dayLabel;
  final String scheduledDateLabel;
  final PepDoseStatus status;
  final String branchCode;
  final String branchName;
  final String? administeredBy;
  final List<String> channels;
}

/// Pre-visit AI wound triage assessment (UI mock / edge-ready structure).
class WoundTriageRecord {
  const WoundTriageRecord({
    required this.id,
    required this.createdLabel,
    required this.biteSite,
    required this.animalType,
    required this.aiCategory,
    required this.confidencePercent,
    required this.executionMode,
    required this.status,
    this.verifiedCategory,
    this.verifiedBy,
    this.attachedToQr = false,
    this.exposureSummary,
  });

  final String id;
  final String createdLabel;
  final String biteSite;
  final String animalType;
  final DohCategory aiCategory;
  final int confidencePercent;
  final String executionMode;
  final TriageVerificationStatus status;
  final DohCategory? verifiedCategory;
  final String? verifiedBy;
  final bool attachedToQr;
  final String? exposureSummary;

  WoundTriageRecord copyWith({
    TriageVerificationStatus? status,
    DohCategory? verifiedCategory,
    String? verifiedBy,
    bool? attachedToQr,
    String? exposureSummary,
  }) {
    return WoundTriageRecord(
      id: id,
      createdLabel: createdLabel,
      biteSite: biteSite,
      animalType: animalType,
      aiCategory: aiCategory,
      confidencePercent: confidencePercent,
      executionMode: executionMode,
      status: status ?? this.status,
      verifiedCategory: verifiedCategory ?? this.verifiedCategory,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      attachedToQr: attachedToQr ?? this.attachedToQr,
      exposureSummary: exposureSummary ?? this.exposureSummary,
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
    required this.hasAttachedTriage,
  });

  final String id;
  final String branchCode;
  final String branchName;
  final String visitType;
  final String dateLabel;
  final String timeSlot;
  final String status;
  final bool hasAttachedTriage;

  ClinicAppointment copyWith({String? status, bool? hasAttachedTriage}) {
    return ClinicAppointment(
      id: id,
      branchCode: branchCode,
      branchName: branchName,
      visitType: visitType,
      dateLabel: dateLabel,
      timeSlot: timeSlot,
      status: status ?? this.status,
      hasAttachedTriage: hasAttachedTriage ?? this.hasAttachedTriage,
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
