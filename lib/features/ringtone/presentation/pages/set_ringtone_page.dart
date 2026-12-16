import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/core/widgets/app_gradient_background.dart';
import 'package:mero_audio_player/core/widgets/app_page_app_bar.dart';
import 'package:mero_audio_player/core/widgets/app_snack_bar.dart';
import 'package:mero_audio_player/core/widgets/generic_scaffold.dart';
import 'package:mero_audio_player/features/audio_player/presentation/bloc/audio_player/audio_player_bloc.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:mero_audio_player/features/ringtone/data/audio_trimmer_service.dart';
import 'package:mero_audio_player/features/ringtone/presentation/bloc/ringtone_bloc.dart';
import 'package:mero_audio_player/features/ringtone/presentation/bloc/ringtone_event.dart';
import 'package:mero_audio_player/features/ringtone/presentation/bloc/ringtone_state.dart';
import 'package:mero_audio_player/features/ringtone/presentation/widgets/audio_waveform_trimmer.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';

class SetRingtonePage extends StatefulWidget {
  final AudioFile audioFile;

  const SetRingtonePage({super.key, required this.audioFile});

  @override
  State<SetRingtonePage> createState() => _SetRingtonePageState();
}

class _SetRingtonePageState extends State<SetRingtonePage>
    with WidgetsBindingObserver {
  static const int _bucketCount = 120;
  static const int _preferredMinSelectionMs = 1000;

  final SetRingToneBloc _bloc = SetRingToneBloc();
  final AudioTrimmerService _service = AudioTrimmerService();

  int _durationMs = 0;
  int _startMs = 0;
  int _endMs = 0;
  List<double> _peaks = const [];
  bool _loadingWaveform = true;
  bool _loadFailed = false;
  bool _loop = true;
  bool _busy = false;
  String _busyMessage = '';
  String? _trimmedPath;
  int _trimmedStartMs = -1;
  int _trimmedEndMs = -1;
  bool _waitingForWriteSettings = false;
  ToneType? _pendingToneType;

  String? get _audioPath {
    final path = widget.audioFile.data;
    if (path == null || path.trim().isEmpty) return null;
    return path;
  }

  int get _minSelectionMs =>
      math.min(_preferredMinSelectionMs, math.max(1, _durationMs));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _durationMs = widget.audioFile.duration ?? 0;
    _endMs = _durationMs;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final playerBloc = context.read<AudioPlayerBloc>();
      if (playerBloc.state.isPlaying) {
        playerBloc.add(PauseAudio());
      }
      _loadWaveform();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bloc.close();
    unawaited(_cleanupTrimmedFile());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waitingForWriteSettings) {
      _waitingForWriteSettings = false;
      _handleWriteSettingsReturn();
    }
  }

  Future<void> _handleWriteSettingsReturn() async {
    final granted = await _service.hasWriteSettings();
    if (!mounted) return;
    final pending = _pendingToneType;
    _pendingToneType = null;
    if (granted && pending != null) {
      await _setTone(pending, checkPermission: false);
    } else if (!granted) {
      AppSnackBar.error(context, LocaleKeys.writeSettingsRequired.tr());
    }
  }

  Future<void> _loadWaveform() async {
    if (mounted) {
      setState(() {
        _loadingWaveform = true;
        _loadFailed = false;
      });
    }
    final path = _audioPath;
    if (path == null) {
      _applyLoadFailure();
      return;
    }
    final file = File(path);
    if (!await file.exists()) {
      _applyLoadFailure();
      return;
    }

    final data = await _service.analyzeWaveform(path, buckets: _bucketCount);
    if (!mounted) return;
    if (data == null || data.peaks.isEmpty) {
      _applyLoadFailure();
      return;
    }
    setState(() {
      _loadingWaveform = false;
      _loadFailed = false;
      _peaks = data.peaks;
      if (data.durationMs > 0) {
        _durationMs = data.durationMs;
      }
      if (_durationMs <= 0) {
        _durationMs = widget.audioFile.duration ?? 0;
      }
      _startMs = 0;
      _endMs = _durationMs;
    });
    _syncBoundsToBloc();
  }

  void _applyLoadFailure() {
    if (!mounted) return;
    setState(() {
      _loadingWaveform = false;
      _loadFailed = true;
      _peaks = const [];
      if (_durationMs <= 0) {
        _durationMs = widget.audioFile.duration ?? 0;
      }
      _startMs = 0;
      _endMs = _durationMs;
    });
  }

  Future<bool> _ensureStoragePermission() async {
    final sdk = await _service.getSdkInt();
    if (sdk == 0 || sdk >= 29) return true;
    var status = await Permission.storage.status;
    if (status.isGranted) return true;
    status = await Permission.storage.request();
    return status.isGranted;
  }

  void _syncBoundsToBloc() {
    final path = _audioPath;
    if (path == null) return;
    _bloc.add(
      UpdateBounds(url: path, startMs: _startMs, endMs: _endMs, loop: _loop),
    );
  }

  void _handleTrimmerChanged(TrimSelection selection) {
    if (_busy) return;
    setState(() {
      _startMs = selection.startMs;
      _endMs = selection.endMs;
    });
  }

  void _handleTrimmerDragEnd(TrimSelection selection) {
    if (_busy) return;
    setState(() {
      _startMs = selection.startMs;
      _endMs = selection.endMs;
    });
    _syncBoundsToBloc();
  }

  void _resetSelection() {
    if (_busy || _loadFailed || _durationMs <= 0) return;
    setState(() {
      _startMs = 0;
      _endMs = _durationMs;
    });
    _syncBoundsToBloc();
  }

  void _toggleLoop() {
    if (_busy) return;
    setState(() {
      _loop = !_loop;
    });
    _syncBoundsToBloc();
  }

  Future<void> _togglePreview() async {
    if (_busy || _loadingWaveform || _loadFailed || _durationMs <= 0) return;
    final path = _audioPath;
    if (path == null || !await File(path).exists()) {
      if (!mounted) return;
      AppSnackBar.error(context, LocaleKeys.previewPlaybackFailed.tr());
      return;
    }
    if (!mounted) return;
    if (_bloc.state.isPlaying) {
      _bloc.add(const PausePreview());
      return;
    }
    final playerBloc = context.read<AudioPlayerBloc>();
    if (playerBloc.state.isPlaying) {
      playerBloc.add(PauseAudio());
    }
    _bloc.add(
      PlayPreview(url: path, startMs: _startMs, endMs: _endMs, loop: _loop),
    );
  }

  bool _validateSelection() {
    if (_audioPath == null) {
      AppSnackBar.error(context, LocaleKeys.trimAudioUnavailable.tr());
      return false;
    }
    if (_durationMs <= 0 || _endMs <= _startMs) {
      AppSnackBar.error(context, LocaleKeys.trimFailed.tr());
      return false;
    }
    if (_endMs - _startMs < _minSelectionMs) {
      AppSnackBar.error(context, LocaleKeys.trimSelectionTooShort.tr());
      return false;
    }
    return true;
  }

  void _setBusy({required bool busy, String? message}) {
    if (!mounted) return;
    setState(() {
      _busy = busy;
      if (message != null) {
        _busyMessage = message;
      }
    });
  }

  String _sanitizeFileName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\\/:*?"<>|\r\n\t]'), '_').trim();
    if (cleaned.isEmpty) return 'MeroAudio';
    return cleaned.length > 48 ? cleaned.substring(0, 48) : cleaned;
  }

  Future<void> _cleanupTrimmedFile() async {
    final path = _trimmedPath;
    _trimmedPath = null;
    _trimmedStartMs = -1;
    _trimmedEndMs = -1;
    if (path == null) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  Future<String?> _ensureTrimmed() async {
    final path = _audioPath;
    if (path == null) return null;
    if (_trimmedPath != null &&
        _trimmedStartMs == _startMs &&
        _trimmedEndMs == _endMs) {
      final existing = File(_trimmedPath!);
      if (await existing.exists()) return _trimmedPath;
    }
    await _cleanupTrimmedFile();
    final result = await _service.trimAudio(
      inputPath: path,
      startMs: _startMs,
      endMs: _endMs,
      name: _sanitizeFileName(widget.audioFile.title),
    );
    if (result == null) return null;
    if (!mounted) {
      try {
        final file = File(result);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
      return null;
    }
    _trimmedPath = result;
    _trimmedStartMs = _startMs;
    _trimmedEndMs = _endMs;
    return result;
  }

  String _fileNameForTone(ToneType type) {
    final base = _sanitizeFileName(widget.audioFile.title);
    return switch (type) {
      ToneType.ringtone => '$base.wav',
      ToneType.alarm => '${base}_alarm.wav',
      ToneType.notification => '${base}_notification.wav',
    };
  }

  Future<void> _requestSetTone(ToneType type) async {
    if (_busy || !_validateSelection()) return;
    FocusScope.of(context).unfocus();
    _bloc.add(const PausePreview());
    final granted = await _service.hasWriteSettings();
    if (!mounted) return;
    if (!granted) {
      _pendingToneType = type;
      await _showWriteSettingsDialog();
      return;
    }
    await _setTone(type, checkPermission: false);
  }

  Future<void> _showWriteSettingsDialog() async {
    final open = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            LocaleKeys.writeSettingsTitle.tr(),
            style: TextStyles.titleLarge.copyWith(color: Colors.white),
          ),
          content: Text(
            LocaleKeys.writeSettingsMessage.tr(),
            style: TextStyles.bodyLarge.copyWith(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                LocaleKeys.cancel.tr(),
                style: const TextStyle(color: Colors.white70),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(LocaleKeys.openSettings.tr()),
            ),
          ],
        );
      },
    );
    if (!mounted) return;
    if (open == true) {
      _waitingForWriteSettings = true;
      final opened = await _service.openWriteSettings();
      if (!opened && mounted) {
        _waitingForWriteSettings = false;
        _pendingToneType = null;
        AppSnackBar.error(context, LocaleKeys.writeSettingsRequired.tr());
      }
    } else {
      _pendingToneType = null;
    }
  }

  Future<void> _setTone(ToneType type, {bool checkPermission = true}) async {
    if (_busy) return;
    if (checkPermission) {
      final granted = await _service.hasWriteSettings();
      if (!mounted) return;
      if (!granted) {
        _pendingToneType = type;
        await _showWriteSettingsDialog();
        return;
      }
    }
    if (!mounted || !_validateSelection()) return;
    final hasStorage = await _ensureStoragePermission();
    if (!mounted) return;
    if (!hasStorage) {
      AppSnackBar.error(context, LocaleKeys.storagePermissionRequired.tr());
      return;
    }

    _setBusy(busy: true, message: LocaleKeys.trimmingAudio.tr());
    String? trimmed;
    try {
      trimmed = await _ensureTrimmed();
    } catch (_) {
      trimmed = null;
    }
    if (!mounted) return;
    if (trimmed == null) {
      _setBusy(busy: false);
      AppSnackBar.error(context, LocaleKeys.trimFailed.tr());
      return;
    }

    _setBusy(busy: true, message: LocaleKeys.trimSettingTone.tr());
    final success = await _service.setDefaultTone(
      inputPath: trimmed,
      fileName: _fileNameForTone(type),
      type: type,
    );
    if (!mounted) return;
    _setBusy(busy: false);
    if (success) {
      final message = switch (type) {
        ToneType.ringtone => LocaleKeys.toneSetRingtoneSuccess.tr(),
        ToneType.alarm => LocaleKeys.toneSetAlarmSuccess.tr(),
        ToneType.notification => LocaleKeys.toneSetNotificationSuccess.tr(),
      };
      AppSnackBar.success(context, message);
    } else {
      AppSnackBar.error(context, LocaleKeys.toneSetFailed.tr());
    }
  }

  Future<void> _saveToMusic() async {
    if (_busy || !_validateSelection()) return;
    _bloc.add(const PausePreview());
    FocusScope.of(context).unfocus();
    final hasStorage = await _ensureStoragePermission();
    if (!mounted) return;
    if (!hasStorage) {
      AppSnackBar.error(context, LocaleKeys.storagePermissionRequired.tr());
      return;
    }
    final suggested = _sanitizeFileName(widget.audioFile.title);
    final fileName = await _askFileName(suggested);
    if (fileName == null || !mounted) return;

    _setBusy(busy: true, message: LocaleKeys.trimmingAudio.tr());
    String? trimmed;
    try {
      trimmed = await _ensureTrimmed();
    } catch (_) {
      trimmed = null;
    }
    if (!mounted) return;
    if (trimmed == null) {
      _setBusy(busy: false);
      AppSnackBar.error(context, LocaleKeys.trimFailed.tr());
      return;
    }

    _setBusy(busy: true, message: LocaleKeys.trimSavingAudio.tr());
    final savedUri = await _service.saveToMusic(
      inputPath: trimmed,
      fileName: '$fileName.wav',
    );
    if (!mounted) return;
    _setBusy(busy: false);
    if (savedUri != null && savedUri.isNotEmpty) {
      AppSnackBar.success(context, LocaleKeys.saveTrimmedSuccess.tr());
    } else {
      AppSnackBar.error(context, LocaleKeys.saveTrimmedFailed.tr());
    }
  }

  Future<String?> _askFileName(String suggestedName) async {
    final controller = TextEditingController(text: suggestedName);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void submit() {
              final name = controller.text.trim();
              if (name.isEmpty) {
                setDialogState(() {
                  errorText = LocaleKeys.trimFileNameRequired.tr();
                });
                return;
              }
              Navigator.pop(dialogContext, _sanitizeFileName(name));
            }

            return AlertDialog(
              title: Text(
                LocaleKeys.trimSaveDialogTitle.tr(),
                style: TextStyles.titleLarge.copyWith(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    LocaleKeys.trimSaveDialogDescription.tr(),
                    style: TextStyles.bodyMedium.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  SizedBox(height: 14.h),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => submit(),
                    style: TextStyles.bodyLarge.copyWith(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: LocaleKeys.trimFileNameLabel.tr(),
                      suffixText: '.wav',
                      errorText: errorText,
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    LocaleKeys.cancel.tr(),
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
                FilledButton(
                  onPressed: submit,
                  child: Text(LocaleKeys.save.tr()),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return BlocProvider.value(
      value: _bloc,
      child: GenericScaffold(
        appBar: AppPageAppBar(
          title: LocaleKeys.trimAudioTitle.tr(),
          centerTitle: true,
        ),
        background: const AppGradientBackground(),
        body: Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 28.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTrackCard(),
                    SizedBox(height: 16.h),
                    _buildWaveformSection(accent),
                    SizedBox(height: 16.h),
                    BlocBuilder<SetRingToneBloc, SetRingToneState>(
                      builder:
                          (context, state) =>
                              _buildPlaybackCard(context, state, accent),
                    ),
                    SizedBox(height: 20.h),
                    _buildActions(context, accent),
                  ],
                ),
              ),
            ),
            if (_busy) _buildBusyOverlay(context, accent),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackCard() {
    final rawTitle = widget.audioFile.title.trim();
    final title = rawTitle.isEmpty ? LocaleKeys.audio.tr() : rawTitle;
    final artist = widget.audioFile.artist?.trim() ?? '';
    final durationLabel =
        _durationMs > 0
            ? formatAudioTime(_durationMs)
            : widget.audioFile.formattedDuration;

    return _GlassCard(
      padding: EdgeInsets.all(14.w),
      child: Row(
        children: [
          Container(
            width: 46.w,
            height: 46.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.10),
            ),
            child: Icon(
              Icons.music_note_rounded,
              color: Colors.white.withOpacity(0.9),
              size: 24.sp,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.titleMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (artist.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.bodyMedium.copyWith(
                      color: Colors.white60,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Text(
              durationLabel,
              style: TextStyles.labelMedium.copyWith(
                color: Colors.white70,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaveformSection(Color accent) {
    final canReset =
        _durationMs > 0 && (_startMs != 0 || _endMs != _durationMs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                LocaleKeys.trimSelectRange.tr(),
                style: TextStyles.titleMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: canReset && !_busy ? _resetSelection : null,
              style: TextButton.styleFrom(
                foregroundColor: accent,
                disabledForegroundColor: Colors.white30,
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(Icons.restart_alt_rounded, size: 18.sp),
              label: Text(
                LocaleKeys.trimResetSelection.tr(),
                style: TextStyles.labelLarge,
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        _GlassCard(
          padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 12.h),
          child: SizedBox(
            height: 152.h,
            child:
                _loadingWaveform
                    ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 26.w,
                            height: 26.w,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: accent,
                            ),
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            LocaleKeys.trimAnalyzingWaveform.tr(),
                            style: TextStyles.bodyMedium.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    )
                    : _loadFailed
                    ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: Colors.white54,
                            size: 30.sp,
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            LocaleKeys.trimLoadFailed.tr(),
                            textAlign: TextAlign.center,
                            style: TextStyles.bodyMedium.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          TextButton.icon(
                            onPressed: _loadWaveform,
                            style: TextButton.styleFrom(
                              foregroundColor: accent,
                            ),
                            icon: Icon(Icons.refresh_rounded, size: 18.sp),
                            label: Text(
                              LocaleKeys.retry.tr(),
                              style: TextStyles.labelLarge,
                            ),
                          ),
                        ],
                      ),
                    )
                    : BlocBuilder<SetRingToneBloc, SetRingToneState>(
                      builder: (context, state) {
                        final rawPos = state.position.inMilliseconds;
                        final positionMs =
                            rawPos < _startMs
                                ? _startMs
                                : (rawPos > _endMs ? _endMs : rawPos);
                        return AudioWaveformTrimmer(
                          peaks: _peaks,
                          durationMs: math.max(1, _durationMs),
                          startMs: _startMs,
                          endMs: _endMs,
                          positionMs: positionMs,
                          minSelectionMs: _minSelectionMs,
                          activeColor: accent,
                          inactiveColor: Colors.white.withOpacity(0.26),
                          playheadColor: Colors.white,
                          onChanged: _handleTrimmerChanged,
                          onDragEnd: _handleTrimmerDragEnd,
                        );
                      },
                    ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaybackCard(
    BuildContext context,
    SetRingToneState state,
    Color accent,
  ) {
    final isPlaying = state.isPlaying;
    final selectedMs = math.max(0, _endMs - _startMs);
    final rawElapsed = state.position.inMilliseconds - _startMs;
    final elapsedMs =
        rawElapsed < 0
            ? 0
            : (rawElapsed > selectedMs ? selectedMs : rawElapsed);
    final ready =
        !_loadingWaveform && !_loadFailed && _durationMs > 0 && !_busy;

    return _GlassCard(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _LoopToggle(
            enabled: _loop,
            accent: accent,
            onTap: ready ? _toggleLoop : null,
          ),
          _PlayButton(
            isPlaying: isPlaying,
            accent: accent,
            onAccent: Theme.of(context).colorScheme.onPrimary,
            onTap: ready ? _togglePreview : null,
          ),
          _PreviewTime(
            elapsed: formatAudioTime(elapsedMs),
            selected: formatAudioTime(selectedMs),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context, Color accent) {
    final enabled =
        !_busy && !_loadingWaveform && !_loadFailed && _durationMs > 0;
    final onAccent = Theme.of(context).colorScheme.onPrimary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 54.h,
          child: FilledButton.icon(
            onPressed:
                enabled ? () => _requestSetTone(ToneType.ringtone) : null,
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: onAccent,
              disabledBackgroundColor: Colors.white12,
              disabledForegroundColor: Colors.white38,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.r),
              ),
            ),
            icon: Icon(Icons.ring_volume_rounded, size: 22.sp),
            label: Text(
              LocaleKeys.trimSetAsRingtone.tr(),
              style: TextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            Expanded(
              child: _SecondaryActionButton(
                icon: Icons.alarm_rounded,
                label: LocaleKeys.trimSetAsAlarm.tr(),
                onTap: enabled ? () => _requestSetTone(ToneType.alarm) : null,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _SecondaryActionButton(
                icon: Icons.notifications_active_rounded,
                label: LocaleKeys.trimSetAsNotification.tr(),
                onTap:
                    enabled
                        ? () => _requestSetTone(ToneType.notification)
                        : null,
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        SizedBox(
          height: 50.h,
          child: OutlinedButton.icon(
            onPressed: enabled ? _saveToMusic : null,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withOpacity(0.28)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.r),
              ),
            ),
            icon: Icon(Icons.library_music_rounded, size: 20.sp),
            label: Text(
              LocaleKeys.trimSaveToMusic.tr(),
              style: TextStyles.titleSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBusyOverlay(BuildContext context, Color accent) {
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: ColoredBox(
          color: Colors.black.withOpacity(0.55),
          child: Center(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 20.h),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 28.w,
                    height: 28.w,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: accent,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    _busyMessage,
                    textAlign: TextAlign.center,
                    style: TextStyles.bodyLarge.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _GlassCard({required this.child, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: Colors.white.withOpacity(0.09)),
      ),
      child: child,
    );
  }
}

class _LoopToggle extends StatelessWidget {
  final bool enabled;
  final Color accent;
  final VoidCallback? onTap;

  const _LoopToggle({
    required this.enabled,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        onTap == null ? Colors.white24 : (enabled ? accent : Colors.white54);
    return Semantics(
      button: true,
      selected: enabled,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.repeat_rounded, color: color, size: 24.sp),
              SizedBox(height: 2.h),
              Text(
                LocaleKeys.trimLoop.tr(),
                style: TextStyles.labelMedium.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  final bool isPlaying;
  final Color accent;
  final Color onAccent;
  final VoidCallback? onTap;

  const _PlayButton({
    required this.isPlaying,
    required this.accent,
    required this.onAccent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: onTap == null ? Colors.white24 : accent,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 62.w,
          height: 62.w,
          child: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: 34.sp,
            color: onTap == null ? Colors.white54 : onAccent,
          ),
        ),
      ),
    );
  }
}

class _PreviewTime extends StatelessWidget {
  final String elapsed;
  final String selected;

  const _PreviewTime({required this.elapsed, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          elapsed,
          style: TextStyles.titleMedium.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          '/ $selected',
          style: TextStyles.labelMedium.copyWith(
            color: Colors.white60,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SecondaryActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _SecondaryActionButton({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: Colors.white.withOpacity(enabled ? 0.08 : 0.04),
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Container(
          height: 50.h,
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: Colors.white.withOpacity(enabled ? 0.16 : 0.06),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18.sp,
                color: enabled ? Colors.white : Colors.white38,
              ),
              SizedBox(width: 6.w),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyles.labelLarge.copyWith(
                      color: enabled ? Colors.white : Colors.white38,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
