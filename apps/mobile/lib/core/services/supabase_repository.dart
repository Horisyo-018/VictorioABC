import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/models.dart';
import 'app_logger.dart';

/// Auth result carrying either the authenticated user ID or an error message.
class AuthOperationResult {
  const AuthOperationResult({this.userId, this.errorMessage});

  final String? userId;
  final String? errorMessage;

  bool get ok => userId != null && errorMessage == null;
}

/// Thrown when a clinic staff account attempts to sign in to the patient app.
class StaffAccountBlockedException implements Exception {
  const StaffAccountBlockedException([
    this.message =
        'This account is registered for Clinic Staff. Please use the Victorio ABC Staff Web Portal.',
  ]);

  final String message;

  @override
  String toString() => 'StaffAccountBlockedException: $message';
}

/// Hydrated patient state fetched from Supabase tables.
class PatientCloudBundle {
  const PatientCloudBundle({
    this.profile,
    this.medicalInfo,
    this.patientRowId,
    this.appointments,
    this.pepDoses,
    this.notifications,
    this.dependents,
    this.pepRemindersEnabled,
    this.reminderLeadTime,
    this.marketingOptIn,
    this.schemaReady = true,
  });

  final PatientProfile? profile;
  final PatientMedicalInfo? medicalInfo;
  final String? patientRowId;
  final List<ClinicAppointment>? appointments;
  final List<PepDose>? pepDoses;
  final List<AppNotification>? notifications;
  final List<FamilyDependent>? dependents;
  final bool? pepRemindersEnabled;
  final String? reminderLeadTime;
  final bool? marketingOptIn;
  final bool schemaReady;
}

/// Supabase data access layer shared with Victorio ABC Web & Clinical Operations.
class SupabaseRepository {
  SupabaseRepository(this._client);

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  static const String _oauthRedirectUri = 'io.supabase.victorioabc://login-callback';
  static const Set<String> _staffRoles = <String>{
    'admin',
    'doctor',
    'nurse',
    'franchise',
  };

  /// Pure role-resolution helper; never trusts `userMetadata['role']`.
  static bool isAllowedPatientRoleValues({
    String? appMetadataRole,
    String? profileRole,
  }) {
    final appRole = appMetadataRole?.trim().toLowerCase();
    if (appRole != null &&
        appRole.isNotEmpty &&
        (_staffRoles.contains(appRole) || appRole != 'patient')) {
      return false;
    }

    final dbRole = profileRole?.trim().toLowerCase();
    if (dbRole != null &&
        dbRole.isNotEmpty &&
        (_staffRoles.contains(dbRole) || dbRole != 'patient')) {
      return false;
    }

    return true;
  }

  /// Checks `user.appMetadata['role']` and `public.profiles.role` to ensure
  /// clinic staff (`admin`, `doctor`, `nurse`, `franchise`) cannot use the
  /// patient mobile app. Never trusts `user.userMetadata['role']`.
  Future<bool> isPatientRole(User user) async {
    final appRole = user.appMetadata['role']?.toString();
    if (!isAllowedPatientRoleValues(appMetadataRole: appRole)) {
      return false;
    }

    try {
      final profileRow = await _client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();
      final profileRole = profileRow?['role']?.toString();
      return isAllowedPatientRoleValues(
        appMetadataRole: appRole,
        profileRole: profileRole,
      );
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.isPatientRole',
      );
      return true;
    }
  }

  Future<bool> signInWithGoogle() async {
    try {
      return await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : _oauthRedirectUri,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SupabaseRepository.signInWithGoogle');
      return false;
    }
  }

  Future<bool> signInWithApple() async {
    try {
      return await _client.auth.signInWithOAuth(
        OAuthProvider.apple,
        redirectTo: kIsWeb ? null : _oauthRedirectUri,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SupabaseRepository.signInWithApple');
      return false;
    }
  }

  /// Public read from `public.branches` synced with Admin CMS.
  Future<List<ClinicBranch>?> fetchActiveBranches() async {
    try {
      final rows = await _client
          .from('branches')
          .select()
          .eq('is_active', true)
          .order('display_order', ascending: true);
      final list = (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(ClinicBranch.fromSupabase)
          .toList();
      return list.isEmpty ? null : list;
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SupabaseRepository.fetchActiveBranches');
      return null;
    }
  }

  /// Public read from `public.site_settings` (`announcement_banner`, hotline, flags).
  Future<SiteSettings?> fetchSiteSettings() async {
    try {
      final row = await _client
          .from('site_settings')
          .select()
          .eq('id', 'default')
          .maybeSingle();
      if (row == null) return null;
      return SiteSettings.fromJson(row);
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SupabaseRepository.fetchSiteSettings');
      return null;
    }
  }

  /// Public read from `public.site_faqs` when Admin enables `show_faq`.
  Future<List<SiteFaq>?> fetchSiteFaqs() async {
    try {
      final rows = await _client
          .from('site_faqs')
          .select('id, question, answer')
          .eq('is_active', true)
          .order('display_order', ascending: true);
      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(SiteFaq.fromJson)
          .toList();
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SupabaseRepository.fetchSiteFaqs');
      return null;
    }
  }

  Future<AuthOperationResult> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = res.user;
      if (user == null) {
        return const AuthOperationResult(
          errorMessage: 'Unable to sign in. Please check your credentials.',
        );
      }

      // Enforce patient-only access on patient mobile app
      final isPatient = await isPatientRole(user);
      if (!isPatient) {
        await _client.auth.signOut();
        return const AuthOperationResult(
          errorMessage:
              'This account is registered for Clinic Staff. Please use the Victorio ABC Staff Web Portal.',
        );
      }

      return AuthOperationResult(userId: user.id);
    } on AuthException catch (e) {
      return AuthOperationResult(errorMessage: e.message);
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.signInWithPassword',
      );
      return const AuthOperationResult(
        errorMessage: 'Unable to reach Victorio ABC server. Use Preview mode offline.',
      );
    }
  }

  Future<AuthOperationResult> signUpPatient({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String municipality,
    required ClinicBranch homeBranch,
    required String patientUid,
    required String policyVersion,
    required bool marketingOptIn,
  }) async {
    try {
      final res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: <String, dynamic>{
          'full_name': fullName.trim(),
          'role': 'patient',
          'branch_id': homeBranch.id,
        },
      );
      final user = res.user;
      if (user == null) {
        return const AuthOperationResult(
          errorMessage: 'Account creation did not return a user session.',
        );
      }

      if (res.session == null) {
        return const AuthOperationResult(
          errorMessage:
              'Account created! Please confirm your email link, then Sign In.',
        );
      }

      try {
        await _client.from('profiles').upsert(<String, dynamic>{
          'id': user.id,
          'email': email.trim(),
          'full_name': fullName.trim(),
          'role': 'patient',
          'branch_id': homeBranch.id,
          'is_active': true,
        });
      } catch (error, stack) {
        AppLogger.capture(
          error,
          stack,
          tag: 'SupabaseRepository.signUpPatient.profilesUpsert',
        );
      }

      try {
        await _client.from('patients').upsert(
          <String, dynamic>{
            'user_id': user.id,
            'patient_uid': patientUid,
            'branch_id': homeBranch.id,
            'full_name': fullName.trim(),
            'phone': phone.trim(),
            'email': email.trim(),
            'municipality': municipality.trim(),
            'consent_version': policyVersion,
            'consent_accepted_at': DateTime.now().toUtc().toIso8601String(),
            'marketing_opt_in': marketingOptIn,
          },
          onConflict: 'user_id',
        );
      } catch (error, stack) {
        AppLogger.capture(
          error,
          stack,
          tag: 'SupabaseRepository.signUpPatient.patientsUpsert',
        );
      }

      return AuthOperationResult(userId: user.id);
    } on AuthException catch (e) {
      return AuthOperationResult(errorMessage: e.message);
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SupabaseRepository.signUpPatient');
      return const AuthOperationResult(
        errorMessage: 'Could not register online. Try Preview mode offline.',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SupabaseRepository.signOut');
    }
  }

  Future<PatientCloudBundle> loadPatientBundle({
    required String userId,
    required List<ClinicBranch> branches,
  }) async {
    final current = _client.auth.currentUser;
    if (current != null && current.id == userId) {
      final isPatient = await isPatientRole(current);
      if (!isPatient) {
        await _client.auth.signOut();
        throw const StaffAccountBlockedException();
      }
    }

    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _safeSelectSingle('profiles', 'id', userId),
        _safeSelectSingle('patients', 'user_id', userId),
        _safeSelectList('appointments', 'user_id', userId),
        _safeSelectList('patient_notifications', 'user_id', userId),
      ]);

      final profileRow = results[0] as Map<String, dynamic>?;
      final patientRow = results[1] as Map<String, dynamic>?;
      final aptRows = results[2] as List<Map<String, dynamic>>?;
      final notifRows = results[3] as List<Map<String, dynamic>>?;

      final schemaReady =
          patientRow != null || aptRows != null || notifRows != null;

      ClinicBranch matchedBranch = branches.first;
      final branchId =
          (patientRow?['branch_id'] ?? profileRow?['branch_id'] ?? '').toString();
      for (final b in branches) {
        if (b.id == branchId || b.code == branchId) {
          matchedBranch = b;
          break;
        }
      }

      PatientProfile? loadedProfile;
      PatientMedicalInfo? loadedMedical;
      if (patientRow != null || profileRow != null) {
        final user = _client.auth.currentUser;
        loadedProfile = PatientProfile(
          patientUid:
              (patientRow?['patient_uid'] ?? 'VABC-${userId.substring(0, 8).toUpperCase()}')
                  .toString(),
          fullName: (patientRow?['full_name'] ??
                  profileRow?['full_name'] ??
                  user?.userMetadata?['full_name'] ??
                  'Victorio Patient')
              .toString(),
          phone: (patientRow?['phone'] ?? '').toString(),
          email: (patientRow?['email'] ??
                  profileRow?['email'] ??
                  user?.email ??
                  '')
              .toString(),
          barangay: (patientRow?['barangay'] ?? '').toString(),
          municipality: (patientRow?['municipality'] ??
                  matchedBranch.municipality)
              .toString(),
          homeBranchCode: matchedBranch.code,
          homeBranchName: matchedBranch.name,
          authProvider:
              (patientRow?['auth_provider'] ?? 'email').toString(),
          profileCompleted: patientRow?['profile_completed'] != false,
        );

        if (patientRow != null) {
          loadedMedical = PatientMedicalInfo(
            dateOfBirth: (patientRow['date_of_birth'] ?? '').toString(),
            ageYears: (patientRow['age_years'] as num?)?.toInt() ?? 28,
            sex: (patientRow['sex'] ?? 'Female').toString(),
            weightKg: (patientRow['weight_kg'] as num?)?.toDouble() ?? 56.0,
            bloodType: (patientRow['blood_type'] ?? 'O+').toString(),
            emergencyContactName:
                (patientRow['emergency_contact_name'] ?? '').toString(),
            emergencyContactPhone:
                (patientRow['emergency_contact_phone'] ?? '').toString(),
            allergies: (patientRow['allergies'] as List<dynamic>? ??
                    const <dynamic>[])
                .map((e) => e.toString())
                .toList(),
            otherAllergiesNotes:
                (patientRow['other_allergies_notes'] ?? '').toString(),
            hasPriorRabiesVaccine:
                patientRow['has_prior_rabies_vaccine'] == true,
            priorRabiesVaccineDetails:
                (patientRow['prior_rabies_vaccine_details'] ?? '').toString(),
            lastTetanusShot:
                (patientRow['last_tetanus_shot'] ?? '').toString(),
            currentMedications:
                (patientRow['current_medications'] ?? 'None').toString(),
            conditions: (patientRow['conditions'] as List<dynamic>? ??
                    const <dynamic>[])
                .map((e) => e.toString())
                .toList(),
          );
        }
      }

      List<ClinicAppointment>? appointments;
      if (aptRows != null) {
        appointments = aptRows
            .map(
              (r) => ClinicAppointment(
                id: (r['appointment_code'] ?? r['id']).toString(),
                branchCode: (r['branch_code'] ?? '').toString(),
                branchName: (r['branch_name'] ?? '').toString(),
                visitType: (r['visit_type'] ?? '').toString(),
                dateLabel: (r['scheduled_date'] ?? '').toString(),
                timeSlot: (r['time_slot'] ?? '').toString(),
                status: (r['status'] ?? 'Booked').toString(),
                dependentName: (r['dependent_name'] ?? '').toString(),
                visitNote: (r['visit_note'] ?? '').toString(),
                scheduledDate: r['scheduled_for'] != null
                    ? DateTime.tryParse(r['scheduled_for'].toString())
                    : null,
                seatNo: (r['seat_no'] as num?)?.toInt(),
                pepSeriesId: r['pep_series_id']?.toString(),
                pepDayOffset: (r['pep_day_offset'] as num?)?.toInt(),
              ),
            )
            .toList();
      }

      List<AppNotification>? notifications;
      if (notifRows != null) {
        notifications = notifRows
            .map(
              (r) => AppNotification(
                id: r['id'].toString(),
                title: (r['title'] ?? '').toString(),
                body: (r['body'] ?? '').toString(),
                timestampLabel: 'Synced',
                channels: (r['channels'] as List<dynamic>? ??
                        const <dynamic>['Push'])
                    .map((e) => e.toString())
                    .toList(),
                isRead: r['is_read'] == true,
                isUrgent: r['is_urgent'] == true,
              ),
            )
            .toList();
      }

      List<PepDose>? pepDoses;
      final patientRowId = patientRow?['id']?.toString();
      if (patientRowId != null && patientRowId.isNotEmpty) {
        final caseRows = await _safeSelectList(
          'clinical_cases',
          'patient_id',
          patientRowId,
        );
        if (caseRows != null && caseRows.isNotEmpty) {
          final activeCase = caseRows.firstWhere(
            (c) => (c['status'] ?? '').toString().toLowerCase() == 'active',
            orElse: () => caseRows.first,
          );
          final caseId = activeCase['id']?.toString();
          if (caseId != null && caseId.isNotEmpty) {
            try {
              final doseRows = await _client
                  .from('pep_doses')
                  .select()
                  .eq('case_id', caseId)
                  .order('dose_day', ascending: true);
              final rawDoses = (doseRows as List<dynamic>)
                  .whereType<Map<String, dynamic>>()
                  .toList();
              if (rawDoses.isNotEmpty) {
                pepDoses = <PepDose>[
                  for (var i = 0; i < rawDoses.length; i++)
                    PepDose.fromSupabase(
                      rawDoses[i],
                      branches: branches,
                      fallbackDoseNumber: i + 1,
                    ),
                ];
              }
            } catch (error, stack) {
              AppLogger.capture(
                error,
                stack,
                tag: 'SupabaseRepository.loadPatientBundle.pepDoses',
              );
            }
          }
        }
      }

      final dependents = await fetchDependents(userId);

      return PatientCloudBundle(
        profile: loadedProfile,
        medicalInfo: loadedMedical,
        patientRowId: patientRowId,
        appointments: appointments,
        pepDoses: pepDoses,
        notifications: notifications,
        dependents: dependents,
        pepRemindersEnabled: patientRow?['pep_reminders_enabled'] as bool?,
        reminderLeadTime: patientRow?['reminder_lead_time']?.toString(),
        marketingOptIn: patientRow?['marketing_opt_in'] as bool?,
        schemaReady: schemaReady,
      );
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.loadPatientBundle',
      );
      return const PatientCloudBundle(schemaReady: false);
    }
  }

  Future<Map<String, dynamic>?> _safeSelectSingle(
    String table,
    String column,
    String value,
  ) async {
    try {
      return await _client.from(table).select().eq(column, value).maybeSingle();
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository._safeSelectSingle.$table',
      );
      return null;
    }
  }

  Future<List<Map<String, dynamic>>?> _safeSelectList(
    String table,
    String column,
    String value,
  ) async {
    try {
      final rows = await _client
          .from(table)
          .select()
          .eq(column, value)
          .order('created_at', ascending: false);
      return (rows as List<dynamic>).whereType<Map<String, dynamic>>().toList();
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository._safeSelectList.$table',
      );
      return null;
    }
  }

  Future<bool> upsertPatientProfileAndMedical({
    required String userId,
    required PatientProfile profile,
    required PatientMedicalInfo medical,
    required String branchId,
  }) async {
    try {
      await _client.from('patients').upsert(
        <String, dynamic>{
          'user_id': userId,
          'patient_uid': profile.patientUid,
          'branch_id': branchId,
          'full_name': profile.fullName,
          'phone': profile.phone,
          'email': profile.email,
          'barangay': profile.barangay,
          'municipality': profile.municipality,
          'date_of_birth': medical.dateOfBirth,
          'age_years': medical.ageYears,
          'sex': medical.sex,
          'weight_kg': medical.weightKg,
          'blood_type': medical.bloodType,
          'emergency_contact_name': medical.emergencyContactName,
          'emergency_contact_phone': medical.emergencyContactPhone,
          'allergies': medical.allergies,
          'other_allergies_notes': medical.otherAllergiesNotes,
          'has_prior_rabies_vaccine': medical.hasPriorRabiesVaccine,
          'prior_rabies_vaccine_details': medical.priorRabiesVaccineDetails,
          'last_tetanus_shot': medical.lastTetanusShot,
          'current_medications': medical.currentMedications,
          'conditions': medical.conditions,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'user_id',
      );
      return true;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.upsertPatientProfileAndMedical',
      );
      return false;
    }
  }

  Future<bool> updatePreferredBranch({
    required String userId,
    required String branchId,
  }) async {
    try {
      await _client
          .from('patients')
          .update(<String, dynamic>{'branch_id': branchId})
          .eq('user_id', userId);
      return true;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.updatePreferredBranch',
      );
      return false;
    }
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Queries `public.get_branch_slot_availability` for live multi-seat capacity.
  Future<List<SlotAvailability>?> fetchBranchSlotAvailability({
    required String branchId,
    required DateTime date,
  }) async {
    try {
      final rows = await _client.rpc(
        'get_branch_slot_availability',
        params: <String, dynamic>{
          'p_branch_id': branchId,
          'p_date': _formatIsoDate(date),
        },
      );
      if (rows is! List<dynamic>) return null;
      return rows
          .whereType<Map<String, dynamic>>()
          .map(SlotAvailability.fromRpcJson)
          .toList();
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.fetchBranchSlotAvailability',
      );
      return null;
    }
  }

  /// Calls atomic `public.book_clinic_slot` RPC. Fails closed on error.
  Future<bool> bookClinicSlotRpc({
    required String userId,
    required ClinicAppointment appointment,
    required String branchId,
    required DateTime scheduledDate,
    required DateTime startsAt,
    required DateTime endsAt,
    String? patientRowId,
    String? dependentId,
    bool autoSchedulePepFollowUps = false,
  }) async {
    try {
      final res = await _client.rpc(
        'book_clinic_slot',
        params: <String, dynamic>{
          'p_branch_id': branchId,
          'p_visit_type': appointment.visitType,
          'p_date': _formatIsoDate(scheduledDate),
          'p_slot_label': appointment.timeSlot,
          'p_starts_at': startsAt.toUtc().toIso8601String(),
          'p_ends_at': endsAt.toUtc().toIso8601String(),
          'p_dependent_name': appointment.dependentName,
          if (dependentId != null && dependentId.isNotEmpty)
            'p_dependent_id': dependentId,
          'p_visit_note': appointment.visitNote,
          'p_auto_schedule_pep': autoSchedulePepFollowUps,
        },
      );
      if (res is Map<String, dynamic>) {
        return res['ok'] != false;
      }
      return true;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.bookClinicSlotRpc',
      );
      return false;
    }
  }

  Future<bool> insertAppointment({
    required String userId,
    required ClinicAppointment appointment,
    required String branchId,
    String? patientRowId,
  }) async {
    try {
      await _client.from('appointments').insert(<String, dynamic>{
        'appointment_code': appointment.id,
        'user_id': userId,
        'patient_id': ?patientRowId,
        'branch_id': branchId,
        'branch_code': appointment.branchCode,
        'branch_name': appointment.branchName,
        'visit_type': appointment.visitType,
        'scheduled_date': appointment.dateLabel,
        'time_slot': appointment.timeSlot,
        'dependent_name': appointment.dependentName,
        'visit_note': appointment.visitNote,
        'status': appointment.status,
      });
      return true;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.insertAppointment',
      );
      return false;
    }
  }

  Future<bool> cancelAppointment({
    required String userId,
    required String appointmentCode,
  }) async {
    try {
      await _client
          .from('appointments')
          .update(<String, dynamic>{'status': 'Cancelled'})
          .eq('user_id', userId)
          .eq('appointment_code', appointmentCode);
      return true;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.cancelAppointment',
      );
      return false;
    }
  }

  Future<bool> markAllNotificationsRead(String userId) async {
    try {
      await _client
          .from('patient_notifications')
          .update(<String, dynamic>{'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
      return true;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.markAllNotificationsRead',
      );
      return false;
    }
  }

  Future<bool> upsertDeviceToken({
    required String userId,
    required String token,
    required String platform,
    String? patientRowId,
    String deviceLabel = '',
  }) async {
    try {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      await _client.from('device_tokens').upsert(
        <String, dynamic>{
          'user_id': userId,
          'patient_id': ?patientRowId,
          'token': token,
          'platform': platform,
          'device_label': deviceLabel,
          'is_active': true,
          'last_seen_at': nowIso,
          'updated_at': nowIso,
        },
        onConflict: 'user_id,token',
      );
      return true;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.upsertDeviceToken',
      );
      return false;
    }
  }

  Future<bool> deactivateDeviceToken({
    required String userId,
    required String token,
  }) async {
    try {
      await _client
          .from('device_tokens')
          .update(<String, dynamic>{
            'is_active': false,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('user_id', userId)
          .eq('token', token);
      return true;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.deactivateDeviceToken',
      );
      return false;
    }
  }

  Future<bool> updateReminderPreferences({
    required String userId,
    bool? pepRemindersEnabled,
    String? reminderLeadTime,
    bool? marketingOptIn,
    String? preferredLanguage,
  }) async {
    final payload = <String, dynamic>{
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'pep_reminders_enabled': ?pepRemindersEnabled,
      'reminder_lead_time': ?reminderLeadTime,
      'marketing_opt_in': ?marketingOptIn,
      'preferred_language': ?preferredLanguage,
    };
    if (payload.length <= 1) return true;
    try {
      await _client.from('patients').update(payload).eq('user_id', userId);
      return true;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.updateReminderPreferences',
      );
      return false;
    }
  }

  Future<({bool ok, String? errorMessage})> deletePatientAccount() async {
    try {
      final res = await _client.rpc('delete_my_patient_account');
      if (res is Map<String, dynamic> && res['ok'] == true) {
        await signOut();
        return (ok: true, errorMessage: null);
      }
      final err = res is Map<String, dynamic> ? res['error']?.toString() : null;
      return (
        ok: false,
        errorMessage: err ?? 'Unable to delete account right now.',
      );
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.deletePatientAccount',
      );
      return (
        ok: false,
        errorMessage: 'Unable to delete account right now. Please try again.',
      );
    }
  }

  RealtimeChannel? subscribeToPatientRealtime({
    required String userId,
    required void Function(AppNotification) onNotificationInsert,
    required void Function(AppNotification) onNotificationUpdate,
    required void Function() onAppointmentsChanged,
  }) {
    try {
      final channel = _client.channel('patient-sync-$userId');
      channel
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'patient_notifications',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (payload) {
              onNotificationInsert(_notificationFromRow(payload.newRecord));
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'patient_notifications',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (payload) {
              onNotificationUpdate(_notificationFromRow(payload.newRecord));
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'appointments',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) => onAppointmentsChanged(),
          )
          .subscribe();
      return channel;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.subscribeToPatientRealtime',
      );
      return null;
    }
  }

  Future<void> unsubscribeRealtime(RealtimeChannel channel) async {
    try {
      await _client.removeChannel(channel);
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.unsubscribeRealtime',
      );
    }
  }

  Future<List<FamilyDependent>?> fetchDependents(String guardianUserId) async {
    try {
      final rows = await _client
          .from('patient_dependents')
          .select()
          .eq('guardian_user_id', guardianUserId)
          .order('created_at', ascending: true);
      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(FamilyDependent.fromSupabase)
          .toList();
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SupabaseRepository.fetchDependents');
      return null;
    }
  }

  Future<FamilyDependent?> upsertDependent({
    required String guardianUserId,
    required FamilyDependent dependent,
    String? primaryPatientId,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (dependent.id.isNotEmpty && !dependent.id.startsWith('dep-'))
          'id': dependent.id,
        'guardian_user_id': guardianUserId,
        if (primaryPatientId != null && primaryPatientId.isNotEmpty)
          'primary_patient_id': primaryPatientId,
        'dependent_uid': dependent.dependentUid,
        'full_name': dependent.fullName,
        'relationship': dependent.relationship,
        'date_of_birth': dependent.dateOfBirth,
        'age_years': dependent.ageYears,
        'sex': dependent.sex,
        'weight_kg': dependent.weightKg,
        'blood_type': dependent.bloodType,
        'allergies': dependent.allergies,
        'other_allergies_notes': dependent.otherAllergiesNotes,
        'conditions': dependent.conditions,
        'current_medications': dependent.currentMedications,
        'has_prior_rabies_vaccine': dependent.hasPriorRabiesVaccine,
        'last_tetanus_shot': dependent.lastTetanusShot,
        'avatar_color': dependent.avatarColor,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      final row = await _client
          .from('patient_dependents')
          .upsert(payload, onConflict: 'dependent_uid')
          .select()
          .single();
      return FamilyDependent.fromSupabase(row);
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SupabaseRepository.upsertDependent');
      return null;
    }
  }

  Future<bool> deleteDependent({
    required String guardianUserId,
    required String dependentId,
  }) async {
    try {
      await _client
          .from('patient_dependents')
          .delete()
          .eq('guardian_user_id', guardianUserId)
          .eq('id', dependentId);
      return true;
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SupabaseRepository.deleteDependent');
      return false;
    }
  }

  Future<bool> markPatientProfileCompleted({
    required String userId,
    required PatientProfile profile,
    required PatientMedicalInfo medical,
    required String branchId,
  }) async {
    try {
      await _client.from('patients').upsert(
        <String, dynamic>{
          'user_id': userId,
          'patient_uid': profile.patientUid,
          'branch_id': branchId,
          'full_name': profile.fullName,
          'phone': profile.phone,
          'email': profile.email,
          'barangay': profile.barangay,
          'municipality': profile.municipality,
          'date_of_birth': medical.dateOfBirth,
          'age_years': medical.ageYears,
          'sex': medical.sex,
          'weight_kg': medical.weightKg,
          'blood_type': medical.bloodType,
          'emergency_contact_name': medical.emergencyContactName,
          'emergency_contact_phone': medical.emergencyContactPhone,
          'allergies': medical.allergies,
          'other_allergies_notes': medical.otherAllergiesNotes,
          'has_prior_rabies_vaccine': medical.hasPriorRabiesVaccine,
          'prior_rabies_vaccine_details': medical.priorRabiesVaccineDetails,
          'last_tetanus_shot': medical.lastTetanusShot,
          'current_medications': medical.currentMedications,
          'conditions': medical.conditions,
          'auth_provider': profile.authProvider,
          'profile_completed': true,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'user_id',
      );
      return true;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'SupabaseRepository.markPatientProfileCompleted',
      );
      return false;
    }
  }

  AppNotification _notificationFromRow(Map<String, dynamic> r) {
    return AppNotification(
      id: (r['id'] ?? '').toString(),
      title: (r['title'] ?? '').toString(),
      body: (r['body'] ?? '').toString(),
      timestampLabel: 'Synced',
      channels: (r['channels'] as List<dynamic>? ?? const <dynamic>['Push'])
          .map((e) => e.toString())
          .toList(),
      isRead: r['is_read'] == true,
      isUrgent: r['is_urgent'] == true,
    );
  }
}
