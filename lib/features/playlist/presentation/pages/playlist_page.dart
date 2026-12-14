import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mero_audio_player/core/extensions/theme_extensions.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/core/widgets/app_circular_progress_indicator.dart';
import 'package:mero_audio_player/core/widgets/app_error_text.dart';
import 'package:mero_audio_player/core/di/injection.dart';
import 'package:mero_audio_player/features/music_library/presentation/bloc/audio_list/audio_list_bloc.dart';
import 'package:mero_audio_player/features/playlist/domain/usecases/build_smart_playlists.dart';
import 'package:mero_audio_player/features/playlist/presentation/pages/add_to_playlist_page.dart';
import 'package:mero_audio_player/features/playlist/presentation/widgets/playlist_widget.dart';
import 'package:mero_audio_player/features/playlist/presentation/widgets/smart_playlist_widget.dart';
import 'package:mero_audio_player/features/audio_player/presentation/widgets/search_field.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';
import '../bloc/playlist_bloc.dart';

class PlaylistPage extends StatelessWidget {
  const PlaylistPage({super.key});

  @override
  Widget build(BuildContext context) {
    final TextEditingController controller = TextEditingController();
    final ScrollController scrollController = ScrollController();
    return Column(
      children: [
        Row(
          children: [
            context.emptySizedWidthLow,
            Expanded(
              flex: 2,
              child: SearchField(
                controller: controller,
                hintText: LocaleKeys.searchPlaylist.tr(),
                onChanged: (query) {
                  context.read<PlaylistBloc>().add(SearchPlaylist(query));
                },
              ),
            ),

            Expanded(child: CreatePlaylistIcon()),
            context.emptySizedWidthLow,
          ],
        ),

        Expanded(
          child: BlocBuilder<PlaylistBloc, PlaylistState>(
            builder: (context, state) {
              if (state is PlaylistLoading) {
                return AppCircularProgressIndicator();
              } else if (state is PlaylistLoaded) {
                final playlists = state.playlists;
                final smartPlaylists = sl<BuildSmartPlaylists>()(
                  context.read<AudioListBloc>().fullList,
                );
                if (playlists.isEmpty && smartPlaylists.isEmpty) {
                  return Center(
                    child: Text(
                      LocaleKeys.noPlaylists.tr(),
                      style: TextStyles.displayMedium.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  );
                }
                return ListView(
                  controller: scrollController,
                  padding: context.paddingMedium,
                  children: [
                    if (smartPlaylists.isNotEmpty) ...[
                      Text(
                        LocaleKeys.most_played.tr(),
                        style: TextStyles.titleLarge.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                      context.emptySizedHeightLow,
                      ...smartPlaylists.map(
                        (sp) => Column(
                          children: [
                            SmartPlaylistWidget(smartPlaylist: sp),
                            context.emptySizedHeightLow,
                          ],
                        ),
                      ),
                      SizedBox(height: 16.h),
                    ],
                    if (playlists.isNotEmpty) ...[
                      Text(
                        LocaleKeys.playlists.tr(),
                        style: TextStyles.titleLarge.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                      context.emptySizedHeightLow,
                      ...playlists.map(
                        (pw) => Column(
                          children: [
                            PlaylistWidget(playlist: pw),
                            context.emptySizedHeightLow,
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              } else if (state is PlaylistError) {
                return AppErrorText(errorMessage: state.message);
              } else {
                return const SizedBox.shrink();
              }
            },
          ),
        ),
      ],
    );
  }
}
