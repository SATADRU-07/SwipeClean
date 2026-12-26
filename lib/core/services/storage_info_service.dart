import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DeviceStorageInfo {
  const DeviceStorageInfo({
    required this.totalBytes,
    required this.freeBytes,
    required this.usedBytes,
  });

  final int totalBytes;
  final int freeBytes;
  final int usedBytes;

  double get usedRatio =>
      totalBytes <= 0 ? 0.0 : (usedBytes / totalBytes).clamp(0.0, 1.0);
  int get usedPercent => (usedRatio * 100).round();
}

class StorageInfoService {
  static const MethodChannel _channel =
      MethodChannel('com.swipeclean.app/storage');

  Future<DeviceStorageInfo?> getDeviceStorageInfo() async {
    try {
      final result =
          await _channel.invokeMapMethod<String, dynamic>('getDeviceStorageInfo');
      if (result == null) return null;
      return DeviceStorageInfo(
        totalBytes: (result['totalBytes'] as num?)?.toInt() ?? 0,
        freeBytes: (result['freeBytes'] as num?)?.toInt() ?? 0,
        usedBytes: (result['usedBytes'] as num?)?.toInt() ?? 0,
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

final storageInfoServiceProvider = Provider<StorageInfoService>((ref) {
  return StorageInfoService();
});

final deviceStorageInfoProvider = FutureProvider<DeviceStorageInfo?>((ref) {
  return ref.watch(storageInfoServiceProvider).getDeviceStorageInfo();
});
