import 'dart:async';
import 'dart:io';

import 'package:hive/hive.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/core/utils/artwork_utils.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/artwork/artwork.dart';
import 'package:on_audio_query/on_audio_query.dart';

/// يدير كاش الأغلفة المخزّنة محلياً (صناديق Hive + ملفات JPG في مؤقت التخزين)
/// ويوفّر جلبا خلفياً بالدفعات مع بثّ تحديث للواجهة.
class ArtworkCacheService {
  ArtworkCacheService._();

  static final ArtworkCacheService instance = ArtworkCacheService._();

  final OnAudioQuery _audioQuery = OnAudioQuery();

  /// عدد الأغلفة التي تُجلب بالتوازي في كل دفعة.
  static const int _batchSize = 12;

  /// وضعها في الذاكرة: id -> مسار/مسار الغلاف المخزّن.
  final Map<int, String?> _paths = {};

  final StreamController<void> _refreshController =
      StreamController<void>.broadcast();

  bool _fetching = false;

  /// بثّ يُصدر إشارة عند امتلاء أغلفة جديدة حتى تعيد الواجهة رسم نفسها.
  Stream<void> get refreshStream => _refreshController.stream;

  Box<Artwork>? _box;

  Box<Artwork> get _artworksBox => _box ??= Hive.box<Artwork>(HiveBoxes.artworks);

  /// يقرأ كل الأغلفة المخزّنة في الذاكرة (مكالمة واحدة سريعة).
  void loadAllFromCache() {
    _paths.clear();
    for (final entry in _artworksBox.toMap().entries) {
      final id = entry.key as int;
      final path = entry.value.artworkFilePath;
      if (path != null && File(path).existsSync()) {
        _paths[id] = path;
      }
    }
  }

  /// يعيد مسار الغلاف لأغنية (null لو لم يُخزّن بعد).
  String? pathFor(int id) => _paths[id];

  /// يجلب الأغلفة الناقصة من مكتبة [audios] في الخلفية، بلا حجب.
  /// يصدر إشارة تحديث بعد كل دفعة.
  Future<void> fetchMissingArtworks(List<int> songIds) async {
    if (_fetching) return;
    _fetching = true;
    try {
      // نحتاج فقط الأغاني التي لا مسار لها في الكاش.
      final missingIds = songIds
          .where((id) => !_paths.containsKey(id) || _paths[id] == null)
          .toList();

      for (var i = 0; i < missingIds.length; i += _batchSize) {
        final batch = missingIds.sublist(
          i,
          i + _batchSize > missingIds.length
              ? missingIds.length
              : i + _batchSize,
        );

        // تنزيل الأنواع في هذه الدفعة بالتوازي.
        await Future.wait(
          batch.map((id) async {
            try {
              final path = await ArtworkUtils.cacheArtwork(id, _audioQuery);
              _paths[id] = path;
              if (path != null) {
                await _artworksBox.put(
                  id,
                  Artwork(id: id, artworkFilePath: path),
                );
              }
            } catch (_) {
              // تجاهل أغلفة فاشلة حتى لا تمنع الدفعة.
            }
          }),
        );

        // إعلام الواجهة للتحديث التدريجي.
        _refreshController.add(null);
      }
    } finally {
      _fetching = false;
    }
  }

  /// لحذف الأغلفة عند حذف ملفات لم تعد موجودة.
  Future<void> removeMissing(List<int> currentIds) async {
    final existing = _paths.keys.toSet();
    final toRemove = existing.difference(currentIds.toSet());
    for (final id in toRemove) {
      try {
        final artwork = _artworksBox.get(id);
        if (artwork?.artworkFilePath != null) {
          File(artwork!.artworkFilePath!).deleteSync();
        }
      } catch (_) {}
      await _artworksBox.delete(id);
      _paths.remove(id);
    }
  }

  @override
  String toString() => 'ArtworkCacheService(paths=${_paths.length})';
}
