import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/aura_colors.dart';
import '../paywall/entitlement_controller.dart';
import '../paywall/paywall_screen.dart';
import 'auth_repository.dart';
import 'auth_screen.dart';

class ProfileSheet extends ConsumerStatefulWidget {
  const ProfileSheet({
    super.key,
    required this.streakDays,
    required this.totalWeeklyMinutes,
    required this.accent,
  });

  final int streakDays;
  final int totalWeeklyMinutes;
  final Color accent;

  @override
  ConsumerState<ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends ConsumerState<ProfileSheet> {
  Future<void> _editName(AuraUser user) async {
    final ctrl = TextEditingController(text: user.displayName);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AuraColors.cosmicDeep,
        title: const Text(
          'Edit Name',
          style: TextStyle(color: AuraColors.pearlescent),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: AuraColors.pearlescent),
          decoration: const InputDecoration(
            labelText: 'Display name',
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
    if (updated != null && updated.length >= 2) {
      await ref.read(authProvider.notifier).updateDisplayName(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile name updated.')),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AuraColors.cosmicDeep,
        title: const Text(
          'Delete Account?',
          style: TextStyle(color: AuraColors.pearlescent),
        ),
        content: const Text(
          'This removes your local account profile and signs you out. This cannot be undone.',
          style: TextStyle(color: AuraColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFFF7A7A)),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authProvider.notifier).deleteAccount();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deleted.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final entitlement = ref.watch(entitlementProvider);
    final billingEnabled = ref.watch(billingConfiguredProvider);
    final user = auth.user;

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
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: widget.accent.withValues(alpha: 0.22),
                      child: Text(
                        user?.initials ?? 'Λ',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: widget.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.displayName ?? 'Not signed in',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: AuraColors.pearlescent,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user == null
                                ? 'Sign in to sync scenes & journal'
                                : (user.isGuest
                                    ? 'Guest session • Local device'
                                    : user.email),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AuraColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (user != null)
                      IconButton(
                        tooltip: 'Edit name',
                        onPressed: () => _editName(user),
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 19,
                          color: AuraColors.textSecondary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _StatPill(
                        label: 'STREAK',
                        value: '${widget.streakDays}d',
                        accent: widget.accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatPill(
                        label: 'WEEKLY FLOW',
                        value: '${widget.totalWeeklyMinutes}m',
                        accent: widget.accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatPill(
                        label: 'PLAN',
                        value: entitlement.isAuraPlus
                            ? (billingEnabled ? 'PLUS' : 'OPEN')
                            : 'FREE',
                        accent: widget.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (user == null || user.isGuest) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AuraColors.pearlescent,
                        foregroundColor: AuraColors.obsidian,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute<bool>(
                            fullscreenDialog: true,
                            builder: (_) => const AuthScreen(isModal: true),
                          ),
                        );
                      },
                      icon: const Icon(Icons.login, size: 18),
                      label: const Text('Sign In / Create Account'),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (billingEnabled)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.auto_awesome, color: widget.accent),
                    title: Text(
                      entitlement.isAuraPlus
                          ? 'Aura Plus Active'
                          : 'Upgrade to Aura Plus',
                      style: const TextStyle(color: AuraColors.pearlescent),
                    ),
                    subtitle: Text(
                      entitlement.isAuraPlus
                          ? (entitlement.activePlan?.title ?? 'Subscribed')
                          : 'Unlock all modes, scenes & Smart Alarm',
                      style: const TextStyle(
                        color: AuraColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AuraColors.textMuted,
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<bool>(
                          fullscreenDialog: true,
                          builder: (_) => const PaywallScreen(),
                        ),
                      );
                    },
                  ),
                const Divider(height: 20, color: Color(0x1AFFFFFF)),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.verified_user_outlined,
                    color: AuraColors.textSecondary,
                  ),
                  title: Text(
                    'Privacy-First Local Storage',
                    style: TextStyle(color: AuraColors.pearlescent),
                  ),
                  subtitle: Text(
                    'Health & audio synthesis run strictly on-device.',
                    style: TextStyle(
                      color: AuraColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (user != null) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.logout,
                      color: AuraColors.textSecondary,
                    ),
                    title: const Text(
                      'Sign Out',
                      style: TextStyle(color: AuraColors.pearlescent),
                    ),
                    onTap: () async {
                      HapticFeedback.lightImpact();
                      await ref.read(authProvider.notifier).signOut();
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Signed out.')),
                      );
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.delete_outline,
                      color: Color(0xFFFF7A7A),
                    ),
                    title: const Text(
                      'Delete Account',
                      style: TextStyle(color: Color(0xFFFF9A9A)),
                    ),
                    onTap: _confirmDelete,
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

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AuraColors.surfaceGlass,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AuraColors.surfaceBorder),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              letterSpacing: 1.1,
              color: AuraColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
