import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/permissions/media_permission_service.dart';
import '../../../data/database/app_database.dart';

class DuplicateGroup {
  const DuplicateGroup({
    required this.sha256Hash,
    required this.sizeBytes,
    required this.assets,
  });

  final String sha256Hash;
  final int sizeBytes;
  final List<AssetEntity> assets;

  int get redundantBytes =>
      assets.length > 1 ? sizeBytes * (assets.length - 1) : 0;
  bool get isVideoGroup =>
      assets.isNotEmpty && assets.first.type == AssetType.video;
}

class AnalysisRunRecord {
  const AnalysisRunRecord({
    this.id,
    required this.timestampMs,
    required this.filesScanned,
    required this.duplicateGroups,
    required this.duplicateFiles,
    required this.redundantBytes,
  });

  final int? id;
  final int timestampMs;
  final int filesScanned;
  final int duplicateGroups;
  final int duplicateFiles;
  final int redundantBytes;

  factory AnalysisRunRecord.fromMap(Map<String, Object?> map) {
    return AnalysisRunRecord(
      id: map['id'] as int?,
      timestampMs: (map['timestamp_ms'] as int?) ?? 0,
      filesScanned: (map['files_scanned'] as int?) ?? 0,
      duplicateGroups: (map['duplicate_groups'] as int?) ?? 0,
      duplicateFiles: (map['duplicate_files'] as int?) ?? 0,
      redundantBytes: (map['redundant_bytes'] as int?) ?? 0,
    );
  }
}

class DuplicateAnalysisState {
  const DuplicateAnalysisState({
    this.isRunning = false,
    this.progress = 0.0,
    this.statusMessage = 'Tap "Analyse Gallery" to scan for exact duplicates.',
    this.filesScanned = 0,
    this.groups = const [],
    this.history = const [],
    this.errorMessage,
  });

  final bool isRunning;
  final double progress;
  final String statusMessage;
  final int filesScanned;
  final List<DuplicateGroup> groups;
  final List<AnalysisRunRecord> history;
  final String? errorMessage;

  int get totalDuplicateFiles =>
      groups.fold<int>(0, (sum, g) => sum + g.assets.length);
  int get potentialRedundantBytes =>
      groups.fold<int>(0, (sum, g) => sum + g.redundantBytes);

  DuplicateAnalysisState copyWith({
    bool? isRunning,
    double? progress,
    String? statusMessage,
    int? filesScanned,
    List<DuplicateGroup>? groups,
    List<AnalysisRunRecord>? history,
    String? errorMessage,
  }) {
    return DuplicateAnalysisState(
      isRunning: isRunning ?? this.isRunning,
      progress: progress ?? this.progress,
      statusMessage: statusMessage ?? this.statusMessage,
      filesScanned: filesScanned ?? this.filesScanned,
      groups: groups ?? this.groups,
      history: history ?? this.history,
      errorMessage: errorMessage,
    );
  }
}

class DuplicateAnalysisController
    extends StateNotifier<DuplicateAnalysisState> {
  DuplicateAnalysisController(this._ref)
      : super(const DuplicateAnalysisState()) {
    loadHistory();
  }

  final Ref _ref;
  bool _cancelRequested = false;

  Future<void> loadHistory() async {
    final db = await _ref.read(appDatabaseProvider).database;
    final rows = await db.query(
      'analysis_runs',
      orderBy: 'timestamp_ms DESC',
      limit: 20,
    );
    state = state.copyWith(
      history: rows.map(AnalysisRunRecord.fromMap).toList(),
    );
  }

  void cancelAnalysis() {
    _cancelRequested = true;
  }

  Future<void> runExactDuplicateScan() async {
    if (state.isRunning) return;
    _cancelRequested = false;

    final access = _ref.read(mediaAccessStatusProvider);
    if (!access.hasAnyAccess) {
      state = state.copyWith(
        errorMessage: 'Grant media permission before running duplicate analysis.',
      );
      return;
    }

    state = state.copyWith(
      isRunning: true,
      progress: 0.05,
      statusMessage: 'Collecting accessible media metadata…',
      errorMessage: null,
    );

    try {
      final paths = await PhotoManager.getAssetPathList(
        type: RequestType.common,
        hasAll: true,
      );
      final assets = <AssetEntity>[];
      if (paths.isNotEmpty) {
        final target = paths.firstWhere((p) => p.isAll, orElse: () => paths.first);
        final count = await target.assetCountAsync;
        final end = count < 500 ? count : 500;
        if (end > 0) {
          assets.addAll(await target.getAssetListRange(start: 0, end: end));
        }
      }

      if (_cancelRequested) {
        state = state.copyWith(
          isRunning: false,
          statusMessage: 'Analysis cancelled.',
        );
        return;
      }

      // Stage 1: Group candidate files by exact byte size
      final bySize = <int, List<AssetEntity>>{};
      for (var i = 0; i < assets.length; i++) {
        if (_cancelRequested) {
          state = state.copyWith(
            isRunning: false,
            statusMessage: 'Analysis cancelled.',
          );
          return;
        }
        final asset = assets[i];
        try {
          final file = await asset.file;
          if (file == null) continue;
          final size = await file.length();
          if (size <= 0) continue;
          bySize.putIfAbsent(size, () => []).add(asset);
        } catch (_) {
          continue;
        }
        if (i % 15 == 0) {
          state = state.copyWith(
            progress: 0.05 + (i / assets.length.clamp(1, 1 << 30)) * 0.35,
            statusMessage: 'Grouping candidates by size ($i/${assets.length})…',
          );
        }
      }

      final candidateGroups =
          bySize.entries.where((e) => e.value.length > 1).toList();
      final totalCandidates =
          candidateGroups.fold<int>(0, (sum, e) => sum + e.value.length);

      // Load cached hashes
      final db = await _ref.read(appDatabaseProvider).database;
      final cachedRows = await db.query('media_hashes');
      final cache = <String, Map<String, Object?>>{
        for (final r in cachedRows) (r['media_id'] as String): r,
      };

      // Stage 2: Compute streaming SHA-256 only for same-size candidates
      final byHash = <String, List<AssetEntity>>{};
      final sizeByHash = <String, int>{};
      var hashed = 0;

      for (final entry in candidateGroups) {
        final size = entry.key;
        for (final asset in entry.value) {
          if (_cancelRequested) {
            state = state.copyWith(
              isRunning: false,
              statusMessage: 'Analysis paused/cancelled.',
            );
            return;
          }

          final modMs = asset.modifiedDateTime.millisecondsSinceEpoch;
          String? digest;
          final cached = cache[asset.id];
          if (cached != null &&
              (cached['size_bytes'] as int?) == size &&
              (cached['modified_ms'] as int?) == modMs) {
            digest = cached['sha256_hash'] as String?;
          }

          if (digest == null) {
            try {
              final file = await asset.file;
              if (file != null && await file.exists()) {
                digest = await _streamSha256(file);
                await db.insert(
                  'media_hashes',
                  {
                    'media_id': asset.id,
                    'sha256_hash': digest,
                    'size_bytes': size,
                    'modified_ms': modMs,
                    'is_video': asset.type == AssetType.video ? 1 : 0,
                    'file_name': asset.title ?? '',
                    'computed_at_ms': DateTime.now().millisecondsSinceEpoch,
                  },
                  conflictAlgorithm: ConflictAlgorithm.replace,
                );
              }
            } catch (_) {
              digest = null;
            }
          }

          if (digest != null) {
            byHash.putIfAbsent(digest, () => []).add(asset);
            sizeByHash[digest] = size;
          }

          hashed++;
          state = state.copyWith(
            progress:
                0.4 + (hashed / totalCandidates.clamp(1, 1 << 30)) * 0.55,
            statusMessage: 'Verifying SHA-256 ($hashed/$totalCandidates)…',
          );
        }
      }

      final duplicateGroups = byHash.entries
          .where((e) => e.value.length > 1)
          .map((e) => DuplicateGroup(
                sha256Hash: e.key,
                sizeBytes: sizeByHash[e.key] ?? 0,
                assets: e.value,
              ))
          .toList()
        ..sort((a, b) => b.redundantBytes.compareTo(a.redundantBytes));

      final dupFiles =
          duplicateGroups.fold<int>(0, (sum, g) => sum + g.assets.length);
      final redundant =
          duplicateGroups.fold<int>(0, (sum, g) => sum + g.redundantBytes);

      await db.insert('analysis_runs', {
        'timestamp_ms': DateTime.now().millisecondsSinceEpoch,
        'files_scanned': assets.length,
        'duplicate_groups': duplicateGroups.length,
        'duplicate_files': dupFiles,
        'redundant_bytes': redundant,
      });

      state = state.copyWith(
        isRunning: false,
        progress: 1.0,
        filesScanned: assets.length,
        groups: duplicateGroups,
        statusMessage: duplicateGroups.isEmpty
            ? 'Scan complete — no exact duplicates found.'
            : 'Found ${duplicateGroups.length} exact duplicate group(s).',
      );
      await loadHistory();
    } catch (e) {
      state = state.copyWith(
        isRunning: false,
        errorMessage: 'Duplicate analysis failed. Please try again.',
      );
    }
  }

  Future<String> _streamSha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  Future<void> queueAssetForDeletion(AssetEntity asset, int sizeBytes) async {
    final db = _ref.read(appDatabaseProvider);
    await db.upsertReview(
      MediaReviewRecord(
        mediaId: asset.id,
        status: MediaReviewStatus.queued,
        isFavourite: false,
        isVideo: asset.type == AssetType.video,
        sizeBytes: sizeBytes,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    _ref.invalidate(deletionQueueProvider);
  }
}

final duplicateAnalysisProvider =
    StateNotifierProvider<DuplicateAnalysisController, DuplicateAnalysisState>(
  (ref) => DuplicateAnalysisController(ref),
);
