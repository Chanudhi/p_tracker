import 'package:flutter/material.dart';
import 'emoji.dart';
import 'package:intl/intl.dart';

import '../models/day_log.dart';
import '../services/cycle_store.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// Bottom sheet for logging mood, symptoms and a note for one day.
Future<void> showLogSheet(
  BuildContext context,
  CycleStore store,
  DateTime date,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.cardColor,
    builder: (_) => _LogSheet(store: store, date: date),
  );
}

class _LogSheet extends StatefulWidget {
  const _LogSheet({required this.store, required this.date});
  final CycleStore store;
  final DateTime date;

  @override
  State<_LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends State<_LogSheet> {
  late String? _mood;
  late Set<String> _symptoms;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    final existing = widget.store.logFor(widget.date);
    _mood = existing?.mood;
    _symptoms = {...?existing?.symptoms};
    _note = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    widget.store.setLog(
      widget.date,
      DayLog(mood: _mood, symptoms: _symptoms, note: _note.text.trim()),
    );
    Navigator.pop(context);
    showInfoSnack(context, 'Saved. Nice job tracking today!');
  }

  void _delete() {
    widget.store.setLog(widget.date, const DayLog());
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final hasExisting = widget.store.logFor(widget.date) != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              DateFormat('EEEE, MMM d').format(widget.date),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: context.inkColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'How are you feeling?',
              style: TextStyle(color: context.mutedColor),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in moodOptions)
                  ChoiceChip(
                    label: EmojiLabel(m.emoji, m.label, size: 20),
                    selected: _mood == m.id,
                    onSelected: (v) => setState(() => _mood = v ? m.id : null),
                  ),
              ],
            ),
            const SectionTitle('Symptoms'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in symptomOptions)
                  FilterChip(
                    label: EmojiLabel(s.emoji, s.label, size: 20),
                    selected: _symptoms.contains(s.id),
                    onSelected: (v) => setState(() {
                      if (v) {
                        _symptoms.add(s.id);
                      } else {
                        _symptoms.remove(s.id);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _note,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Notes (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                if (hasExisting) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _delete,
                      child: const Text('Delete'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
