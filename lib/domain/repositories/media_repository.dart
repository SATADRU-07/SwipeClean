import '../entities/media_metadata.dart';

abstract class MediaRepository {
  Future<List<MediaMetadata>> fetchPhotos({int page = 0, int pageSize = 50});
  Future<List<MediaMetadata>> fetchVideos({int page = 0, int pageSize = 50});
  Future<bool> hasMediaPermission();
}
