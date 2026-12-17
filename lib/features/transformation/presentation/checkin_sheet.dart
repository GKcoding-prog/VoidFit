import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../data/challenge_repository.dart';

Future<void> showCheckInSheet(
  BuildContext context, {
  required Challenge challenge,
  required int week,
  ChallengeCheckIn? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) =>
        CheckInSheet(challenge: challenge, week: week, existing: existing),
  );
}

const feelingLabels = ['Rough', 'Hard', 'Okay', 'Good', 'Great'];

class CheckInSheet extends ConsumerStatefulWidget {
  const CheckInSheet({
    super.key,
    required this.challenge,
    required this.week,
    this.existing,
  });

  final Challenge challenge;
  final int week;
  final ChallengeCheckIn? existing;

  @override
  ConsumerState<CheckInSheet> createState() => _CheckInSheetState();
}

class _CheckInSheetState extends ConsumerState<CheckInSheet> {
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  late int? _feeling = widget.existing?.feeling;
  bool _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(challengeRepositoryProvider)
          .saveCheckIn(
            challengeId: widget.challenge.id,
            week: widget.week,
            at: ref.read(clockProvider)(),
            feeling: _feeling,
            notes: _notes.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Week ${widget.week} check-in saved')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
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
        MediaQuery.viewInsetsOf(context).bottom + Gap.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Week ${widget.week} check-in', style: text.titleLarge),
            const SizedBox(height: 4),
            Text(
              'How did the week go? What worked, what did not, what will you '
              'change?',
              style: text.bodySmall,
            ),
            const SizedBox(height: Gap.lg),
            Text('How did it feel?', style: text.titleSmall),
            const SizedBox(height: Gap.sm),
            Wrap(
              spacing: Gap.sm,
              children: [
                for (var i = 0; i < feelingLabels.length; i++)
                  ChoiceChip(
                    label: Text(feelingLabels[i]),
                    selected: _feeling == i + 1,
                    onSelected: (on) =>
                        setState(() => _feeling = on ? i + 1 : null),
                  ),
              ],
            ),
            const SizedBox(height: Gap.lg),
            TextField(
              controller: _notes,
              minLines: 3,
              maxLines: 6,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: Gap.md),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
