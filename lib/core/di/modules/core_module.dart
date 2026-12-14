import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';

import 'package:mero_audio_player/core/background/background_cubit.dart';
import 'package:mero_audio_player/core/background/background_repository.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/core/preferences/sort_preferences.dart';

Future<void> registerCoreModule(GetIt sl) async {
  await Hive.openBox(HiveBoxes.settings);
  await Hive.openBox(HiveBoxes.background);

  sl.registerLazySingleton<BackgroundRepository>(
    () => const BackgroundRepository(),
  );
  sl.registerLazySingleton<BackgroundCubit>(
    () => BackgroundCubit(sl<BackgroundRepository>()),
  );
  sl.registerLazySingleton<SortPreferences>(
    () => SortPreferences.fromHive(Hive.box(HiveBoxes.settings)),
  );
}
