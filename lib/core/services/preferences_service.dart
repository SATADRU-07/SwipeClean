import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in main()');
});

class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingCompletedKey = 'onboarding_completed';
  static const _hasEnteredAppKey = 'has_entered_app';
  static const _permissionExplanationCompletedKey = 'permission_explanation_completed';
  static const _lastKnownPermissionStateKey = 'last_known_permission_state';
  static const _excludedAlbumsKey = 'excluded_album_ids';
  static const _lastSortOptionKey = 'last_sort_option';
  static const _themeModeKey = 'theme_mode';
  static const _hapticsEnabledKey = 'haptics_enabled';
  static const _swipeSensitivityKey = 'swipe_sensitivity';

  bool get isOnboardingCompleted => _prefs.getBool(_onboardingCompletedKey) ?? false;
  Future<void> setOnboardingCompleted(bool value) =>
      _prefs.setBool(_onboardingCompletedKey, value);

  bool get hasEnteredApp => _prefs.getBool(_hasEnteredAppKey) ?? false;
  Future<void> setHasEnteredApp(bool value) => _prefs.setBool(_hasEnteredAppKey, value);

  bool get isPermissionExplanationCompleted =>
      _prefs.getBool(_permissionExplanationCompletedKey) ?? false;
  Future<void> setPermissionExplanationCompleted(bool value) =>
      _prefs.setBool(_permissionExplanationCompletedKey, value);

  String get lastKnownPermissionState =>
      _prefs.getString(_lastKnownPermissionStateKey) ?? 'notDetermined';
  Future<void> setLastKnownPermissionState(String value) =>
      _prefs.setString(_lastKnownPermissionStateKey, value);

  Set<String> get excludedAlbumIds =>
      (_prefs.getStringList(_excludedAlbumsKey) ?? const []).toSet();
  Future<void> setExcludedAlbumIds(Set<String> ids) =>
      _prefs.setStringList(_excludedAlbumsKey, ids.toList());

  String get lastSortOption =>
      _prefs.getString(_lastSortOptionKey) ?? 'newest';
  Future<void> setLastSortOption(String value) =>
      _prefs.setString(_lastSortOptionKey, value);

  String get themeMode => _prefs.getString(_themeModeKey) ?? 'system';
  Future<void> setThemeMode(String value) =>
      _prefs.setString(_themeModeKey, value);

  bool get hapticsEnabled => _prefs.getBool(_hapticsEnabledKey) ?? true;
  Future<void> setHapticsEnabled(bool value) =>
      _prefs.setBool(_hapticsEnabledKey, value);

  String get swipeSensitivity =>
      _prefs.getString(_swipeSensitivityKey) ?? 'medium';
  Future<void> setSwipeSensitivity(String value) =>
      _prefs.setString(_swipeSensitivityKey, value);
}

final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  return PreferencesService(ref.watch(sharedPreferencesProvider));
});
