import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Renders an [AsyncValue] with consistent loading and error presentation.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.loadingHeight = 64,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final double loadingHeight;

  @override
  Widget build(BuildContext context) {
    // Keep showing the last good value while refreshing or after an error.
    if (value.hasValue) return data(value.value as T);
    return switch (value) {
      AsyncError(:final error) => _ErrorMessage(error),
      _ => SizedBox(
        height: loadingHeight,
        child: const Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
    };
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.error);
  final Object error;

  @override
  Widget build(BuildContext context) {
    debugPrint('AsyncValueView error: $error');
    return Row(
      children: [
        const Icon(Icons.error_outline, color: AppColors.error, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Could not load this data.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
