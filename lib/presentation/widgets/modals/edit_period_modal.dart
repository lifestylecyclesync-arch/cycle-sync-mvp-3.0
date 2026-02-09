import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/cycle_provider.dart';
import 'package:cycle_sync_mvp_2/core/config/supabase_config.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/auth_provider.dart';
import 'package:cycle_sync_mvp_2/core/utils/cycle_consistency_validator.dart';
import 'package:logger/logger.dart';

class EditPeriodModal extends ConsumerStatefulWidget {
  const EditPeriodModal({super.key});

  @override
  ConsumerState<EditPeriodModal> createState() => _EditPeriodModalState();
}

class _EditPeriodModalState extends ConsumerState<EditPeriodModal> {
  final Logger _logger = Logger();

  @override
  void initState() {
    super.initState();
    _logger.i('🚀 EditPeriodModal initState called');
    // Open date picker immediately for new start date
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        _logger.i('📱 Post frame callback triggered');
        final user = ref.read(currentUserProvider);
        _logger.i('👤 User: ${user?.id}');
        if (user == null) {
          _logger.i('❌ No user, closing modal');
          Navigator.pop(context);
          return;
        }

        // Get current cycle
        _logger.i('📥 Reading activeCycleProvider...');
        final cycleAsyncValue = ref.read(activeCycleProvider);
        _logger.i('📥 Got cycleAsync: $cycleAsyncValue');
        
        // Wait for the future to complete instead of handling the immediate state
        final cycle = await cycleAsyncValue.when(
          data: (data) => Future.value(data),
          loading: () async {
            _logger.i('⏳ Cycle loading, waiting...');
            // Don't close! Wait for the data
            final future = ref.read(activeCycleProvider.future);
            return await future;
          },
          error: (error, stack) async {
            _logger.e('❌ Error loading cycle: $error');
            _logger.e('📍 Stack: $stack');
            throw error;
          },
        );
        
        if (cycle == null || !mounted) {
          _logger.i('❌ No cycle or not mounted, closing');
          Navigator.pop(context);
          return;
        }

        _logger.i('📅 Current cycle start: ${cycle.startDate}');

        // Open date picker to select new start date
        _logger.i('📅 Opening date picker...');
        final newStartDate = await showDatePicker(
          context: context,
          initialDate: cycle.startDate,
          firstDate: DateTime.now().subtract(const Duration(days: 180)),
          lastDate: DateTime.now(),
        );
        _logger.i('📅 Date picker returned: $newStartDate');

            if (newStartDate != null && mounted) {
              try {
                final newDateString = newStartDate.toIso8601String().split('T')[0];
                _logger.i('📝 Updating cycle start date to: $newDateString');
                _logger.i('📋 Current cycle: id=${cycle.id}, user_id=${user.id}, old_start=${cycle.startDate}');

                // Direct UPDATE with error handling
                _logger.i('📥 Attempting direct UPDATE of cycles table...');
                try {
                  final response = await SupabaseConfig.client
                      .from('cycles')
                      .update({
                        'start_date': newDateString,
                        'updated_at': DateTime.now().toIso8601String(),
                      })
                      .eq('id', cycle.id)
                      .select();
                  
                  _logger.i('✅ UPDATE response: $response');
                  
                  if (response.isEmpty) {
                    throw Exception('UPDATE returned no rows - cycle may not exist or constraint blocked it');
                  }
                } catch (updateError) {
                  _logger.e('❌ UPDATE failed with error: $updateError');
                  _logger.e('📊 Retrying with: user_id=${user.id}, cycle.id=${cycle.id}');
                  
                  // Try alternative: verify cycle exists first
                  final cycleCheck = await SupabaseConfig.client
                      .from('cycles')
                      .select()
                      .eq('id', cycle.id)
                      .maybeSingle();
                  
                  _logger.i('🔍 Cycle exists check: $cycleCheck');
                  
                  if (cycleCheck == null) {
                    throw Exception('Cycle not found in database');
                  }
                  
                  rethrow;
                }

                // Update user_profiles to match
                _logger.i('📥 Updating user_profiles table');
                await SupabaseConfig.client
                    .from('user_profiles')
                    .update({
                      'last_period_date': newDateString,
                      'updated_at': DateTime.now().toIso8601String(),
                    })
                    .eq('user_id', user.id);
                _logger.i('✅ User profiles updated');

                // Validate consistency after update
                _logger.i('🔍 Validating data consistency...');
                final isConsistent = await CycleConsistencyValidator.validateConsistency(user.id);
                if (!isConsistent) {
                  _logger.w('⚠️ Warning: Data consistency check failed. Attempting to sync...');
                  await CycleConsistencyValidator.syncProfileToCycle(user.id);
                }

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '✅ Cycle start date updated to ${newStartDate.toString().split(' ')[0]}',
                    ),
                    backgroundColor: Colors.green[400],
                    duration: const Duration(seconds: 2),
                  ),
                );
                Navigator.pop(context);
                
                // Refresh all cycle-related providers
                ref.invalidate(currentCycleProvider);
                ref.invalidate(activeCycleProvider);
                ref.invalidate(allUserCyclesProvider);
                ref.invalidate(currentCycleDayProvider);
                ref.invalidate(currentPhaseProvider);
                ref.invalidate(isFertileWindowProvider);
                ref.invalidate(daysUntilPeriodProvider);
              } catch (e) {
                _logger.e('❌ Error updating cycle: $e');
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
      } catch (e) {
        _logger.e('❌ Error in EditPeriodModal initState: $e');
        if (mounted) Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
