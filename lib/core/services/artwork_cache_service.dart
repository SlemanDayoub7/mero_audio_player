import 'dart:async';
import 'dart:io';

import 'package:hive/hive.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/core/services/media_query_stats.dart';
import 'package:mero_audio_player/core/utils/artwork_utils.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/artwork/artwork.dart';
import 'package:on_audio_query/on_audio_query.dart';

/// Manages the locally cached artwork (Hive boxes + JPG files in the temporary directory)
/// and provides batched background fetching with UI refresh events.
class ArtworkCacheService {
  ArtworkCacheService._();

  static final ArtworkCacheService instance = ArtworkCacheService._();

  final OnAudioQuery _audioQuery = OnAudioQuery();

  /// Number of artworks fetched in parallel per batch.
  static const int _batchSize = 12;

  /// In-memory paths: id -> cached artwork path.
  final Map<int, String?> _paths = {};

  final StreamController<void> _refreshController =
      StreamController<void>.broadcast();

  bool _fetching = false;

  /// Hive paths are read once, then updated in memory directly.
  bool _loaded = false;
  bool _pruning = false;

  /// Broadcasts a signal when new artworks arrive so the UI can redraw.
  Stream<void> get refreshStream => _refreshController.stream;

  Box<Artwork>? _box;

  Box<Artwork> get _artworksBox =>
      _box ??= Hive.box<Artwork>(HiveBoxes.artworks);

  /// Loads all cached artworks into memory (one fast call).
  ///
  /// Does not check file existence synchronously on the UI isolate; that check
  /// runs once in the background.
  void loadAllFromCache() {
    if (_loaded) return;

    MediaQueryStats.artworkCacheLoads++;
    _paths.clear();

    final entries = _artworksBox.toMap();
    for (final entry in entries.entries) {
      final id = entry.key as int;
      final path = entry.value.artworkFilePath;
      if (path != null) _paths[id] = path;
    }

    _loaded = true;

    if (entries.isNotEmpty) {
      unawaited(_pruneMissingFiles(entries));
    }
  }

  /// Returns an artwork path for a song (null when not cached yet).
  String? pathFor(int id) => _paths[id];

  /// Fetches missing artworks for [songIds] in the background without blocking.
  /// Emits a refresh signal after each batch.
  Future<void> fetchMissingArtworks(List<int> songIds) async {
    if (_fetching) return;

    // Only songs without a cached path are needed.
    final missingIds = songIds.where((id) => _paths[id] == null).toList();
    if (missingIds.isEmpty) return;

    _fetching = true;
    try {
      for (var i = 0; i < missingIds.length; i += _batchSize) {
        final end =
            i + _batchSize > missingIds.length
                ? missingIds.length
                : i + _batchSize;
        final batch = missingIds.sublist(i, end);

        final updates = <int, Artwork>{};

        // Download the artwork types in this batch in parallel.
        await Future.wait(
          batch.map((id) async {
            try {
              final path = await ArtworkUtils.cacheArtwork(id, _audioQuery);
              _paths[id] = path;
              if (path != null) {
                updates[id] = Artwork(id: id, artworkFilePath: path);
              }
            } catch (_) {
              // Ignore failed artworks so they do not block the batch.
            }
          }),
        );

        // One write per batch instead of a sequential write per song.
        if (updates.isNotEmpty) {
          await _artworksBox.putAll(updates);
        }

        // Notify the UI for incremental updates.
        _refreshController.add(null);
      }
    } finally {
      _fetching = false;
    }
  }

  /// Background artwork file check: removes missing paths from memory and Hive
  /// without blocking any query.
  Future<void> _pruneMissingFiles(Map<dynamic, Artwork> entries) async {
    if (_pruning) return;
    _pruning = true;

    try {
      final missing = <int>[];
      for (final entry in entries.entries) {
        final id = entry.key as int;
        final path = entry.value.artworkFilePath;
        if (path == null) {
          missing.add(id);
          continue;
        }
        try {
          MediaQueryStats.artworkExistsChecks++;
          if (!await File(path).exists()) missing.add(id);
        } catch (_) {
          missing.add(id);
        }
      }

      if (missing.isEmpty) return;

      for (final id in missing) {
        _paths.remove(id);
      }
      MediaQueryStats.artworkBoxDeletes += missing.length;
      await _artworksBox.deleteAll(missing);
    } finally {
      _pruning = false;
    }
  }

  /// Removes artworks for deleted files in batches without blocking the UI.
  Future<void> removeMissing(List<int> currentIds) async {
    final current = currentIds.toSet();
    final toRemove = _paths.keys.where((id) => !current.contains(id)).toList();
    if (toRemove.isEmpty) return;

    const deleteBatchSize = 16;
    for (var i = 0; i < toRemove.length; i += deleteBatchSize) {
      final end =
          i + deleteBatchSize > toRemove.length
              ? toRemove.length
              : i + deleteBatchSize;
      final batch = toRemove.sublist(i, end);

      final paths = <String>[];
      for (final id in batch) {
        _paths.remove(id);
        final artwork = _artworksBox.get(id);
        final path = artwork?.artworkFilePath;
        if (path != null) paths.add(path);
      }

      MediaQueryStats.artworkBoxDeletes += batch.length;
      await _artworksBox.deleteAll(batch);

      if (paths.isNotEmpty) {
        await Future.wait(
          paths.map((path) async {
            MediaQueryStats.artworkFileDeletes++;
            try {
              final file = File(path);
              if (await file.exists()) await file.delete();
            } catch (_) {}
          }),
        );
      }
    }
  }

  @override
  String toString() => 'ArtworkCacheService(paths=${_paths.length})';
}
