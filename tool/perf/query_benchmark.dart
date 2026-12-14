// ignore_for_file: avoid_print
//
// Measures real MediaStore queries on an Android device + artwork cache.
//
// Run:
//   flutter run -d <device> --profile -t tool/perf/query_benchmark.dart \
//     --dart-define=BENCH_LABEL=before
//
// Writes the result to the app's external files directory, prints its path, then exits.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/core/preferences/sort_preferences.dart';
import 'package:mero_audio_player/core/services/artwork_cache_service.dart';
import 'package:mero_audio_player/core/services/media_query_stats.dart';
import 'package:mero_audio_player/features/music_library/data/repositories/audio_repository_impl.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/artwork/artwork.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/search_audio_files.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/sort_audio_files.dart';
import 'package:mero_audio_player/features/playlist/domain/usecases/build_smart_playlists.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:path_provider/path_provider.dart';

const String _label = String.fromEnvironment(
  'BENCH_LABEL',
  defaultValue: 'before',
);

const int _artworkSeedCount = 500;

class _Measurement {
  _Measurement(this.name, this.timesUs, this.stats, this.error);

  final String name;
  final List<int> timesUs;
  final List<Map<String, int>> stats;
  final String? error;

  int get minUs => timesUs.isEmpty ? -1 : timesUs.reduce(min);
  int get maxUs => timesUs.isEmpty ? -1 : timesUs.reduce(max);
  int get medianUs {
    if (timesUs.isEmpty) return -1;
    final sorted = [...timesUs]..sort();
    return sorted[sorted.length ~/ 2];
  }

  Map<String, dynamic> toJson() => {
    'case': name,
    'runs': timesUs.length,
    'min_us': minUs,
    'median_us': medianUs,
    'max_us': maxUs,
    'first_run_stats': stats.isEmpty ? null : stats.first,
    'last_run_stats': stats.isEmpty ? null : stats.last,
    if (error != null) 'error': error,
  };
}

Future<_Measurement> _measure(
  String name,
  FutureOr<void> Function() action, {
  int warmup = 0,
  int runs = 3,
  Duration timeout = const Duration(minutes: 5),
}) async {
  final times = <int>[];
  final stats = <Map<String, int>>[];
  String? error;

  try {
    for (var i = 0; i < warmup; i++) {
      await Future.sync(action).timeout(timeout);
    }
    for (var i = 0; i < runs; i++) {
      MediaQueryStats.reset();
      final sw = Stopwatch()..start();
      await Future.sync(action).timeout(timeout);
      sw.stop();
      times.add(sw.elapsedMicroseconds);
      stats.add(MediaQueryStats.snapshot());
    }
  } catch (e) {
    error = e.toString();
    print('PERF_ERROR|$name|$error');
  }

  final result = _Measurement(name, times, stats, error);
  print('PERF|${jsonEncode(result.toJson())}');
  return result;
}

Future<void> _seedArtworks(
  Box<Artwork> box,
  List<int> songIds,
  Directory tempDir,
) async {
  final artworkDir = Directory('${tempDir.path}/perf_artworks');
  if (!await artworkDir.exists()) {
    await artworkDir.create(recursive: true);
  }
  // A tiny file is enough for existence checks (it is not decoded in the benchmark).
  final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
  final ids = songIds.take(_artworkSeedCount);

  for (final id in ids) {
    final file = File('${artworkDir.path}/artwork_$id.jpg');
    if (!await file.exists()) {
      await file.writeAsBytes(bytes, flush: false);
    }
    await box.put(id, Artwork(id: id, artworkFilePath: file.path));
  }
}

Future<File> _resultFile(String label) async {
  Directory? dir;
  try {
    dir = await getExternalStorageDirectory();
  } catch (_) {}
  dir ??= await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/perf_$label.json');
  await file.parent.create(recursive: true);
  return file;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tempDir = await Directory.systemTemp.createTemp('mero_device_bench_');
  await Hive.initFlutter('perf_bench');
  Hive.registerAdapter(ArtworkAdapter());
  final artworksBox = await Hive.openBox<Artwork>(HiveBoxes.artworks);
  final countsBox = await Hive.openBox(HiveBoxes.playCounts);

  final query = OnAudioQuery();
  var granted = await query.permissionsStatus();
  if (!granted) {
    granted = await query.permissionsRequest();
  }
  if (!granted) {
    print('PERF_FATAL|MediaStore permission denied');
    exit(2);
  }

  // Raw read (not measured) to find the songs that will actually be indexed.
  final rawSongs = await query.querySongs(
    sortType: SongSortType.TITLE,
    orderType: OrderType.ASC_OR_SMALLER,
    uriType: UriType.EXTERNAL,
  );
  final playable =
      rawSongs
          .where(
            (s) =>
                s.duration != 0 &&
                s.fileExtension != 'opus' &&
                s.album != 'Ringtones',
          )
          .toList();
  final songIds = playable.map((s) => s.id).toList();

  // Fixed data for smart playlists (22 out of every 23 songs have a play count).
  await countsBox.clear();
  for (final id in songIds) {
    await countsBox.put(id, id % 23);
  }
  await artworksBox.clear();
  await _seedArtworks(artworksBox, songIds, tempDir);

  final cache = ArtworkCacheService.instance;
  final repo = AudioRepositoryImpl(
    sortPreferences: SortPreferences(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
    ),
  );

  final results = <_Measurement>[];

  results.add(
    await _measure(
      'artwork_load_from_cache',
      () => cache.loadAllFromCache(),
      runs: 3,
    ),
  );

  results.add(
    await _measure('audio_fetch_files', () => repo.fetchAudioFiles(), runs: 3),
  );

  final library = await repo.fetchAudioFiles();
  final artists = await repo.fetchArtists();
  final albums = await repo.fetchAlbums();

  results.add(
    await _measure('audio_fetch_artists', () => repo.fetchArtists(), runs: 2),
  );

  results.add(
    await _measure(
      'audio_fetch_albums',
      () => repo.fetchAlbums(),
      runs: 2,
      timeout: const Duration(minutes: 10),
    ),
  );

  if (artists.isNotEmpty) {
    results.add(
      await _measure(
        'audio_songs_by_artist',
        () => repo.fetchSongsByArtist(artists.first.artist),
        runs: 2,
      ),
    );
  }

  if (albums.isNotEmpty) {
    results.add(
      await _measure(
        'audio_songs_by_album',
        () => repo.fetchSongsByAlbum(albums.first.album),
        runs: 2,
      ),
    );
  }

  final search = SearchAudioFiles(repo);
  final sort = SortAudioFiles();
  final smart = BuildSmartPlaylists();

  results.add(
    await _measure(
      'search_query_match',
      () => search(audios: library, query: 'a'),
      warmup: 1,
      runs: 50,
    ),
  );

  results.add(
    await _measure(
      'search_empty_query',
      () => search(audios: library, query: ''),
      warmup: 1,
      runs: 50,
    ),
  );

  for (final sortType in [
    SongSortType.TITLE,
    SongSortType.ARTIST,
    SongSortType.ALBUM,
    SongSortType.DATE_ADDED,
    SongSortType.DURATION,
    SongSortType.SIZE,
  ]) {
    results.add(
      await _measure(
        'sort_${sortType.name.toLowerCase()}',
        () => sort(
          audios: library,
          sortType: sortType,
          orderType: OrderType.ASC_OR_SMALLER,
        ),
        warmup: 1,
        runs: 20,
      ),
    );
  }

  results.add(
    await _measure(
      'smart_playlists_build_cold',
      () {
        BuildSmartPlaylists.invalidateCache();
        BuildSmartPlaylists()(library);
      },
      warmup: 0,
      runs: 10,
    ),
  );

  results.add(
    await _measure(
      'smart_playlists_build',
      () => smart(library),
      warmup: 1,
      runs: 30,
    ),
  );

  // Old startup sequence: all tabs load immediately.
  results.add(
    await _measure(
      'startup_full_tabs',
      () async {
        await repo.fetchAudioFiles();
        await repo.fetchArtists();
        await repo.fetchAlbums();
      },
      runs: 1,
      timeout: const Duration(minutes: 10),
    ),
  );

  // New startup sequence: songs tab only, the rest on first open.
  results.add(
    await _measure(
      'startup_first_tab_only',
      () => repo.fetchAudioFiles(),
      runs: 1,
    ),
  );

  final output = {
    'label': _label,
    'platform': Platform.operatingSystemVersion,
    'library': {
      'songs': songIds.length,
      'artists': artists.length,
      'albums': albums.length,
      'artworks_seeded': min(_artworkSeedCount, songIds.length),
    },
    'cases': results.map((r) => r.toJson()).toList(),
  };

  final file = await _resultFile(_label);
  await file.writeAsString(
    const JsonEncoder.withIndent('  ').convert(output),
    flush: true,
  );
  print('PERF_LIBRARY|${jsonEncode(output['library'])}');
  print('PERF_RESULT_FILE|${file.path}');
  print('PERF_TABLE|case|median_ms|min_ms|max_ms|first_stats');
  for (final result in results) {
    print(
      'PERF_TABLE|${result.name}|'
      '${(result.medianUs / 1000).toStringAsFixed(2)}|'
      '${(result.minUs / 1000).toStringAsFixed(2)}|'
      '${(result.maxUs / 1000).toStringAsFixed(2)}|'
      '${result.stats.isEmpty ? '{}' : jsonEncode(result.stats.first)}',
    );
  }

  await Future<void>.delayed(const Duration(milliseconds: 400));
  exit(0);
}
