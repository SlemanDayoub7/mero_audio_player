import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mero_audio_player/core/extensions/theme_extensions.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';

class SpeedDropdown extends StatelessWidget {
  final double currentSpeed;
  final ValueChanged<double> onChanged;

  const SpeedDropdown({
    Key? key,
    required this.currentSpeed,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    final onSurface = context.onSurface;

    return DropdownButton<double>(
      underline: SizedBox.shrink(),
      icon: SizedBox.shrink(),
      padding: EdgeInsets.zero,
      selectedItemBuilder: (context) {
        return speeds.map((speed) {
          return Container(
            padding: EdgeInsets.all(4.r),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(width: 0.5.r, color: onSurface),
            ),
            child: Center(
              child: Text(
                '${speed}x',
                style: TextStyles.titleSmall.copyWith(color: onSurface),
              ),
            ),
          );
        }).toList();
      },
      value: currentSpeed,
      items:
          speeds.map((speed) {
            return DropdownMenuItem<double>(
              value: speed,
              child: Text(
                '${speed}x',
                style: TextStyles.titleSmall.copyWith(color: onSurface),
              ),
            );
          }).toList(),
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}
