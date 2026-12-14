import 'package:flutter_test/flutter_test.dart';
import 'package:mero_audio_player/features/audio_player/domain/entities/recently_played/recently_played_event.dart';

void main() {
  group('RecentlyPlayedAudio', () {
    test('toMap/fromMap round-trips every field', () {
      final audio = RecentlyPlayedAudio(
        id: '42',
        playListName: 'Chill',
        artist: 'Sleman',
        source: PlaySource.playlist,
        album: 'Homs',
      );

      final restored = RecentlyPlayedAudio.fromMap(audio.toMap());

      expect(restored.id, '42');
      expect(restored.playListName, 'Chill');
      expect(restored.artist, 'Sleman');
      expect(restored.source, PlaySource.playlist);
      expect(restored.album, 'Homs');
    });

    test('fromMap falls back to audioList for an unknown source', () {
      final restored = RecentlyPlayedAudio.fromMap({
        'id': '1',
        'playListName': null,
        'artist': 'A',
        'source': 'PlaySource.somethingElse',
        'album': 'B',
      });

      expect(restored.source, PlaySource.audioList);
    });

    test('equality is based on props', () {
      final a = RecentlyPlayedAudio(
        id: '1',
        playListName: null,
        artist: 'A',
        source: PlaySource.album,
        album: 'B',
      );
      final b = RecentlyPlayedAudio(
        id: '1',
        playListName: null,
        artist: 'A',
        source: PlaySource.album,
        album: 'B',
      );
      final c = RecentlyPlayedAudio(
        id: '2',
        playListName: null,
        artist: 'A',
        source: PlaySource.album,
        album: 'B',
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });
}
