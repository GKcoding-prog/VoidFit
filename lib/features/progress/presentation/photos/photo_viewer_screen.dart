import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../data/progress_photo_repository.dart';

/// Full-screen, swipeable, zoomable view of all progress photos.
class PhotoViewerScreen extends ConsumerStatefulWidget {
  const PhotoViewerScreen({super.key, required this.initialIndex});

  final int initialIndex;

  @override
  ConsumerState<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends ConsumerState<PhotoViewerScreen> {
  late final PageController _controller = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _delete(ProgressPhoto photo) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete photo?',
      message: 'The photo is removed from this device. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref.read(progressPhotoRepositoryProvider).deletePhoto(photo);
      final remaining = (ref.read(progressPhotosProvider).value?.length ?? 1);
      if (remaining <= 1) navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Photo deleted')));
    } catch (e) {
      debugPrint('Delete photo failed: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete photo. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final photos = ref.watch(progressPhotosProvider).value ?? const [];
    final dir = ref.watch(photoDirectoryPathProvider).value;
    if (photos.isEmpty || dir == null) {
      return Scaffold(appBar: AppBar());
    }
    final index = _index.clamp(0, photos.length - 1);
    final current = photos[index];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(current.viewType.label, style: text.titleMedium),
            Text(
              [
                formatLongDate(current.recordedAt),
                if (current.weekNumber > 0) 'Week ${current.weekNumber}',
              ].join(' · '),
              style: text.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Delete photo',
            onPressed: () => _delete(current),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: photos.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (context, i) => InteractiveViewer(
          maxScale: 4,
          child: Center(
            child: Image.file(
              File('$dir/${photos[i].imagePath}'),
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                color: AppColors.textTertiary,
                size: 48,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
