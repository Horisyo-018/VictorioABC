import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_strings.dart';
import '../config/models.dart';

/// Persistent local cache backed by SharedPreferences for offline continuity.
class LocalCacheService {
  LocalCacheService(this._prefs);

  final SharedPreferences _prefs;

  static const String _kDarkMode = 'vabc_dark_mode';
  static const String _kLanguage = 'vabc_language';
  static const String _kOfflineMode = 'vabc_offline_mode';
  static const String _kHaptics = 'vabc_haptics';
  static const String _kReduceMotion = 'vabc_reduce_motion';
  static const String _kAutoBoostQr = 'vabc_auto_boost_qr';
  static const String _kReminderLead = 'vabc_reminder_lead';
  static const String _kPepRemindersEnabled = 'vabc_pep_reminders_enabled';
  static const String _kBiometricLock = 'vabc_biometric_lock';
  static const String _kBranchesJson = 'vabc_branches_cache';
  static const String _kSiteSettingsJson = 'vabc_site_settings_cache';
  static const String _kPatientJson = 'vabc_patient_cache';
  static const String _kMedicalJson = 'vabc_medical_cache';

  static Future<LocalCacheService?> createSafe() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return LocalCacheService(prefs);
    } catch (_) {
      return null;
    }
  }

  bool? readDarkMode() => _prefs.getBool(_kDarkMode);
  Future<void> saveDarkMode(bool value) => _prefs.setBool(_kDarkMode, value);

  AppLanguage? readLanguage() {
    final code = _prefs.getString(_kLanguage);
    if (code == null) return null;
    for (final lang in AppLanguage.values) {
      if (lang.name == code) return lang;
    }
    return null;
  }

  Future<void> saveLanguage(AppLanguage lang) =>
      _prefs.setString(_kLanguage, lang.name);

  bool? readOfflineMode() => _prefs.getBool(_kOfflineMode);
  Future<void> saveOfflineMode(bool value) =>
      _prefs.setBool(_kOfflineMode, value);

  bool? readHaptics() => _prefs.getBool(_kHaptics);
  Future<void> saveHaptics(bool value) => _prefs.setBool(_kHaptics, value);

  bool? readReduceMotion() => _prefs.getBool(_kReduceMotion);
  Future<void> saveReduceMotion(bool value) =>
      _prefs.setBool(_kReduceMotion, value);

  bool? readAutoBoostQr() => _prefs.getBool(_kAutoBoostQr);
  Future<void> saveAutoBoostQr(bool value) =>
      _prefs.setBool(_kAutoBoostQr, value);

  String? readReminderLead() => _prefs.getString(_kReminderLead);
  Future<void> saveReminderLead(String value) =>
      _prefs.setString(_kReminderLead, value);

  bool? readPepRemindersEnabled() => _prefs.getBool(_kPepRemindersEnabled);
  Future<void> savePepRemindersEnabled(bool value) =>
      _prefs.setBool(_kPepRemindersEnabled, value);

  bool? readBiometricLock() => _prefs.getBool(_kBiometricLock);
  Future<void> saveBiometricLock(bool value) =>
      _prefs.setBool(_kBiometricLock, value);

  List<ClinicBranch>? readBranches() {
    final raw = _prefs.getString(_kBranchesJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ClinicBranch.fromSupabase)
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveBranches(List<ClinicBranch> branches) {
    final encoded = jsonEncode(branches.map((b) => b.toJson()).toList());
    return _prefs.setString(_kBranchesJson, encoded);
  }

  SiteSettings? readSiteSettings() {
    final raw = _prefs.getString(_kSiteSettingsJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return SiteSettings.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSiteSettings(SiteSettings settings) =>
      _prefs.setString(_kSiteSettingsJson, jsonEncode(settings.toJson()));

  PatientProfile? readPatient() {
    final raw = _prefs.getString(_kPatientJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      return PatientProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> savePatient(PatientProfile profile) =>
      _prefs.setString(_kPatientJson, jsonEncode(profile.toJson()));

  PatientMedicalInfo? readMedicalInfo() {
    final raw = _prefs.getString(_kMedicalJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      return PatientMedicalInfo.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveMedicalInfo(PatientMedicalInfo info) =>
      _prefs.setString(_kMedicalJson, jsonEncode(info.toJson()));

  Future<void> clearPatientData() async {
    await _prefs.remove(_kPatientJson);
    await _prefs.remove(_kMedicalJson);
    await _prefs.remove(_kBiometricLock);
  }
}
