// ignore_for_file: avoid_print
//
// Measures search/sort/smart playlist operations on fixed synthetic data.
// Run: flutter test tool/perf/host_benchmark_test.dart
//
// Every case uses the same data and order so before/after comparisons are fair.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/core/services/media_query_stats.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:mero_audio_player/features/music_library/domain/repositories/audio_repository.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/search_audio_files.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/sort_audio_files.dart';
import 'package:mero_audio_player/features/playlist/domain/usecases/build_smart_playlists.dart';
import 'package:on_audio_query/on_audio_query.dart';

const int _librarySize = 5000;

class _NoopAudioRepository implements AudioRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Measurement {
  _Measurement(this.name, this.timesUs, this.stats);

  final String name;
  final List<int> timesUs;
  final List<Map<String, int>> stats;

  int get minUs => timesUs.reduce((a, b) => a < b ? a : b);
  int get maxUs => timesUs.reduce((a, b) => a > b ? a : b);
  int get medianUs {
    final sorted = [...timesUs]..sort();
    return sorted[sorted.length ~/ 2];
  }

  Map<String, dynamic> toJson() => {
    'case': name,
    'runs': timesUs.length,
    'min_us': minUs,
    'median_us': medianUs,
    'max_us': maxUs,
    'first_run_stats': stats.first,
    'last_run_stats': stats.last,
  };
}

Future<_Measurement> _measure(
  String name,
  void Function() action, {
  int warmup = 1,
  int runs = 10,
}) async {
  for (var i = 0; i < warmup; i++) {
    action();
  }
  final times = <int>[];
  final stats = <Map<String, int>>[];
  for (var i = 0; i < runs; i++) {
    MediaQueryStats.reset();
    final sw = Stopwatch()..start();
    action();
    sw.stop();
    times.add(sw.elapsedMicroseconds);
    stats.add(MediaQueryStats.snapshot());
  }
  return _Measurement(name, times, stats);
}

List<AudioFile> _buildLibrary() {
  return List<AudioFile>.generate(_librarySize, (i) {
    final isArabic = i % 3 == 0;
    return AudioFile(
      id: i + 1,
      title:
          isArabic
              ? 'أغنية عربية رقم $i من ألبوم تجريبي'
              : 'English Song Number $i From A Test Album',
      artist: i % 5 == 0 ? 'فنان عربي ${i % 200}' : 'Artist Number ${i % 200}',
      album: 'Album ${i % 400}',
      genre: ['Pop', 'Rock', 'Arabic', 'Jazz', null][i % 5],
      dateAdded: 1600000000 + i,
      duration: 60000 + (i % 240) * 1000,
      size: 1000000 + i,
      data: '/music/song_$i.mp3',
      uri: 'content://media/external/audio/media/${i + 1}',
      displayName: 'song_$i.mp3',
      albumId: '${i % 400}',
      track: i % 12,
    );
  });
}

void main() {
  test('host query benchmark', () async {
    final tempDir = await Directory.systemTemp.createTemp('mero_host_bench_');
    Hive.init(tempDir.path);
    final countsBox = await Hive.openBox(HiveBoxes.playCounts);

    final library = _buildLibrary();
    for (final audio in library) {
      // 22 out of every 23 songs have a play count.
      countsBox.put(audio.id, audio.id % 23);
    }

    final search = SearchAudioFiles(_NoopAudioRepository());
    final sort = SortAudioFiles();
    final smart = BuildSmartPlaylists();

    final results = <_Measurement>[];

    results.add(
      await _measure(
        'search_query_match',
        () => search(audios: library, query: 'song'),
        warmup: 1,
        runs: 50,
      ),
    );
    results.add(
      await _measure(
        'search_query_arabic',
        () => search(audios: library, query: 'أغنية'),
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

    print('HOST_LIBRARY_SIZE=$_librarySize');
    for (final result in results) {
      print('HOSTPERF|${jsonEncode(result.toJson())}');
    }
    print('HOST_TABLE|case|median_ms|min_ms|max_ms|first_stats');
    for (final result in results) {
      print(
        'HOST_TABLE|${result.name}|'
        '${(result.medianUs / 1000).toStringAsFixed(3)}|'
        '${(result.minUs / 1000).toStringAsFixed(3)}|'
        '${(result.maxUs / 1000).toStringAsFixed(3)}|'
        '${jsonEncode(result.stats.first)}',
      );
    }

    await countsBox.close();
    await Hive.close();
    await tempDir.delete(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
