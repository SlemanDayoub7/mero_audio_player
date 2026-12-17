import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/core/extensions/theme_extensions.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/core/widgets/app_gradient_background.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:mero_audio_player/features/audio_player/presentation/widgets/audio_widget.dart';
import 'package:mero_audio_player/features/audio_player/presentation/bloc/audio_player/audio_player_bloc.dart';
import 'package:mero_audio_player/features/audio_player/presentation/widgets/control_icon_widget.dart';
import 'package:mero_audio_player/gen/assets.gen.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';

class AudiosBottomSheet extends StatefulWidget {
  final List<AudioFile> audios;
  final int initialIndex;

  const AudiosBottomSheet({
    super.key,
    required this.audios,
    required this.initialIndex,
  });

  @override
  State<AudiosBottomSheet> createState() => _AudiosBottomSheetState();
}

class _AudiosBottomSheetState extends State<AudiosBottomSheet> {
  late ScrollController _scrollController;
  late List<AudioFile> _audios;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  late List<AudioFile> _filtered;

  @override
  void initState() {
    super.initState();
    _audios = List.from(widget.audios);
    _filtered = _audios;
    _scrollController = ScrollController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialIndex >= 0 && widget.initialIndex < _audios.length) {
        final itemHeight = 65.h;
        final targetPosition = widget.initialIndex * itemHeight;
        final currentPosition = _scrollController.position.pixels;

        final distance = (targetPosition - currentPosition).abs();

        final durationMs = distance.clamp(100, 500).toInt();

        _scrollController.animateTo(
          targetPosition,
          duration: Duration(milliseconds: durationMs),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _removeFromQueue(AudioFile audio) {
    context.read<AudioPlayerBloc>().add(RemoveFromQueue(audio));
    setState(() {
      _audios.removeWhere((a) => a.id == audio.id);
      _applyFilter();
    });
  }

  void _applyFilter() {
    final q = _query.trim().toLowerCase();
    _filtered =
        q.isEmpty
            ? _audios
            : _audios
                .where(
                  (a) =>
                      a.title.toLowerCase().contains(q) ||
                      (a.artist ?? '').toLowerCase().contains(q),
                )
                .toList();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _query = value;
      _applyFilter();
    });
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = context.onSurface;
    final muted = context.onSurfaceMuted;
    final accent = context.colors.primary;
    final playbackState = context.watch<AudioPlayerBloc>().state;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          AppGradientBackground(),
          SafeArea(
            top: false,
            child: Column(
              children: [
                Padding(
                  padding: context.paddingLow,
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: TextStyles.bodyLarge.copyWith(color: onSurface),
                    decoration: InputDecoration(
                      hintText: LocaleKeys.searchAudioFile.tr(),
                      hintStyle: TextStyles.bodyMedium.copyWith(color: muted),
                      prefixIcon: Icon(Icons.search, color: onSurface),
                      filled: true,
                      fillColor: context.surfaceTone,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20.r),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        vertical: 0,
                        horizontal: 10.w,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child:
                      _filtered.isEmpty
                          ? Center(
                            child: Text(
                              LocaleKeys.noResults.tr(),
                              style: TextStyles.displayMedium.copyWith(
                                color: onSurface,
                              ),
                            ),
                          )
                          : ListView.builder(
                            controller: _scrollController,
                            padding: context.paddingLow,
                            itemCount: _filtered.length,
                            itemBuilder: (context, index) {
                              final audio = _filtered[index];
                              final isCurrent =
                                  audio.id == playbackState.current?.id;
                              return Row(
                                children: [
                                  if (isCurrent)
                                    Assets.icons.play.svg(
                                      width: 15.sp,
                                      height: 15.sp,
                                      color: accent,
                                    ),
                                  Expanded(
                                    child: AudioWidget(
                                      showOptions: false,
                                      audio: audio,
                                      audios: _filtered,
                                      playSourceL: playbackState.playSource,
                                      playListName: playbackState.playlistName,
                                    ),
                                  ),
                                  ControlIconWidget(
                                    size: 25.sp,
                                    svgGenImage: Assets.icons.removeAll,
                                    onPressed: () => _removeFromQueue(audio),
                                  ),
                                ],
                              );
                            },
                          ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
