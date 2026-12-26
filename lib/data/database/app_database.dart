import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

enum MediaReviewStatus {
  unreviewed,
  kept,
  queued,
  skipped,
}

class MediaReviewRecord {
  const MediaReviewRecord({
    required this.mediaId,
    required this.status,
    required this.isFavourite,
    required this.isVideo,
    required this.sizeBytes,
    required this.updatedAtMs,
  });

  final String mediaId;
  final MediaReviewStatus status;
  final bool isFavourite;
  final bool isVideo;
  final int sizeBytes;
  final int updatedAtMs;

  Map<String, Object?> toMap() => {
        'media_id': mediaId,
        'review_status': status.name,
        'is_favourite': isFavourite ? 1 : 0,
        'is_video': isVideo ? 1 : 0,
        'size_bytes': sizeBytes,
        'updated_at_ms': updatedAtMs,
      };

  factory MediaReviewRecord.fromMap(Map<String, Object?> map) {
    final statusName = (map['review_status'] as String?) ?? 'unreviewed';
    final status = MediaReviewStatus.values.firstWhere(
      (e) => e.name == statusName,
      orElse: () => MediaReviewStatus.unreviewed,
    );
    return MediaReviewRecord(
      mediaId: (map['media_id'] as String?) ?? '',
      status: status,
      isFavourite: (map['is_favourite'] as int?) == 1,
      isVideo: (map['is_video'] as int?) == 1,
      sizeBytes: (map['size_bytes'] as int?) ?? 0,
      updatedAtMs: (map['updated_at_ms'] as int?) ?? 0,
    );
  }
}

class CleaningSessionRecord {
  const CleaningSessionRecord({
    this.id,
    required this.sessionName,
    required this.timestampMs,
    required this.photosReviewed,
    required this.videosReviewed,
    required this.itemsKept,
    required this.itemsQueued,
    required this.bytesRecovered,
  });

  final int? id;
  final String sessionName;
  final int timestampMs;
  final int photosReviewed;
  final int videosReviewed;
  final int itemsKept;
  final int itemsQueued;
  final int bytesRecovered;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'session_name': sessionName,
        'timestamp_ms': timestampMs,
        'photos_reviewed': photosReviewed,
        'videos_reviewed': videosReviewed,
        'items_kept': itemsKept,
        'items_queued': itemsQueued,
        'bytes_recovered': bytesRecovered,
      };

  factory CleaningSessionRecord.fromMap(Map<String, Object?> map) {
    return CleaningSessionRecord(
      id: map['id'] as int?,
      sessionName: (map['session_name'] as String?) ?? 'Quick Clean',
      timestampMs: (map['timestamp_ms'] as int?) ?? 0,
      photosReviewed: (map['photos_reviewed'] as int?) ?? 0,
      videosReviewed: (map['videos_reviewed'] as int?) ?? 0,
      itemsKept: (map['items_kept'] as int?) ?? 0,
      itemsQueued: (map['items_queued'] as int?) ?? 0,
      bytesRecovered: (map['bytes_recovered'] as int?) ?? 0,
    );
  }
}

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static const String _dbName = 'swipeclean.db';
  static const int _dbVersion = 3;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    _database = await openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cleaning_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_name TEXT NOT NULL,
            timestamp_ms INTEGER NOT NULL,
            photos_reviewed INTEGER NOT NULL,
            videos_reviewed INTEGER NOT NULL,
            items_kept INTEGER NOT NULL,
            items_queued INTEGER NOT NULL,
            bytes_recovered INTEGER NOT NULL
          )
        ''');
        await _createMediaReviewsTable(db);
        await _createAnalysisTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createMediaReviewsTable(db);
        }
        if (oldVersion < 3) {
          await _createAnalysisTables(db);
        }
      },
    );
    return _database!;
  }

  Future<void> _createAnalysisTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS media_hashes (
        media_id TEXT PRIMARY KEY,
        sha256_hash TEXT NOT NULL,
        size_bytes INTEGER NOT NULL,
        modified_ms INTEGER NOT NULL,
        is_video INTEGER NOT NULL DEFAULT 0,
        file_name TEXT NOT NULL DEFAULT '',
        computed_at_ms INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS analysis_runs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp_ms INTEGER NOT NULL,
        files_scanned INTEGER NOT NULL,
        duplicate_groups INTEGER NOT NULL,
        duplicate_files INTEGER NOT NULL,
        redundant_bytes INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createMediaReviewsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS media_reviews (
        media_id TEXT PRIMARY KEY,
        review_status TEXT NOT NULL,
        is_favourite INTEGER NOT NULL DEFAULT 0,
        is_video INTEGER NOT NULL DEFAULT 0,
        size_bytes INTEGER NOT NULL DEFAULT 0,
        updated_at_ms INTEGER NOT NULL
      )
    ''');
  }

  Future<List<CleaningSessionRecord>> getHistory({int? limit}) async {
    final db = await database;
    final rows = await db.query(
      'cleaning_history',
      orderBy: 'timestamp_ms DESC',
      limit: limit,
    );
    return rows.map(CleaningSessionRecord.fromMap).toList();
  }

  Future<Map<String, MediaReviewRecord>> getAllReviews() async {
    final db = await database;
    final rows = await db.query('media_reviews');
    final map = <String, MediaReviewRecord>{};
    for (final row in rows) {
      final record = MediaReviewRecord.fromMap(row);
      map[record.mediaId] = record;
    }
    return map;
  }

  Future<void> upsertReview(MediaReviewRecord record) async {
    final db = await database;
    await db.insert(
      'media_reviews',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteReview(String mediaId) async {
    final db = await database;
    await db.delete(
      'media_reviews',
      where: 'media_id = ?',
      whereArgs: [mediaId],
    );
  }

  Future<List<MediaReviewRecord>> getQueuedForDeletion() async {
    final db = await database;
    final rows = await db.query(
      'media_reviews',
      where: 'review_status = ?',
      whereArgs: [MediaReviewStatus.queued.name],
      orderBy: 'updated_at_ms DESC',
    );
    return rows.map(MediaReviewRecord.fromMap).toList();
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) => AppDatabase.instance);

final recentActivityProvider = FutureProvider<List<CleaningSessionRecord>>((ref) {
  return ref.watch(appDatabaseProvider).getHistory(limit: 5);
});

final allHistoryProvider = FutureProvider<List<CleaningSessionRecord>>((ref) {
  return ref.watch(appDatabaseProvider).getHistory();
});

final deletionQueueProvider = FutureProvider<List<MediaReviewRecord>>((ref) {
  return ref.watch(appDatabaseProvider).getQueuedForDeletion();
});
