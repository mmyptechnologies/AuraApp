import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/aura_colors.dart';
import 'mood_journal_service.dart';

class MoodCheckInSheet extends ConsumerStatefulWidget {
  const MoodCheckInSheet({super.key, required this.accent});

  final Color accent;

  @override
  ConsumerState<MoodCheckInSheet> createState() => _MoodCheckInSheetState();
}

class _MoodCheckInSheetState extends ConsumerState<MoodCheckInSheet> {
  int _selectedScore = 4;
  final _noteCtrl = TextEditingController();

  static const _states = [
    (1, 'Stressed'),
    (2, 'Scattered'),
    (3, 'Neutral'),
    (4, 'Calm'),
    (5, 'Peak Flow'),
  ];

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final label = _states.firstWhere((e) => e.$1 == _selectedScore).$2;
    HapticFeedback.mediumImpact();
    await ref.read(moodJournalProvider.notifier).addEntry(
          score: _selectedScore,
          label: label,
          note: _noteCtrl.text,
        );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Logged check-in: $label')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(moodJournalProvider);

    return Container(
      decoration: BoxDecoration(
        color: AuraColors.cosmicDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: widget.accent.withValues(alpha: 0.25)),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            16,
            24,
            28 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: AuraColors.textMuted,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  'State Check-In',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Track how adaptive soundscapes shift your focus & calm.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AuraColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _states.map((s) {
                    final active = s.$1 == _selectedScore;
                    return ChoiceChip(
                      label: Text(s.$2),
                      selected: active,
                      backgroundColor: AuraColors.surfaceGlass,
                      selectedColor: widget.accent.withValues(alpha: 0.25),
                      checkmarkColor: AuraColors.pearlescent,
                      side: BorderSide(
                        color: active ? widget.accent : AuraColors.surfaceBorder,
                      ),
                      labelStyle: TextStyle(
                        color: active
                            ? AuraColors.pearlescent
                            : AuraColors.textSecondary,
                        fontSize: 13,
                      ),
                      onSelected: (_) => setState(() => _selectedScore = s.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _noteCtrl,
                  maxLines: 2,
                  style: const TextStyle(color: AuraColors.pearlescent),
                  decoration: InputDecoration(
                    labelText: 'Optional reflection',
                    hintText: 'What are you working on or letting go of?',
                    labelStyle: const TextStyle(
                      color: AuraColors.textSecondary,
                      fontSize: 13,
                    ),
                    filled: true,
                    fillColor: AuraColors.surfaceGlass,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide:
                          const BorderSide(color: AuraColors.surfaceBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: widget.accent),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AuraColors.pearlescent,
                      foregroundColor: AuraColors.obsidian,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: _save,
                    child: const Text(
                      'Log Check-In',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                if (entries.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'RECENT ENTRIES',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.6,
                      color: AuraColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...entries.take(3).map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: widget.accent,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  e.note.isEmpty
                                      ? e.label
                                      : '${e.label} — ${e.note}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AuraColors.pearlescent,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Text(
                                e.dayKey.substring(5),
                                style: const TextStyle(
                                  color: AuraColors.textMuted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
