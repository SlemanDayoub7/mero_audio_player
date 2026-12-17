import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';

import 'package:mero_audio_player/core/background/background_cubit.dart';
import 'package:mero_audio_player/core/background/background_settings.dart';
import 'package:mero_audio_player/core/performance/device_performance.dart';
import 'package:mero_audio_player/core/themes/app_gradients.dart';
import 'package:mero_audio_player/core/themes/app_spacing.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/core/widgets/app_page_app_bar.dart';
import 'package:mero_audio_player/core/widgets/generic_scaffold.dart';
import 'package:mero_audio_player/features/music_library/presentation/bloc/album_list/album_list_bloc.dart';
import 'package:mero_audio_player/features/music_library/presentation/bloc/artist_list/artist_list_bloc.dart';
import 'package:mero_audio_player/features/music_library/presentation/bloc/audio_list/audio_list_bloc.dart';
import 'package:mero_audio_player/features/playlist/presentation/bloc/playlist_bloc.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';

class ChangeBackgroundPage extends StatefulWidget {
  const ChangeBackgroundPage({super.key});

  @override
  State<ChangeBackgroundPage> createState() => _ChangeBackgroundPageState();
}

class _ChangeBackgroundPageState extends State<ChangeBackgroundPage> {
  static const List<Color> _colors = [
    Color(0xFF121212),
    Color(0xFF003366),
    Color(0xFF004225),
    Color(0xFF8B0000),
    Color(0xFF4B0082),
    Color(0xFFCC5500),
    Color(0xFF555500),
    Color(0xFF660099),
  ];

  static const List<String> _lottieAssets = [
    'assets/lottie/Decent Soundwaves.json',
    'assets/lottie/Sound Animation.json',
    'assets/lottie/Decent Soundwaves white.json',
  ];

  final List<String> _images = [BackgroundSettings.defaultImagePath];

  @override
  void initState() {
    super.initState();
    final savedImage = context.read<BackgroundCubit>().state.imagePath;
    if (savedImage.isNotEmpty && !_images.contains(savedImage)) {
      _images.add(savedImage);
    }
  }

  Future<void> _pickDeviceImage() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image == null || !mounted) return;

    setState(() {
      if (!_images.contains(image.path)) _images.add(image.path);
    });
    await context.read<BackgroundCubit>().selectImage(image.path);
  }

  void _close() {
    context.read<PlaylistBloc>().add(LoadPlaylists());
    context.read<ArtistListBloc>().add(FetchArtistList());
    context.read<AudioListBloc>().add(FetchAudioList());
    context.read<AlbumListBloc>().add(FetchAlbumList());
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<BackgroundCubit>().state;

    return WillPopScope(
      onWillPop: () async {
        _close();
        return false;
      },
      child: GenericScaffold(
        appBar: AppPageAppBar(title: LocaleKeys.changeBackground.tr()),
        background: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image:
                  settings.imagePath.contains('assets')
                      ? AssetImage(settings.imagePath)
                      : FileImage(File(settings.imagePath)),
              fit: BoxFit.cover,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              gradient: AppGradients.background(settings.color),
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: AppInsets.backgroundPicker,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(LocaleKeys.selectColor.tr()),
              SizedBox(height: 12.h),
              _ColorPicker(
                colors: _colors,
                selectedColor: settings.color,
                onSelected:
                    (color) =>
                        context.read<BackgroundCubit>().selectColor(color),
              ),
              SizedBox(height: 24.h),
              _SectionTitle(LocaleKeys.selectImage.tr()),
              SizedBox(height: 12.h),
              _ImageGrid(
                images: _images,
                selectedImage: settings.imagePath,
                onSelected:
                    (path) => context.read<BackgroundCubit>().selectImage(path),
              ),
              SizedBox(height: 16.h),
              Center(
                child: ElevatedButton.icon(
                  onPressed: _pickDeviceImage,
                  icon: const Icon(Icons.photo_library, color: Colors.white),
                  label: Text(
                    LocaleKeys.selectImageFromDevice.tr(),
                    style: TextStyles.bodyLarge.copyWith(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    padding: EdgeInsets.symmetric(
                      horizontal: 24.w,
                      vertical: 12.h,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 24.h),
              _SectionTitle(LocaleKeys.select_player_background.tr()),
              SizedBox(height: 12.h),
              _LottiePicker(
                assets: _lottieAssets,
                selected: settings.lottiePath,
                onSelected:
                    (asset) =>
                        context.read<BackgroundCubit>().selectLottie(asset),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyles.headlineLarge.copyWith(color: Colors.white),
    );
  }
}

class _ColorPicker extends StatelessWidget {
  const _ColorPicker({
    required this.colors,
    required this.selectedColor,
    required this.onSelected,
  });

  final List<Color> colors;
  final Color selectedColor;
  final ValueChanged<Color> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12.w,
      runSpacing: 12.h,
      children:
          colors.map((color) {
            final isSelected = selectedColor == color;
            return GestureDetector(
              onTap: () => onSelected(color),
              child: Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: isSelected ? Colors.blueAccent : Colors.grey,
                    width: 3.w,
                  ),
                ),
                child:
                    isSelected
                        ? Icon(Icons.check, color: Colors.white, size: 24.sp)
                        : null,
              ),
            );
          }).toList(),
    );
  }
}

class _ImageGrid extends StatelessWidget {
  const _ImageGrid({
    required this.images,
    required this.selectedImage,
    required this.onSelected,
  });

  final List<String> images;
  final String selectedImage;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12.h,
        crossAxisSpacing: 12.w,
      ),
      itemCount: images.length,
      itemBuilder: (context, index) {
        final path = images[index];
        final isSelected = selectedImage == path;
        final cacheSize =
            (120 * MediaQuery.devicePixelRatioOf(context)).round();
        return GestureDetector(
          onTap: () => onSelected(path),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child:
                    path.contains('assets')
                        ? Image.asset(
                          path,
                          fit: BoxFit.cover,
                          cacheWidth: cacheSize,
                          cacheHeight: cacheSize,
                          filterQuality: FilterQuality.low,
                        )
                        : Image.file(
                          File(path),
                          fit: BoxFit.cover,
                          cacheWidth: cacheSize,
                          cacheHeight: cacheSize,
                          filterQuality: FilterQuality.low,
                        ),
              ),
              if (isSelected)
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(color: Colors.blueAccent, width: 4.w),
                    color: Colors.black26,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.check_circle,
                      color: Colors.blueAccent,
                      size: 30.sp,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _LottiePicker extends StatelessWidget {
  const _LottiePicker({
    required this.assets,
    required this.selected,
    required this.onSelected,
  });

  final List<String> assets;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12.w,
      children:
          assets.map((asset) {
            return GestureDetector(
              onTap: () => onSelected(asset),
              child: Container(
                width: 100.w,
                height: 100.w,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color:
                        selected == asset
                            ? Colors.blueAccent
                            : Colors.transparent,
                    width: 3.w,
                  ),
                ),
                child: Center(
                  child: Lottie.asset(
                    asset,
                    animate:
                        selected == asset && !DevicePerformance.reducedMotion,
                    frameRate: const FrameRate(DevicePerformance.lottieFps),
                    fit: BoxFit.contain,
                    addRepaintBoundary: true,
                  ),
                ),
              ),
            );
          }).toList(),
    );
  }
}
