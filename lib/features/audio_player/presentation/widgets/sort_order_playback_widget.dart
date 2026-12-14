import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/core/di/injection.dart';
import 'package:mero_audio_player/core/extensions/theme_extensions.dart';
import 'package:mero_audio_player/core/preferences/sort_preferences.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/features/music_library/presentation/bloc/audio_list/audio_list_bloc.dart';
import 'package:mero_audio_player/features/audio_player/presentation/bloc/audio_player/audio_player_bloc.dart';
import 'package:mero_audio_player/gen/assets.gen.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';
import 'package:on_audio_query/on_audio_query.dart';

class SortOrderPlaybackWidget extends StatefulWidget {
  final bool showSortOrder;

  const SortOrderPlaybackWidget({super.key, this.showSortOrder = true});

  @override
  State<SortOrderPlaybackWidget> createState() =>
      _SortOrderPlaybackWidgetState();
}

class _SortOrderPlaybackWidgetState extends State<SortOrderPlaybackWidget> {
  late final SortPreferences _preferences = sl<SortPreferences>();

  void _applySort() {
    setState(() {});
    context.read<AudioListBloc>().add(
      SortAudioList(_preferences.sortType, _preferences.orderType),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = context.onSurface;
    final dropdownBg = context.colors.surfaceContainerHighest;

    return Row(
      mainAxisAlignment:
          widget.showSortOrder
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.start,
      children: [
        context.emptySizedWidthLow,
        if (widget.showSortOrder) ...[
          SizedBox(
            width: 0.25.sw,
            child: DropdownButton<SongSortType>(
              dropdownColor: dropdownBg,
              value: _preferences.sortType,
              iconEnabledColor: onSurface,
              padding: EdgeInsets.zero,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              hint: Text(
                'ترتيب حسب',
                style: TextStyles.titleSmall.copyWith(color: onSurface),
                overflow: TextOverflow.ellipsis,
              ),
              items:
                  SongSortType.values.map((type) {
                    return DropdownMenuItem<SongSortType>(
                      value: type,
                      child: Text(
                        _sortLabel(type),
                        style: TextStyles.titleSmall.copyWith(color: onSurface),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
              onChanged: (newSort) {
                if (newSort == null) return;
                _preferences.setSortType(newSort);
                _applySort();
              },
            ),
          ),
          SizedBox(
            width: 0.25.sw,
            child: DropdownButton<OrderType>(
              dropdownColor: dropdownBg,
              value: _preferences.orderType,
              iconEnabledColor: onSurface,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              items:
                  OrderType.values.map((type) {
                    return DropdownMenuItem<OrderType>(
                      value: type,
                      child: Text(
                        type == OrderType.ASC_OR_SMALLER
                            ? LocaleKeys.ascending.tr()
                            : LocaleKeys.descending.tr(),
                        style: TextStyles.titleSmall.copyWith(color: onSurface),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
              onChanged: (newOrder) {
                if (newOrder == null) return;
                _preferences.setOrderType(newOrder);
                _applySort();
              },
            ),
          ),
        ],
        const PlaybackModeDropDown(),
        context.emptySizedWidthLow,
      ],
    );
  }

  String _sortLabel(SongSortType type) {
    switch (type) {
      case SongSortType.ARTIST:
        return LocaleKeys.artist.tr();
      case SongSortType.DATE_ADDED:
        return LocaleKeys.dateAdded.tr();
      case SongSortType.TITLE:
        return LocaleKeys.title.tr();
      case SongSortType.ALBUM:
        return LocaleKeys.album.tr();
      case SongSortType.DURATION:
        return LocaleKeys.duration.tr();
      case SongSortType.SIZE:
        return LocaleKeys.size.tr();
      case SongSortType.DISPLAY_NAME:
        return LocaleKeys.displayName.tr();
    }
  }
}

class PlaybackModeDropDown extends StatelessWidget {
  const PlaybackModeDropDown({super.key});

  @override
  Widget build(BuildContext context) {
    final onSurface = context.onSurface;
    final dropdownBg = context.colors.surfaceContainerHighest;

    return BlocBuilder<AudioPlayerBloc, AudioPlayerState>(
      builder: (context, state) {
        return SizedBox(
          width: 0.25.sw,
          child: DropdownButton<PlaybackMode>(
            value: state.playbackMode,
            underline: const SizedBox.shrink(),
            dropdownColor: dropdownBg,
            isExpanded: true,
            icon: switch (state.playbackMode) {
              PlaybackMode.shuffle => Assets.icons.shuffle.svg(
                color: onSurface,
              ),
              PlaybackMode.repeatOne => Assets.icons.repeateOne.svg(
                color: onSurface,
              ),
              PlaybackMode.repeatAll => Assets.icons.repeate.svg(
                color: onSurface,
              ),
            },
            items:
                PlaybackMode.values.map((type) {
                  return DropdownMenuItem<PlaybackMode>(
                    value: type,
                    child: Text(
                      _playbackLabel(type),
                      maxLines: 2,
                      style: TextStyles.titleSmall.copyWith(color: onSurface),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
            onChanged: (newPlaybackMode) {
              if (newPlaybackMode == null) return;
              context.read<AudioPlayerBloc>().add(
                TogglePlaybackMode(playbackMode: newPlaybackMode),
              );
            },
          ),
        );
      },
    );
  }

  String _playbackLabel(PlaybackMode mode) {
    switch (mode) {
      case PlaybackMode.repeatAll:
        return LocaleKeys.repeatAll.tr();
      case PlaybackMode.repeatOne:
        return LocaleKeys.repeatCurrent.tr();
      case PlaybackMode.shuffle:
        return LocaleKeys.shuffle.tr();
    }
  }
}
