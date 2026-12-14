import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mero_audio_player/core/extensions/theme_extensions.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:mero_audio_player/features/playlist/presentation/bloc/playlist_bloc.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';

Future<void> showCreatePlaylistDialog(
  BuildContext context,
  Set<AudioFile> selectedAudios,
) async {
  final nameController = TextEditingController();
  final playlistBloc = context.read<PlaylistBloc>();
  return await showDialog(
    context: context,
    builder: (dialogContext) {
      final onSurface = dialogContext.onSurface;
      return AlertDialog(
        title: Text(
          LocaleKeys.playlistName.tr(),
          style: TextStyles.titleLarge.copyWith(color: onSurface),
        ),

        content: TextField(
          cursorColor: dialogContext.colors.primary,
          controller: nameController,
          style: TextStyles.titleMedium.copyWith(color: onSurface),
          maxLength: 40,
          inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'0'))],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              LocaleKeys.cancel.tr(),
              style: TextStyles.titleLarge.copyWith(color: onSurface),
            ),
          ),
          TextButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                playlistBloc.add(CreatePlaylist(name));
                for (var audio in selectedAudios) {
                  playlistBloc.add(AddAudioToPlaylist(name, audio));
                }
                playlistBloc.add(LoadPlaylists());

                Navigator.pop(dialogContext); // Close dialog
                Navigator.pop(dialogContext); // Go back to previous page
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      LocaleKeys.playlistCreated.tr() + ': ' + name,
                    ),
                  ),
                );
              }
            },
            child: Text(
              LocaleKeys.create.tr(),
              style: TextStyles.titleLarge.copyWith(color: onSurface),
            ),
          ),
        ],
      );
    },
  );
}

Future<bool> showConfirmationDialog(
  BuildContext context,
  String message,
) async {
  return await showDialog<bool>(
        context: context,

        builder: (BuildContext dialogContext) {
          final onSurface = dialogContext.onSurface;
          return AlertDialog(
            title: Text(
              LocaleKeys.confirm.tr(),
              style: TextStyles.titleLarge.copyWith(color: onSurface),
            ),
            content: Text(
              message,
              style: TextStyles.titleLarge.copyWith(color: onSurface),
            ),
            actions: <Widget>[
              TextButton(
                child: Text(
                  LocaleKeys.cancel.tr(),
                  style: TextStyles.titleLarge.copyWith(color: onSurface),
                ),
                onPressed: () {
                  Navigator.of(dialogContext).pop(false);
                },
              ),
              TextButton(
                child: Text(
                  LocaleKeys.ok.tr(),
                  style: TextStyles.titleLarge.copyWith(color: onSurface),
                ),
                onPressed: () {
                  Navigator.of(dialogContext).pop(true);
                },
              ),
            ],
          );
        },
      ) ??
      false; // إذا أغلق المستخدم النافذة بدون اختيار
}

Future<void> confirmAndExecute({
  required BuildContext context,
  bool showSuccess = true,
  required String confirmMessage,
  required Future<void> Function() action,
  required String successMessage,
  required String errorMessage,
}) async {
  bool confirmed = await showConfirmationDialog(context, confirmMessage);

  if (confirmed) {
    try {
      await action();
      if (!context.mounted) return;
      if (showSuccess)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  }
}
