import 'package:hive/hive.dart';
import 'package:on_audio_query/on_audio_query.dart';

import 'package:mero_audio_player/core/constants/hive_boxes.dart';

/// Library sort preferences persisted in Hive.
class SortPreferences {
  SortPreferences({SongSortType? sortType, OrderType? orderType})
    : sortType = sortType ?? SongSortType.values.first,
      orderType = orderType ?? OrderType.ASC_OR_SMALLER;

  factory SortPreferences.fromHive(Box box) {
    final sortIndex = box.get(HiveBoxes.sortType, defaultValue: 0);
    final orderIndex = box.get(HiveBoxes.orderType, defaultValue: 0);

    return SortPreferences(
      sortType:
          sortIndex is int && sortIndex < SongSortType.values.length
              ? SongSortType.values[sortIndex]
              : SongSortType.values.first,
      orderType:
          orderIndex is int && orderIndex < OrderType.values.length
              ? OrderType.values[orderIndex]
              : OrderType.ASC_OR_SMALLER,
    );
  }

  SongSortType sortType;
  OrderType orderType;

  Future<void> setSortType(SongSortType value) async {
    sortType = value;
    await Hive.box(HiveBoxes.settings).put(HiveBoxes.sortType, value.index);
  }

  Future<void> setOrderType(OrderType value) async {
    orderType = value;
    await Hive.box(HiveBoxes.settings).put(HiveBoxes.orderType, value.index);
  }
}
