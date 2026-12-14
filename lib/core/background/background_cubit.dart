import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';

import 'package:mero_audio_player/core/background/background_repository.dart';
import 'package:mero_audio_player/core/background/background_settings.dart';

/// Single source of truth for the app background.
class BackgroundCubit extends Cubit<BackgroundSettings> {
  BackgroundCubit(this._repository) : super(BackgroundSettings.defaults);

  final BackgroundRepository _repository;

  void load() => emit(_repository.load());

  Future<void> selectColor(Color color) =>
      _update(state.copyWith(color: color));

  Future<void> selectImage(String path) =>
      _update(state.copyWith(imagePath: path));

  Future<void> selectLottie(String path) =>
      _update(state.copyWith(lottiePath: path));

  Future<void> _update(BackgroundSettings settings) async {
    emit(settings);
    await _repository.save(settings);
  }
}
