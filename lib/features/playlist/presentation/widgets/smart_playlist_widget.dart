import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/core/extensions/theme_extensions.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/features/playlist/domain/entities/smart_playlist/smart_playlist.dart';
import 'package:mero_audio_player/features/playlist/presentation/pages/smart_playlist_detail_page.dart';
import 'package:mero_audio_player/gen/assets.gen.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';

class SmartPlaylistWidget extends StatelessWidget {
  const SmartPlaylistWidget({super.key, required this.smartPlaylist});

  final SmartPlaylist smartPlaylist;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SmartPlaylistDetailPage(smartPlaylist: smartPlaylist),
          ),
        );
      },
      child: Row(
        children: [
          _icon,
          context.emptySizedWidthLow,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _displayName,
                  maxLines: 1,
                  style: TextStyles.titleLarge.copyWith(color: Colors.white),
                ),
                Text(
                  '${smartPlaylist.audios.length} ${LocaleKeys.song.tr()}',
                  style: TextStyles.titleMedium.copyWith(color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget get _icon {
    switch (smartPlaylist.type) {
      case SmartPlaylistType.mostPlayed:
        return Assets.icons.favoriteList.svg(
          height: 50.h,
          width: 50.w,
          color: Colors.white,
        );
      case SmartPlaylistType.recentlyAdded:
        return Assets.icons.playlist.svg(
          height: 50.h,
          width: 50.w,
          color: Colors.white,
        );
      case SmartPlaylistType.genre:
        return Assets.icons.musicNote.svg(
          height: 50.h,
          width: 50.w,
          color: Colors.white,
        );
    }
  }

  String get _displayName {
    if (smartPlaylist.type == SmartPlaylistType.mostPlayed) {
      return LocaleKeys.most_played.tr();
    } else if (smartPlaylist.type == SmartPlaylistType.recentlyAdded) {
      return LocaleKeys.recently_added.tr();
    }
    return smartPlaylist.name;
  }
}