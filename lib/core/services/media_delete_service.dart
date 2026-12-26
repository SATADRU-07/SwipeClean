import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../data/database/app_database.dart';

enum MediaDeleteResult {
  approved,
  cancelled,
  unsupported,
  empty,
  error,
}

class MediaDeleteResponse {
  const MediaDeleteResponse({
    required this.result,
    this.deletedIds = const [],
  });

  final MediaDeleteResult result;
  final List<String> deletedIds;
}

class MediaDeleteService {
  static const MethodChannel _channel =
      MethodChannel('com.swipeclean.app/media_delete');

  Future<MediaDeleteResponse> requestDelete(
    List<MediaReviewRecord> items,
  ) async {
    return _invoke('requestDelete', items);
  }

  Future<MediaDeleteResponse> requestTrash(
    List<MediaReviewRecord> items,
  ) async {
    return _invoke('requestTrash', items);
  }

  Future<MediaDeleteResponse> _invoke(
    String method,
    List<MediaReviewRecord> items,
  ) async {
    if (items.isEmpty) {
      return const MediaDeleteResponse(result: MediaDeleteResult.empty);
    }

    try {
      final payload = items
          .map((e) => {'id': e.mediaId, 'isVideo': e.isVideo})
          .toList();
      final result =
          await _channel.invokeMethod<String>(method, {'items': payload});

      if (result == 'approved') {
        return MediaDeleteResponse(
          result: MediaDeleteResult.approved,
          deletedIds: items.map((e) => e.mediaId).toList(),
        );
      }
      if (result == 'cancelled') {
        return const MediaDeleteResponse(result: MediaDeleteResult.cancelled);
      }
      if (result == 'unsupported') {
        // Fallback for Android 8–10 (API 26–29)
        final ids = items.map((e) => e.mediaId).toList();
        final deleted = await PhotoManager.editor.deleteWithIds(ids);
        if (deleted.isEmpty) {
          return const MediaDeleteResponse(result: MediaDeleteResult.cancelled);
        }
        return MediaDeleteResponse(
          result: MediaDeleteResult.approved,
          deletedIds: deleted,
        );
      }
      return const MediaDeleteResponse(result: MediaDeleteResult.error);
    } on PlatformException {
      return const MediaDeleteResponse(result: MediaDeleteResult.error);
    } catch (_) {
      return const MediaDeleteResponse(result: MediaDeleteResult.error);
    }
  }
}

final mediaDeleteServiceProvider = Provider<MediaDeleteService>((ref) {
  return MediaDeleteService();
});
