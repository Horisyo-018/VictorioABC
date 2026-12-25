import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_strings.dart';
import '../config/models.dart';
import 'app_logger.dart';

/// Encrypted key-value storage abstraction for PHI and security preferences.
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Production secure store backed by Android Keystore (AES-GCM) / iOS Keychain.
class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SecureKeyValueStore.read');
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SecureKeyValueStore.write');
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'SecureKeyValueStore.delete');
    }
  }
}

/// In-memory secure key-value store for unit and widget tests.
class MemorySecureKeyValueStore implements SecureKeyValueStore {
  MemorySecureKeyValueStore([Map<String, String>? seed])
      : _data = <String, String>{...?seed};

  final Map<String, String> _data;

  Map<String, String> get snapshot => Map<String, String>.unmodifiable(_data);

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

/// Persistent local cache backed by SharedPreferences (non-PHI prefs) and
/// encrypted SecureKeyValueStore (patient profile, medical info, biometric lock).
class LocalCacheService {
  LocalCacheService(
    this._prefs, {
    SecureKeyValueStore? secureStore,
    Map<String, String>? initialSecureValues,
  })  : _secureStore = secureStore ?? MemorySecureKeyValueStore(),
        _secureCache = <String, String>{...?initialSecureValues};

  final SharedPreferences _prefs;
  final SecureKeyValueStore _secureStore;
  final Map<String, String> _secureCache;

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

  static const List<String> _secureKeys = <String>[
    _kPatientJson,
    _kMedicalJson,
    _kBiometricLock,
  ];

  static Future<LocalCacheService?> createSafe({
    SharedPreferences? prefs,
    SecureKeyValueStore? secureStore,
  }) async {
    try {
      final sp = prefs ?? await SharedPreferences.getInstance();
      final service = LocalCacheService(
        sp,
        secureStore: secureStore ?? FlutterSecureKeyValueStore(),
      );
      await service.hydrateSecureStorage();
      return service;
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'LocalCacheService.createSafe');
      return null;
    }
  }

  /// Loads encrypted PHI keys into memory and migrates any legacy plaintext
  /// entries from SharedPreferences into encrypted storage, removing the plaintext.
  Future<void> hydrateSecureStorage() async {
    for (final key in _secureKeys) {
      var secureVal = await _secureStore.read(key);
      if (_prefs.containsKey(key)) {
        final legacyObj = _prefs.get(key);
        final legacyVal = legacyObj?.toString();
        if ((secureVal == null || secureVal.isEmpty) &&
            legacyVal != null &&
            legacyVal.isNotEmpty) {
          secureVal = legacyVal;
          await _secureStore.write(key, legacyVal);
        }
        await _prefs.remove(key);
      }
      if (secureVal != null && secureVal.isNotEmpty) {
        _secureCache[key] = secureVal;
      }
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

  bool? readBiometricLock() {
    final raw = _secureCache[_kBiometricLock];
    if (raw == 'true') return true;
    if (raw == 'false') return false;
    return null;
  }

  Future<void> saveBiometricLock(bool value) {
    final encoded = value.toString();
    _secureCache[_kBiometricLock] = encoded;
    return _secureStore.write(_kBiometricLock, encoded);
  }

  List<ClinicBranch>? readBranches() {
    final raw = _prefs.getString(_kBranchesJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ClinicBranch.fromSupabase)
          .toList();
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'LocalCacheService.readBranches');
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
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'LocalCacheService.readSiteSettings');
      return null;
    }
  }

  Future<void> saveSiteSettings(SiteSettings settings) =>
      _prefs.setString(_kSiteSettingsJson, jsonEncode(settings.toJson()));

  PatientProfile? readPatient() {
    final raw = _secureCache[_kPatientJson];
    if (raw == null || raw.isEmpty) return null;
    try {
      return PatientProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'LocalCacheService.readPatient');
      return null;
    }
  }

  Future<void> savePatient(PatientProfile profile) {
    final encoded = jsonEncode(profile.toJson());
    _secureCache[_kPatientJson] = encoded;
    return _secureStore.write(_kPatientJson, encoded);
  }

  PatientMedicalInfo? readMedicalInfo() {
    final raw = _secureCache[_kMedicalJson];
    if (raw == null || raw.isEmpty) return null;
    try {
      return PatientMedicalInfo.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'LocalCacheService.readMedicalInfo');
      return null;
    }
  }

  Future<void> saveMedicalInfo(PatientMedicalInfo info) {
    final encoded = jsonEncode(info.toJson());
    _secureCache[_kMedicalJson] = encoded;
    return _secureStore.write(_kMedicalJson, encoded);
  }

  Future<void> clearNonAuthCache() async {
    await _prefs.remove(_kBranchesJson);
    await _prefs.remove(_kSiteSettingsJson);
  }

  Future<void> clearPatientData() async {
    for (final key in _secureKeys) {
      _secureCache.remove(key);
    }
    for (final key in _secureKeys) {
      await _secureStore.delete(key);
      if (_prefs.containsKey(key)) {
        await _prefs.remove(key);
      }
    }
  }
}
