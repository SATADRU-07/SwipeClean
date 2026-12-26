import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../services/preferences_service.dart';

enum MediaAccessStatus {
  full,
  limited,
  denied,
  restricted,
  notDetermined,
}

extension MediaAccessStatusX on MediaAccessStatus {
  bool get hasAnyAccess => this == MediaAccessStatus.full || this == MediaAccessStatus.limited;
}

class MediaPermissionService {
  MediaPermissionService(this._prefs);

  final PreferencesService _prefs;

  static const _requestOption = PermissionRequestOption(
    androidPermission: AndroidPermission(
      type: RequestType.common,
      mediaLocation: false,
    ),
  );

  Future<MediaAccessStatus> checkPermissionStatus() async {
    final state = await PhotoManager.getPermissionState(requestOption: _requestOption);
    final mapped = _mapState(state);
    await _prefs.setLastKnownPermissionState(mapped.name);
    return mapped;
  }

  Future<MediaAccessStatus> requestPermission() async {
    final state = await PhotoManager.requestPermissionExtend(requestOption: _requestOption);
    final mapped = _mapState(state);
    await _prefs.setLastKnownPermissionState(mapped.name);
    return mapped;
  }

  Future<void> openAppSettings() async {
    await PhotoManager.openSetting();
  }

  MediaAccessStatus _mapState(PermissionState state) {
    return switch (state) {
      PermissionState.authorized => MediaAccessStatus.full,
      PermissionState.limited => MediaAccessStatus.limited,
      PermissionState.denied => MediaAccessStatus.denied,
      PermissionState.restricted => MediaAccessStatus.restricted,
      PermissionState.notDetermined => MediaAccessStatus.notDetermined,
    };
  }
}

final mediaPermissionServiceProvider = Provider<MediaPermissionService>((ref) {
  return MediaPermissionService(ref.watch(preferencesServiceProvider));
});

final mediaAccessStatusProvider = StateProvider<MediaAccessStatus>((ref) {
  return MediaAccessStatus.notDetermined;
});
