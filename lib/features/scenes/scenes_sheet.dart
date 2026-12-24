import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/aura_colors.dart';
import '../../engine/aura_session_controller.dart';
import 'scenes_repository.dart';

class ScenesSheet extends ConsumerWidget {
  const ScenesSheet({
    super.key,
    required this.session,
    required this.accent,
    required this.onApplyScene,
  });

  final AuraSessionState session;
  final Color accent;
  final Future<void> Function(AuraScene scene) onApplyScene;

  Future<void> _saveCurrent(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AuraColors.cosmicDeep,
        title: const Text(
          'Save Current Scene',
          style: TextStyle(color: AuraColors.pearlescent),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: AuraColors.pearlescent),
          decoration: const InputDecoration(
            labelText: 'Scene name',
            hintText: 'e.g. Late Night Writing',
            labelStyle: TextStyle(color: AuraColors.textSecondary),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty) return;

    await ref.read(scenesProvider.notifier).saveScene(
          AuraScene(
            id: 'scene_${DateTime.now().millisecondsSinceEpoch}',
            name: name,
            mode: session.mode,
            noiseType: session.noiseType,
            noiseBalance: session.noiseBalance,
            natureLayer: session.natureLayer,
            natureBalance: session.natureBalance,
            intensity: session.intensity,
            spatialOrbit: session.spatialOrbitEnabled,
          ),
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved scene "$name".')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scenes = ref.watch(scenesProvider);

    return Container(
      decoration: BoxDecoration(
        color: AuraColors.cosmicDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: accent.withValues(alpha: 0.25)),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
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
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Soundscape Scenes',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'One-tap curated & custom acoustic presets.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AuraColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Save current scene',
                      onPressed: () => _saveCurrent(context, ref),
                      icon: Icon(Icons.add_circle_outline, color: accent),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...scenes.map((scene) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: AuraColors.surfaceGlass,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AuraColors.surfaceBorder),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                      leading: Icon(
                        scene.isCurated
                            ? Icons.auto_awesome
                            : Icons.bookmark_outline,
                        color: scene.mode.palette.accent,
                      ),
                      title: Text(
                        scene.name,
                        style: const TextStyle(
                          color: AuraColors.pearlescent,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        scene.summary,
                        style: const TextStyle(
                          color: AuraColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: scene.isCurated
                          ? const Icon(
                              Icons.play_arrow_rounded,
                              color: AuraColors.textSecondary,
                            )
                          : IconButton(
                              tooltip: 'Delete scene',
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 19,
                                color: AuraColors.textMuted,
                              ),
                              onPressed: () async {
                                await ref
                                    .read(scenesProvider.notifier)
                                    .deleteScene(scene.id);
                              },
                            ),
                      onTap: () async {
                        HapticFeedback.mediumImpact();
                        Navigator.of(context).pop();
                        await onApplyScene(scene);
                      },
                    ),
                    ),
                  );
                }),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AuraColors.pearlescent,
                      side: BorderSide(color: accent.withValues(alpha: 0.4)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: () => _saveCurrent(context, ref),
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: const Text('Save Current Mix as Scene'),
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
