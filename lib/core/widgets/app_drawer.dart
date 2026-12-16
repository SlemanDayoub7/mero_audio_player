import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/core/background/background_cubit.dart';
import 'package:mero_audio_player/core/constants/app_constants.dart';
import 'package:mero_audio_player/core/localization/languages.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/gen/assets.gen.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';

class AppDrawer extends StatelessWidget {
  final Function()? onChangeBackground;
  final Function()? onPrivacyPolicy;
  final Function()? onAboutUs;

  const AppDrawer({
    super.key,
    this.onChangeBackground,
    this.onPrivacyPolicy,
    this.onAboutUs,
  });

  @override
  Widget build(BuildContext context) {
    final background = context.watch<BackgroundCubit>().state.color;

    return Drawer(
      child: Container(
        width: 0.8.sw,
        color: background,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 16.w),
            child: Column(
              spacing: 20.h,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 24.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(100.r),
                      child: Assets.images.logo.image(
                        width: 100.w,
                        height: 100.w,
                      ),
                    ),
                    Text(
                      AppConstants.appTitle,
                      style: TextStyles.titleLarge.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                const CompactLanguageDropdown(),
                _DrawerItem(
                  icon: Icons.format_paint,
                  label: LocaleKeys.changeBackground.tr(),
                  onTap: onChangeBackground,
                ),
                _DrawerItem(
                  icon: Icons.privacy_tip,
                  label: LocaleKeys.privacyPolicy.tr(),
                  onTap: onPrivacyPolicy,
                ),
                _DrawerItem(
                  icon: Icons.info,
                  label: LocaleKeys.aboutUs.tr(),
                  onTap: onAboutUs,
                ),
                const Spacer(),
                Padding(
                  padding: EdgeInsets.only(bottom: 20.h),
                  child: Text(
                    '© 2025 ${AppConstants.developerName}',
                    style: TextStyles.displayMedium.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Function()? onTap;

  const _DrawerItem({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 24.sp, color: Colors.white),
          SizedBox(width: 20.w),
          Expanded(
            child: Text(
              label,
              style: TextStyles.titleLarge.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
