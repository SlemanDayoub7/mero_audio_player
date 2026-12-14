import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive/hive.dart';

import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/core/extensions/theme_extensions.dart';
import 'package:mero_audio_player/core/localization/languages.dart';
import 'package:mero_audio_player/core/themes/app_theme.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';

import 'package:mero_audio_player/features/settings/presentation/pages/change_background/change_background_page.dart';
import 'package:mero_audio_player/gen/assets.gen.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';

class AppDrawer extends StatelessWidget {
  final Function()? onChangeBackground;
  final Function()? onChangeLanguage;
  final Function()? onPrivacyPolicy;
  final Function()? onAboutUs;

  const AppDrawer({
    Key? key,
    this.onChangeBackground,
    this.onChangeLanguage,
    this.onPrivacyPolicy,
    this.onAboutUs,
  }) : super(key: key);

  Future<void> _toggleThemeMode() async {
    final isDark = themeModeNotifier.value == ThemeMode.dark;
    themeModeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
    final box = Hive.box(HiveBoxes.settings);
    await box.put(
      HiveBoxes.themeMode,
      themeModeNotifier.value == ThemeMode.dark ? 'dark' : 'light',
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.colors.primary;
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark;
        return Drawer(
          child: Container(
            width: 0.8.sw,
            decoration: BoxDecoration(
              gradient: gradientFromColor(
                globalBackgroundColor ?? Colors.black,
              ),
            ),
            padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 16.w),
            child: Column(
              spacing: 18.h,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 24.h),
                Center(
                  child: Container(
                    padding: EdgeInsets.all(14.r),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.08),
                      border: Border.all(
                        color: accent.withOpacity(0.4),
                        width: 2,
                      ),
                    ),
                    child: Assets.images.logo.image(
                      width: 96.w,
                      height: 96.w,
                    ),
                  ),
                ),
                SizedBox(height: 4.h),
                Center(
                  child: Text(
                    'Mero Audio Player',
                    style: TextStyles.titleLarge.copyWith(color: Colors.white),
                  ),
                ),
                SizedBox(height: 6.h),

                _DrawerItem(
                  icon: Icons.photo_library_outlined,
                  label: LocaleKeys.changeBackground.tr(),
                  onTap: onChangeBackground,
                ),
                _DrawerItem(
                  icon: Icons.privacy_tip_outlined,
                  label: LocaleKeys.privacyPolicy.tr(),
                  onTap: onPrivacyPolicy,
                ),
                _DrawerItem(
                  icon: Icons.info_outline,
                  label: LocaleKeys.aboutUs.tr(),
                  onTap: onAboutUs,
                ),

                Spacer(),

                // مبدّل الوضع الفاتح/الداكن
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isDark ? Icons.dark_mode : Icons.light_mode,
                        color: Colors.white,
                        size: 22.sp,
                      ),
                      SizedBox(width: 14.w),
                      Expanded(
                        child: Text(
                          isDark ? 'الوضع الداكن' : 'الوضع الفاتح',
                          style: TextStyles.bodyLarge.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Switch(
                        value: !isDark,
                        onChanged: (_) => _toggleThemeMode(),
                      ),
                    ],
                  ),
                ),

                Center(
                  child: CompactLanguageDropdown(),
                ),

                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: Center(
                    child: Text(
                      "© 2025 SLEMAN DAYOUB",
                      style: TextStyles.bodySmall.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Function()? onTap;
  const _DrawerItem({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22.sp, color: Colors.white),
            SizedBox(width: 14.w),
            Expanded(
              child: Text(
                label,
                style: TextStyles.titleMedium.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
