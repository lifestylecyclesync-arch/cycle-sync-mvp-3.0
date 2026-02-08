import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/cycle_provider.dart';
import 'package:cycle_sync_mvp_2/core/config/supabase_config.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/auth_provider.dart';
import 'package:logger/logger.dart';

class PeriodStartedModal extends ConsumerStatefulWidget {
  const PeriodStartedModal({super.key});

  @override
  ConsumerState<PeriodStartedModal> createState() => _PeriodStartedModalState();
}

class _PeriodStartedModalState extends ConsumerState<PeriodStartedModal> {
  final Logger _logger = Logger();

  @override
  void initState() {
    super.initState();
    // Open date picker immediately when modal appears
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final user = ref.read(currentUserProvider);
      if (user == null) {
        Navigator.pop(context);
        return;
      }

      final pickedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime.now().subtract(const Duration(days: 180)),
        lastDate: DateTime.now(),
        helpText: 'When did your period start?',
      );
      
      if (pickedDate != null && mounted) {
        try {
          final dateString = pickedDate.toIso8601String().split('T')[0];
          _logger.i('📅 Picked date: $pickedDate');
          _logger.i('📅 ISO format: ${pickedDate.toIso8601String()}');
          _logger.i('📅 Converted to string: $dateString');

          // Step 1: Check if a cycle for this date already exists BEFORE deactivating
          final existing = await SupabaseConfig.client
              .from('cycles')
              .select()
              .eq('user_id', user.id)
              .eq('start_date', dateString)
              .maybeSingle();

          _logger.i('📅 Existing record for $dateString: ${existing != null ? existing['id'] : 'none'}');

          // Step 2: Deactivate the currently active cycle
          try {
            final deactivateResult = await SupabaseConfig.client
                .from('cycles')
                .update({'is_active': false})
                .eq('user_id', user.id)
                .eq('is_active', true);
            _logger.i('📅 Deactivate response: $deactivateResult');
            _logger.i('📅 Deactivated previous cycle');
          } catch (e) {
            _logger.e('❌ Error deactivating: $e');
          }

          if (existing == null) {
            // Only insert if this date doesn't exist yet
            _logger.i('📅 Inserting new cycle for $dateString with is_active=true');
            await SupabaseConfig.client
                .from('cycles')
                .insert({
                  'user_id': user.id,
                  'start_date': dateString,
                  'is_active': true,
                });
          } else {
            // If exists, update to make it active
            _logger.i('📅 Updating existing cycle ${existing['id']} to is_active=true');
            await SupabaseConfig.client
                .from('cycles')
                .update({'is_active': true})
                .eq('id', existing['id']);
          }

          // Step 3: Update user_profiles to mark this as the current cycle
          await SupabaseConfig.client
              .from('user_profiles')
              .update({
                'last_period_date': dateString,
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('id', user.id);
          
          _logger.i('✅ Period started successfully for $dateString');

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ New period logged: ${pickedDate.toString().split(' ')[0]}'),
              backgroundColor: Colors.green[400],
              duration: const Duration(seconds: 2),
            ),
          );
          Navigator.pop(context);
          
          // Refresh cycle providers
          ref.invalidate(currentCycleProvider);
          ref.invalidate(currentCycleDayProvider);
          ref.invalidate(currentPhaseProvider);
          ref.invalidate(isFertileWindowProvider);
          ref.invalidate(daysUntilPeriodProvider);
        } catch (e) {
          _logger.e('❌ Error logging period: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error saving: $e'),
                backgroundColor: Colors.red[400],
              ),
            );
            Navigator.pop(context);
          }
        }
      } else if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
