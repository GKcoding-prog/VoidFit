import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../data/progress_photo_repository.dart';
import 'add_photo_sheet.dart';
import 'photo_viewer_screen.dart';

/// "Progress photos" header plus a grid of thumbnails, newest first.
class PhotoGallerySection extends ConsumerWidget {
  const PhotoGallerySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kIsWeb) return const _WebPhotosNotice();
    final photos = ref.watch(progressPhotosProvider);
    final dir = ref.watch(photoDirectoryPathProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Progress photos',
          action: TextButton.icon(
            onPressed: () => showAddPhotoSheet(context),
            icon: const Icon(Icons.add_a_photo_outlined, size: 18),
            label: const Text('Add'),
          ),
        ),
        AsyncValueView(
          value: photos,
          data: (list) {
            if (list.isEmpty) {
              return VfCard(
                onTap: () => showAddPhotoSheet(context),
                child: const EmptyState(
                  icon: Icons.photo_camera_outlined,
                  title: 'No photos yet',
                  message:
                      'Take a photo every week or two. Changes that are '
                      'hard to see day to day show up side by side.',
                ),
              );
            }
            final path = dir.value;
            if (path == null) return const SizedBox(height: 120);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: list.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: Gap.sm,
                crossAxisSpacing: Gap.sm,
                childAspectRatio: 3 / 4,
              ),
              itemBuilder: (context, i) => _Thumbnail(
                photo: list[i],
                file: File('$path/${list[i].imagePath}'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PhotoViewerScreen(initialIndex: i),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.photo,
    required this.file,
    required this.onTap,
  });

  final ProgressPhoto photo;
  final File file;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Semantics(
      button: true,
      label:
          '${photo.viewType.label} photo, ${formatShortDate(photo.recordedAt)}',
      child: ClipRRect(
        borderRadius: Radii.controlBorder,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(
              file,
              fit: BoxFit.cover,
              cacheWidth: (140 * dpr).round(),
              errorBuilder: (_, _, _) => const ColoredBox(
                color: AppColors.surfaceElevated,
                child: Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xB3000000)],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 16, 6, 6),
                  child: Text(
                    formatShortDate(photo.recordedAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap),
            ),
          ],
        ),
      ),
    );
  }
}

/// Photos are stored as files, which the browser build does not support.
class _WebPhotosNotice extends StatelessWidget {
  const _WebPhotosNotice();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader('Progress photos'),
        VfCard(
          child: EmptyState(
            icon: Icons.photo_camera_outlined,
            title: 'Photos need the mobile app',
            message:
                'Progress photos are stored on the device and are not '
                'available in the web version.',
          ),
        ),
      ],
    );
  }
}
