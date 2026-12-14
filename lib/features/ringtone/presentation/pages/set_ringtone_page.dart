import 'dart:io';
import 'package:easy_localization/easy_localization.dart' as es;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/core/widgets/app_gradient_background.dart';
import 'package:mero_audio_player/core/widgets/generic_app_bar.dart';
import 'package:mero_audio_player/core/widgets/generic_scaffold.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:mero_audio_player/features/ringtone/presentation/bloc/ringtone_bloc.dart';
import 'package:mero_audio_player/features/ringtone/presentation/bloc/ringtone_event.dart';
import 'package:mero_audio_player/features/ringtone/presentation/bloc/ringtone_state.dart';
import 'package:mero_audio_player/features/ringtone/presentation/widgets/wave_slider.dart';
import 'package:mero_audio_player/features/audio_player/presentation/widgets/control_icon_widget.dart';
import 'package:mero_audio_player/gen/assets.gen.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';
import 'package:ringtone_set_plus/ringtone_set_plus.dart';

class SetRingtonePage extends StatefulWidget {
  final AudioFile audioFile;
  const SetRingtonePage({super.key, required this.audioFile});

  @override
  State<SetRingtonePage> createState() => _SetRingtonePageState();
}

class _SetRingtonePageState extends State<SetRingtonePage> {
  double start = 0;
  double end = 0;
  bool loop = true;
  bool _isLoading = false;
  bool _isTrimming = false;

  static const platform = MethodChannel(
    'com.example.mero_audio_player/audio_trimmer',
  );

  Future<String?> _trimAudio(
    String inputPath,
    int startMs,
    int endMs,
    String fileName,
  ) async {
    try {
      final String? outputPath = await platform.invokeMethod('trimAudio', {
        'inputPath': inputPath,
        'startMs': startMs,
        'endMs': endMs,
        'name': fileName, // Ù‡Ù†Ø§ Ù†Ø±Ø³Ù„ Ø§Ù„Ø§Ø³Ù… Ø§Ù„Ø¬Ø¯ÙŠØ¯
      });
      return outputPath;
    } on PlatformException {
      return null;
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  // =======================
  // SET AS RINGTONE
  // =======================
  Future<void> _setAsRingtone() async {
    if (_isLoading || _isTrimming) return;
    if (start >= end) {
      _showSnackBar(LocaleKeys.startMustBeBeforeEnd.tr());
      return;
    }

    setState(() {
      _isLoading = true;
      _isTrimming = true;
    });

    try {
      final trimmedPath = await _trimAudio(
        widget.audioFile.data!,
        (start * 1000).round(),
        (end * 1000).round(),
        "name",
      );

      if (trimmedPath == null) {
        _showSnackBar(LocaleKeys.errorOccurred.tr());
        return;
      }

      final success = await RingtoneSet.setRingtoneFromFile(File(trimmedPath));

      if (!mounted) return;

      if (success) {
        Navigator.pop(context, true);
      } else {
        _showSnackBar(LocaleKeys.errorOccurred.tr());
      }

      final tempFile = File(trimmedPath);
      if (await tempFile.exists()) await tempFile.delete();
    } catch (_) {
      _showSnackBar(LocaleKeys.errorOccurred.tr());
    } finally {
      setState(() {
        _isLoading = false;
        _isTrimming = false;
      });
    }
  }

  // =======================
  // TRIM & SAVE AS
  // =======================
  Future<void> _trimAndSaveAs() async {
    if (_isLoading || _isTrimming) return;
    if (start >= end) {
      _showSnackBar(LocaleKeys.startMustBeBeforeEnd.tr());
      return;
    }

    // ðŸ”¹ Ask for file name
    final controller = TextEditingController();

    final fileName = await showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Save As'),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(hintText: 'Enter file name'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (controller.text.trim().isNotEmpty) {
                    Navigator.pop(context, controller.text.trim());
                  }
                },
                child: const Text('Save'),
              ),
            ],
          ),
    );

    if (fileName == null) return;

    setState(() {
      _isLoading = true;
      _isTrimming = true;
    });

    try {
      final trimmedPath = await _trimAudio(
        widget.audioFile.data!,
        (start * 1000).round(),
        (end * 1000).round(),
        fileName,
      );

      if (trimmedPath == null) {
        _showSnackBar(LocaleKeys.errorOccurred.tr());
        return;
      }

      await _saveWithMediaStore(trimmedPath);
      _showSnackBar('Saved successfully');
    } catch (e) {
      debugPrint('Failed to save trimmed audio: $e');
      _showSnackBar(LocaleKeys.errorOccurred.tr());
    } finally {
      setState(() {
        _isLoading = false;
        _isTrimming = false;
      });
    }
  }

  Future<void> _saveWithMediaStore(String trimmedPath) async {
    final mediaStore = MediaStore();

    await mediaStore.saveFile(
      tempFilePath: trimmedPath,
      dirType: DirType.audio, // Music folder
      dirName: DirName.music, // optional custom folder
    );
  }

  @override
  void initState() {
    start = 0;
    end = widget.audioFile.duration!.toDouble();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return GenericScaffold(
      appBar: GenericAppBar(title: LocaleKeys.setRingtone.tr()),
      body: Stack(
        children: [
          AppGradientBackground(),
          Container(color: Colors.white.withOpacity(0.1)),
          _isLoading || _isTrimming
              ? Center(
                child: Text(
                  LocaleKeys.setting_ringtone.tr(),
                  style: TextStyles.headlineLarge.copyWith(color: Colors.white),
                ),
              )
              : ListView(
                children: [
                  SizedBox(height: 50.h),
                  BlocBuilder<SetRingToneBloc, SetRingToneState>(
                    builder: (context, state) {
                      final bloc = context.read<SetRingToneBloc>();
                      final isPlaying = state is SetRingTonePlaying;
                      final currentPosition = state.position;

                      return Column(
                        children: [
                          WaveSlider(
                            positionTextColor: Colors.white,
                            currentProgress:
                                currentPosition.inMilliseconds / 1000,
                            backgroundColor: Colors.grey.shade300,
                            heightWaveSlider: 200.h,
                            widthWaveSlider: 0.98.sw,
                            duration:
                                (widget.audioFile.duration! / 1000).toDouble(),
                            callbackStart: (duration) {
                              setState(() => start = duration);
                              bloc.add(
                                RestartAudio(
                                  widget.audioFile.data!,
                                  start,
                                  end,
                                  loop: loop,
                                ),
                              );
                            },
                            callbackEnd: (duration) {
                              setState(() => end = duration);
                              bloc.add(
                                RestartAudio(
                                  widget.audioFile.data!,
                                  start,
                                  end,
                                  loop: loop,
                                ),
                              );
                            },
                          ),
                          Text(
                            "${currentPosition.inMinutes}:${(currentPosition.inSeconds % 60).toString().padLeft(2, '0')}",
                            style: TextStyles.titleLarge.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          ControlIconWidget(
                            size: 70.sp,
                            svgGenImage:
                                isPlaying
                                    ? Assets.icons.pause
                                    : Assets.icons.play,
                            onPressed: () {
                              isPlaying
                                  ? bloc.add(PauseAudio())
                                  : bloc.add(
                                    PlayAudio(
                                      widget.audioFile.data!,
                                      start,
                                      end,
                                      loop: loop,
                                    ),
                                  );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _setAsRingtone,
                        icon: const Icon(
                          Icons.ring_volume,
                          color: Colors.black87,
                        ),
                        label: Text(
                          'Set as Ringtone',
                          style: TextStyles.titleMedium.copyWith(
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      ElevatedButton.icon(
                        onPressed: _trimAndSaveAs,
                        icon: const Icon(Icons.cut, color: Colors.black87),
                        label: Text(
                          'Trim & Save As',
                          style: TextStyles.titleMedium.copyWith(
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
        ],
      ),
    );
  }
}
