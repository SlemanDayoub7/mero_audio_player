import 'package:flutter_test/flutter_test.dart';
import 'package:mero_audio_player/features/lyrics/data/models/lyrics_model.dart';

void main() {
  test('fromJson accepts the nested Map<dynamic, dynamic> Hive returns', () {
    // Hive hands back Map<dynamic, dynamic> for nested maps, not
    // Map<String, dynamic>. This used to throw and silently bypass the cache.
    final json = <String, dynamic>{
      'title': 'Song',
      'artist': 'Artist',
      'album': null,
      'lines': <dynamic>[
        <dynamic, dynamic>{'text': 'line 1', 'timestamp': 1000},
        <dynamic, dynamic>{'text': 'line 2', 'timestamp': null},
      ],
      'isSynced': true,
      'source': 'test',
      'duration': 5000,
    };

    final model = LyricsModel.fromJson(json);

    expect(model.title, 'Song');
    expect(model.artist, 'Artist');
    expect(model.isSynced, isTrue);
    expect(model.duration, const Duration(milliseconds: 5000));
    expect(model.lines, hasLength(2));
    expect(model.lines.first.text, 'line 1');
    expect(
      model.lines.first.timestamp,
      const Duration(milliseconds: 1000),
    );
    expect(model.lines.last.timestamp, isNull);
  });

  test('toJson/fromJson round-trips the lyrics', () {
    final model = LyricsModel(
      title: 'Song',
      artist: 'Artist',
      lines: const [],
      duration: const Duration(seconds: 3),
      source: 'unit-test',
    );

    final restored = LyricsModel.fromJson(model.toJson());

    expect(restored.title, model.title);
    expect(restored.artist, model.artist);
    expect(restored.duration, model.duration);
    expect(restored.source, model.source);
    expect(restored.lines, isEmpty);
  });
}
