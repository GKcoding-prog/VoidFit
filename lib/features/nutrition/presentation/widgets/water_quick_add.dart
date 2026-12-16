import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/database/database_providers.dart';
import '../../data/nutrition_repository.dart';

/// Quick water logging buttons with an undo snackbar.
class WaterQuickAdd extends ConsumerWidget {
  const WaterQuickAdd({super.key});

  static const _amounts = [250, 500];

  Future<void> _add(BuildContext context, WidgetRef ref, int ml) async {
    final repo = ref.read(nutritionRepositoryProvider);
    final now = ref.read(clockProvider)();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repo.addWater(ml, now);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Added $ml ml water'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => repo.removeLastWater(now),
            ),
          ),
        );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not log water. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        for (final ml in _amounts) ...[
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _add(context, ref, ml),
              icon: const Icon(Icons.water_drop_outlined, size: 18),
              label: Text('+$ml ml'),
            ),
          ),
          if (ml != _amounts.last) const SizedBox(width: Gap.sm),
        ],
      ],
    );
  }
}
