import 'package:flutter/material.dart';

class PeriodEndedModal extends StatefulWidget {
  const PeriodEndedModal({super.key});

  @override
  State<PeriodEndedModal> createState() => _PeriodEndedModalState();
}

class _PeriodEndedModalState extends State<PeriodEndedModal> {
  @override
  void initState() {
    super.initState();
    // Open date picker immediately when modal appears
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final pickedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime.now().subtract(const Duration(days: 180)),
        lastDate: DateTime.now(),
      );
      
      if (pickedDate != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Period ended on ${pickedDate.toString().split(' ')[0]}'),
              backgroundColor: Colors.green[400],
              duration: const Duration(seconds: 2),
            ),
          );
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          Navigator.pop(context);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
