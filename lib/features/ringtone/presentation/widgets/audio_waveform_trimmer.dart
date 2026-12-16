import 'dart:math' as math;
import 'dart:ui' as ui show TextDirection;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';

class TrimSelection {
  final int startMs;
  final int endMs;

  const TrimSelection(this.startMs, this.endMs);
}

enum _DragMode { none, start, end, move }

String formatAudioTime(int ms, {bool showTenths = false}) {
  final totalMs = math.max(0, ms);
  final minutes = totalMs ~/ 60000;
  final seconds = (totalMs % 60000) ~/ 1000;
  final tenths = (totalMs % 1000) ~/ 100;
  final base =
      '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  return showTenths ? '$base.$tenths' : base;
}

class AudioWaveformTrimmer extends StatefulWidget {
  final List<double> peaks;
  final int durationMs;
  final int startMs;
  final int endMs;
  final int positionMs;
  final int minSelectionMs;
  final Color activeColor;
  final Color inactiveColor;
  final Color playheadColor;
  final ValueChanged<TrimSelection>? onChanged;
  final ValueChanged<TrimSelection>? onDragEnd;

  const AudioWaveformTrimmer({
    super.key,
    required this.peaks,
    required this.durationMs,
    required this.startMs,
    required this.endMs,
    required this.positionMs,
    required this.minSelectionMs,
    required this.activeColor,
    required this.inactiveColor,
    required this.playheadColor,
    this.onChanged,
    this.onDragEnd,
  });

  @override
  State<AudioWaveformTrimmer> createState() => _AudioWaveformTrimmerState();
}

class _AudioWaveformTrimmerState extends State<AudioWaveformTrimmer> {
  _DragMode _dragMode = _DragMode.none;
  double _grabOffsetMs = 0;
  int _dragInitialStartMs = 0;
  int _dragInitialEndMs = 0;
  double _dragInitialPointerMs = 0;

  int get _durationMs => math.max(1, widget.durationMs);

  int get _minSelectionMs => widget.minSelectionMs.clamp(1, _durationMs);

  int _clampInt(int value, int min, int max) {
    if (max < min) return min;
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  double _msToX(int ms, double width) => (ms / _durationMs) * width;

  int _xToMs(double x, double width) => ((x / width) * _durationMs).round();

  void _handleDragStart(DragStartDetails details, double width) {
    if (width <= 0) return;
    final dx = details.localPosition.dx;
    final startX = _msToX(widget.startMs, width);
    final endX = _msToX(widget.endMs, width);
    final distStart = (dx - startX).abs();
    final distEnd = (dx - endX).abs();
    final touchSlop = 32.w;
    final pointerMs = _xToMs(dx, width).toDouble();

    _dragInitialStartMs = widget.startMs;
    _dragInitialEndMs = widget.endMs;
    _dragInitialPointerMs = pointerMs;

    if (distStart <= touchSlop || distEnd <= touchSlop) {
      if (distStart <= distEnd) {
        _dragMode = _DragMode.start;
        _grabOffsetMs = pointerMs - widget.startMs;
      } else {
        _dragMode = _DragMode.end;
        _grabOffsetMs = pointerMs - widget.endMs;
      }
    } else if (dx > startX && dx < endX) {
      _dragMode = _DragMode.move;
    } else if (distStart <= distEnd) {
      _dragMode = _DragMode.start;
      _grabOffsetMs = pointerMs - widget.startMs;
    } else {
      _dragMode = _DragMode.end;
      _grabOffsetMs = pointerMs - widget.endMs;
    }
  }

  void _handleDragUpdate(DragUpdateDetails details, double width) {
    if (_dragMode == _DragMode.none || width <= 0) return;
    final pointerMs = _xToMs(details.localPosition.dx, width).toDouble();
    final minMs = _minSelectionMs;
    var newStart = widget.startMs;
    var newEnd = widget.endMs;

    switch (_dragMode) {
      case _DragMode.start:
        final maxStart = math.max(0, widget.endMs - minMs);
        newStart = _clampInt((pointerMs - _grabOffsetMs).round(), 0, maxStart);
        break;
      case _DragMode.end:
        final minEnd = math.min(_durationMs, widget.startMs + minMs);
        newEnd = _clampInt(
          (pointerMs - _grabOffsetMs).round(),
          minEnd,
          _durationMs,
        );
        break;
      case _DragMode.move:
        final length = _clampInt(
          _dragInitialEndMs - _dragInitialStartMs,
          minMs,
          _durationMs,
        );
        final deltaMs = (pointerMs - _dragInitialPointerMs).round();
        newStart = _clampInt(
          _dragInitialStartMs + deltaMs,
          0,
          _durationMs - length,
        );
        newEnd = newStart + length;
        break;
      case _DragMode.none:
        break;
    }

    if (newStart != widget.startMs || newEnd != widget.endMs) {
      widget.onChanged?.call(TrimSelection(newStart, newEnd));
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    if (_dragMode == _DragMode.none) return;
    _dragMode = _DragMode.none;
    widget.onDragEnd?.call(TrimSelection(widget.startMs, widget.endMs));
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.activeColor;
    final startMs = _clampInt(widget.startMs, 0, _durationMs);
    final endMs = _clampInt(widget.endMs, 0, _durationMs);
    final selectedMs = math.max(0, endMs - startMs);
    final positionMs = _clampInt(widget.positionMs, 0, _durationMs);

    return Directionality(
      textDirection: ui.TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final startX = _msToX(startMs, width);
                final endX = _msToX(endMs, width);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart:
                      (details) => _handleDragStart(details, width),
                  onHorizontalDragUpdate:
                      (details) => _handleDragUpdate(details, width),
                  onHorizontalDragEnd: _handleDragEnd,
                  onHorizontalDragCancel: () {
                    _dragMode = _DragMode.none;
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _WaveformPainter(
                            peaks: widget.peaks,
                            startFraction: startMs / _durationMs,
                            endFraction: endMs / _durationMs,
                            playheadFraction: positionMs / _durationMs,
                            activeColor: accent,
                            inactiveColor: widget.inactiveColor,
                            playheadColor: widget.playheadColor,
                          ),
                        ),
                      ),
                      Positioned(
                        left: startX - 4.w,
                        top: 0,
                        bottom: 0,
                        width: 8.w,
                        child: _TrimHandle(color: accent),
                      ),
                      Positioned(
                        left: endX - 4.w,
                        top: 0,
                        bottom: 0,
                        width: 8.w,
                        child: _TrimHandle(color: accent),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TrimTimeInfo(
                label: LocaleKeys.trimStart.tr(),
                value: formatAudioTime(startMs),
                alignment: CrossAxisAlignment.start,
              ),
              Expanded(
                child: _TrimTimeInfo(
                  label: LocaleKeys.selectedDuration.tr(),
                  value: formatAudioTime(selectedMs),
                  alignment: CrossAxisAlignment.center,
                  valueColor: accent,
                ),
              ),
              _TrimTimeInfo(
                label: LocaleKeys.trimEnd.tr(),
                value: formatAudioTime(endMs),
                alignment: CrossAxisAlignment.end,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrimTimeInfo extends StatelessWidget {
  final String label;
  final String value;
  final CrossAxisAlignment alignment;
  final Color? valueColor;

  const _TrimTimeInfo({
    required this.label,
    required this.value,
    required this.alignment,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyles.labelMedium.copyWith(color: Colors.white60),
        ),
        SizedBox(height: 2.h),
        Text(
          value,
          style: TextStyles.titleMedium.copyWith(
            color: valueColor ?? Colors.white,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _TrimHandle extends StatelessWidget {
  final Color color;

  const _TrimHandle({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 2.w,
          height: 22.h,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.35),
            borderRadius: BorderRadius.circular(2.r),
          ),
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> peaks;
  final double startFraction;
  final double endFraction;
  final double playheadFraction;
  final Color activeColor;
  final Color inactiveColor;
  final Color playheadColor;

  const _WaveformPainter({
    required this.peaks,
    required this.startFraction,
    required this.endFraction,
    required this.playheadFraction,
    required this.activeColor,
    required this.inactiveColor,
    required this.playheadColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final rect = Offset.zero & size;
    final clipRRect = RRect.fromRectAndRadius(rect, Radius.circular(16.r));
    canvas.drawRRect(
      clipRRect,
      Paint()..color = Colors.white.withOpacity(0.05),
    );

    final startX = startFraction.clamp(0.0, 1.0) * size.width;
    final endX = endFraction.clamp(0.0, 1.0) * size.width;

    canvas.save();
    canvas.clipRRect(clipRRect);
    canvas.drawRect(
      Rect.fromLTRB(startX, 0, endX, size.height),
      Paint()..color = activeColor.withOpacity(0.10),
    );

    if (peaks.isNotEmpty) {
      final count = peaks.length;
      final slot = size.width / count;
      final barWidth = math.max(2.0, slot * 0.62);
      final maxBarHeight = size.height * 0.72;
      final centerY = size.height / 2;
      final activePaint = Paint()..color = activeColor;
      final inactivePaint = Paint()..color = inactiveColor;

      for (var i = 0; i < count; i++) {
        final x = (i + 0.5) * slot;
        final peak = peaks[i].clamp(0.05, 1.0);
        final barHeight = math.max(4.0, peak * maxBarHeight);
        final barRect = Rect.fromLTWH(
          x - barWidth / 2,
          centerY - barHeight / 2,
          barWidth,
          barHeight,
        );
        final inSelection = x >= startX && x <= endX;
        canvas.drawRRect(
          RRect.fromRectAndRadius(barRect, Radius.circular(barWidth / 2)),
          inSelection ? activePaint : inactivePaint,
        );
      }
    }

    final playheadX = playheadFraction.clamp(0.0, 1.0) * size.width;
    final playheadPaint =
        Paint()
          ..color = playheadColor
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(playheadX, 4),
      Offset(playheadX, size.height - 4),
      playheadPaint,
    );
    final dotPaint = Paint()..color = playheadColor;
    canvas.drawCircle(Offset(playheadX, 5), 3.5, dotPaint);
    canvas.drawCircle(Offset(playheadX, size.height - 5), 3.5, dotPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.peaks != peaks ||
        oldDelegate.startFraction != startFraction ||
        oldDelegate.endFraction != endFraction ||
        oldDelegate.playheadFraction != playheadFraction ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor ||
        oldDelegate.playheadColor != playheadColor;
  }
}
