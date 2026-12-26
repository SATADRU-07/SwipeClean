enum MediaKind { photo, video }

enum CleaningState { none, kept, queuedForDeletion, favourite, skipped, reviewed }

class MediaMetadata {
  const MediaMetadata({
    required this.id,
    required this.fileName,
    required this.uriOrPath,
    required this.kind,
    required this.sizeBytes,
    required this.width,
    required this.height,
    required this.mimeType,
    required this.albumName,
    required this.createdAt,
    required this.modifiedAt,
    this.durationMs = 0,
    this.cleaningState = CleaningState.none,
  });

  final String id;
  final String fileName;
  final String uriOrPath;
  final MediaKind kind;
  final int sizeBytes;
  final int width;
  final int height;
  final String mimeType;
  final String albumName;
  final DateTime createdAt;
  final DateTime modifiedAt;
  final int durationMs;
  final CleaningState cleaningState;
}
