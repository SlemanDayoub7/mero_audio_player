import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:mero_audio_player/features/music_library/domain/repositories/audio_repository.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/search_audio_files.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/sort_audio_files.dart';
import 'package:mero_audio_player/features/playlist/domain/entities/smart_playlist/smart_playlist.dart';
import 'package:mero_audio_player/features/playlist/domain/usecases/build_smart_playlists.dart';
import 'package:on_audio_query/on_audio_query.dart';

class _NoopAudioRepository implements AudioRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

AudioFile _audio({
  required int id,
  String? title,
  String? artist,
  String? album,
  String? genre,
  int? dateAdded,
  int? duration,
  int? size,
}) {
  return AudioFile(
    id: id,
    title: title ?? 'Song $id',
    artist: artist,
    album: album,
    genre: genre,
    dateAdded: dateAdded,
    duration: duration,
    size: size,
  );
}

void main() {
  group('SearchAudioFiles', () {
    final search = SearchAudioFiles(_NoopAudioRepository());
    final audios = [
      _audio(id: 1, title: 'Hello World', artist: 'Adele', album: '25'),
      _audio(id: 2, title: 'أغنية عربية', artist: 'فنان', album: 'ألبوم'),
      _audio(id: 3, title: 'Another Song', artist: 'Some Artist'),
    ];

    test('returns the same list for an empty query', () {
      expect(identical(search(audios: audios, query: ''), audios), isTrue);
    });

    test('matches title, artist and album case-insensitively', () {
      expect(search(audios: audios, query: 'hello').map((a) => a.id), [1]);
      expect(search(audios: audios, query: 'ADELE').map((a) => a.id), [1]);
      expect(search(audios: audios, query: 'ألبوم').map((a) => a.id), [2]);
    });

    test('reuses the cached lowercase index across queries', () {
      final first = search(audios: audios, query: 'song').map((a) => a.id);
      final second = search(audios: audios, query: 'another').map((a) => a.id);
      expect(first, [3]);
      expect(second, [3]);
    });
  });

  group('SortAudioFiles', () {
    final sort = SortAudioFiles();
    final audios = [
      _audio(id: 1, title: 'beta', artist: 'Zed', duration: null),
      _audio(id: 2, title: 'Alpha', artist: 'adam', duration: 20),
      _audio(id: 3, title: 'gamma', artist: 'Bob', dateAdded: 10, size: 5),
    ];

    test('sorts titles case-insensitively ascending and descending', () {
      expect(
        sort(
          audios: audios,
          sortType: SongSortType.TITLE,
          orderType: OrderType.ASC_OR_SMALLER,
        ).map((a) => a.title),
        ['Alpha', 'beta', 'gamma'],
      );
      expect(
        sort(
          audios: audios,
          sortType: SongSortType.TITLE,
          orderType: OrderType.DESC_OR_GREATER,
        ).map((a) => a.title),
        ['gamma', 'beta', 'Alpha'],
      );
    });

    test('sorts artists case-insensitively', () {
      expect(
        sort(
          audios: audios,
          sortType: SongSortType.ARTIST,
          orderType: OrderType.ASC_OR_SMALLER,
        ).map((a) => a.artist),
        ['adam', 'Bob', 'Zed'],
      );
    });

    test('treats null numeric keys as zero instead of throwing', () {
      final durationAudios = [
        _audio(id: 1, duration: null),
        _audio(id: 2, duration: 20),
        _audio(id: 3, duration: 10),
      ];
      expect(
        sort(
          audios: durationAudios,
          sortType: SongSortType.DURATION,
          orderType: OrderType.ASC_OR_SMALLER,
        ).map((a) => a.id),
        [1, 3, 2],
      );

      final dateAudios = [
        _audio(id: 1, dateAdded: null),
        _audio(id: 2, dateAdded: 20),
        _audio(id: 3, dateAdded: 10),
      ];
      expect(
        sort(
          audios: dateAudios,
          sortType: SongSortType.DATE_ADDED,
          orderType: OrderType.ASC_OR_SMALLER,
        ).map((a) => a.id),
        [1, 3, 2],
      );

      final sizeAudios = [
        _audio(id: 1, size: null),
        _audio(id: 2, size: 20),
        _audio(id: 3, size: 10),
      ];
      expect(
        sort(
          audios: sizeAudios,
          sortType: SongSortType.SIZE,
          orderType: OrderType.ASC_OR_SMALLER,
        ).map((a) => a.id),
        [1, 3, 2],
      );
    });
  });

  group('BuildSmartPlaylists', () {
    late Directory tempDir;
    late Box<dynamic> countsBox;

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('mero_smart_test_');
      Hive.init(tempDir.path);
      countsBox = await Hive.openBox(HiveBoxes.playCounts);
    });

    tearDownAll(() async {
      await Hive.close();
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    });

    setUp(() async {
      await countsBox.clear();
      BuildSmartPlaylists.invalidateCache();
    });

    test('orders most played by play count and caps the list', () async {
      final library = [
        _audio(id: 1, dateAdded: 1),
        _audio(id: 2, dateAdded: 2),
        _audio(id: 3, dateAdded: 3),
      ];
      await countsBox.put(1, 4);
      await countsBox.put(2, 9);
      await countsBox.put(3, 0);

      final smart = BuildSmartPlaylists()(library);
      final mostPlayed = smart.firstWhere(
        (p) => p.type == SmartPlaylistType.mostPlayed,
      );

      expect(mostPlayed.audios.map((a) => a.id), [2, 1]);
    });

    test('orders recently added and separates genres', () async {
      final library = [
        _audio(id: 1, dateAdded: 100, genre: 'Rock'),
        _audio(id: 2, dateAdded: 300, genre: 'Pop'),
        _audio(id: 3, dateAdded: 200, genre: 'Rock'),
      ];
      await countsBox.put(1, 1);

      final smart = BuildSmartPlaylists()(library);
      final recent = smart.firstWhere(
        (p) => p.type == SmartPlaylistType.recentlyAdded,
      );
      final rock = smart.firstWhere((p) => p.name == 'Rock');

      expect(recent.audios.map((a) => a.id), [2, 3, 1]);
      expect(rock.audios.map((a) => a.id), [1, 3]);
    });

    test('caches by library identity and invalidates on play counts', () async {
      final library = [
        _audio(id: 1, dateAdded: 1),
        _audio(id: 2, dateAdded: 2),
      ];
      await countsBox.put(1, 1);
      await countsBox.put(2, 2);

      final builder = BuildSmartPlaylists();
      final first = builder(library);
      final cached = builder(library);
      expect(identical(first, cached), isTrue);

      await countsBox.put(1, 10);
      BuildSmartPlaylists.invalidateCache();
      final rebuilt = builder(library);
      expect(identical(first, rebuilt), isFalse);

      final mostPlayed = rebuilt.firstWhere(
        (p) => p.type == SmartPlaylistType.mostPlayed,
      );
      expect(mostPlayed.audios.first.id, 1);
    });
  });
}
