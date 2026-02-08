import 'package:flutter/material.dart';

class EditCycleSettingsModal extends StatefulWidget {
  const EditCycleSettingsModal({super.key});

  @override
  State<EditCycleSettingsModal> createState() => _EditCycleSettingsModalState();
}

class _EditCycleSettingsModalState extends State<EditCycleSettingsModal> {
  int _cycleLength = 28;
  int _menstrualLength = 5;
  int _lutealLength = 14;

  Widget _buildNumberControl({
    required String label,
    required int value,
    required int min,
    required int max,
    required Function(int) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: $value days',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Minus button
            ElevatedButton(
              onPressed: value > min ? () => onChanged(value - 1) : null,
              style: ElevatedButton.styleFrom(
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(12),
                backgroundColor: Colors.grey[300],
                disabledBackgroundColor: Colors.grey[100],
              ),
              child: const Icon(Icons.remove, color: Colors.black87),
            ),
            const SizedBox(width: 24),
            // Value display
            SizedBox(
              width: 50,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 24),
            // Plus button
            ElevatedButton(
              onPressed: value < max ? () => onChanged(value + 1) : null,
              style: ElevatedButton.styleFrom(
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(12),
                backgroundColor: Colors.grey[300],
                disabledBackgroundColor: Colors.grey[100],
              ),
              child: const Icon(Icons.add, color: Colors.black87),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cycle Settings'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 300),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cycle length
              _buildNumberControl(
                label: 'Cycle Length',
                value: _cycleLength,
                min: 21,
                max: 35,
                onChanged: (value) => setState(() => _cycleLength = value),
              ),
              const SizedBox(height: 24),

              // Period length
              _buildNumberControl(
                label: 'Period Length',
                value: _menstrualLength,
                min: 2,
                max: 10,
                onChanged: (value) => setState(() => _menstrualLength = value),
              ),
              const SizedBox(height: 24),

              // Luteal phase length
              _buildNumberControl(
                label: 'Luteal Phase',
                value: _lutealLength,
                min: 10,
                max: 16,
                onChanged: (value) => setState(() => _lutealLength = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '✅ Settings saved: ${_cycleLength}d cycle, ${_menstrualLength}d period, ${_lutealLength}d luteal',
                ),
                backgroundColor: Colors.green[400],
                duration: const Duration(seconds: 2),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
