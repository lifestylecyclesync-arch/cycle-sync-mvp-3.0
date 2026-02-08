import 'package:flutter/material.dart';

/// Period tracking modal - follows same design pattern as fitness/diet/fasting dialogs
void showPeriodTrackingModal(
  BuildContext context, {
  required VoidCallback onPeriodStarted,
  required VoidCallback onPeriodEnded,
  required VoidCallback onDailyLogging,
  required VoidCallback onEditPeriod,
  required VoidCallback onEditCycleSettings,
}) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Period Tracking'),
        contentPadding: EdgeInsets.zero,
        content: ConstrainedBox(
          constraints: const BoxConstraints(
            maxHeight: 300,
            minWidth: 300,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ActionButton(
                  icon: Icons.flag_outlined,
                  label: 'Period Started',
                  onTap: () {
                    Navigator.pop(context);
                    onPeriodStarted();
                  },
                ),
                _ActionButton(
                  icon: Icons.check_circle_outlined,
                  label: 'Period Ended',
                  onTap: () {
                    Navigator.pop(context);
                    onPeriodEnded();
                  },
                ),
                _ActionButton(
                  icon: Icons.edit_note_outlined,
                  label: 'Daily Logging',
                  onTap: () {
                    Navigator.pop(context);
                    onDailyLogging();
                  },
                ),
                _ActionButton(
                  icon: Icons.edit_outlined,
                  label: 'Edit Period',
                  onTap: () {
                    Navigator.pop(context);
                    onEditPeriod();
                  },
                ),
                _ActionButton(
                  icon: Icons.settings_outlined,
                  label: 'Cycle Settings',
                  onTap: () {
                    Navigator.pop(context);
                    onEditCycleSettings();
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}

/// Action button matching AlertDialog aesthetic
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.grey[700]),
            const SizedBox(width: 16),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

