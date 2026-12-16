import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/database/database_providers.dart';
import '../../../transformation/data/challenge_repository.dart';
import '../../../transformation/domain/challenge_progress.dart';
import '../../data/progress_photo_repository.dart';

Future<void> showAddPhotoSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const AddPhotoSheet(),
  );
}

class AddPhotoSheet extends ConsumerStatefulWidget {
  const AddPhotoSheet({super.key});

  @override
  ConsumerState<AddPhotoSheet> createState() => _AddPhotoSheetState();
}

class _AddPhotoSheetState extends ConsumerState<AddPhotoSheet> {
  PhotoView _view = PhotoView.frontRelaxed;
  bool _saving = false;

  Future<void> _pick(ImageSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 85,
      );
      if (picked == null) {
        if (mounted) setState(() => _saving = false);
        return;
      }
      final now = ref.read(clockProvider)();
      final challenge = ref.read(activeChallengeProvider).value;
      var week = 0;
      if (challenge != null) {
        final p = challengeProgress(
          start: challenge.startDate,
          weeks: challenge.durationWeeks,
          now: now,
        );
        week = p.currentWeek;
      }
      await ref
          .read(progressPhotoRepositoryProvider)
          .addPhoto(
            source: File(picked.path),
            view: _view,
            recordedAt: now,
            challengeId: week > 0 ? challenge?.id : null,
            weekNumber: week,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Saved ${_view.label.toLowerCase()} photo')),
      );
    } catch (e) {
      debugPrint('Add photo failed: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save photo. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gap.page,
        0,
        Gap.page,
        MediaQuery.paddingOf(context).bottom + Gap.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add progress photo', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Same pose, light and distance each time makes photos easy to '
            'compare. Photos stay on this device.',
            style: text.bodySmall,
          ),
          const SizedBox(height: Gap.lg),
          Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.sm,
            children: [
              for (final v in PhotoView.values)
                ChoiceChip(
                  label: Text(v.label),
                  selected: v == _view,
                  onSelected: _saving ? null : (_) => setState(() => _view = v),
                ),
            ],
          ),
          const SizedBox(height: Gap.xl),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _saving ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(_saving ? 'Saving…' : 'Camera'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
