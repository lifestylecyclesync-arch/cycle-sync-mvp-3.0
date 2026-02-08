import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cycle_sync_mvp_2/core/config/supabase_config.dart';
import 'package:cycle_sync_mvp_2/core/logger.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/auth_provider.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/onboarding_provider.dart';

final _logger = AppLogger('PeriodManagement');

/// Provider to start a new period
/// Prerequisites: last_period_end_date must be set (auto-calculated if needed)
/// Validates: new_period_start_date > last_period_end_date
final periodStartedProvider = FutureProvider.family<void, ({
  DateTime newPeriodStartDate,
})>((ref, params) async {
  final user = ref.watch(currentUserProvider);

  if (user == null) {
    throw Exception('No authenticated user');
  }

  try {
    _logger.i('🔄 Starting new period for user: ${user.id}');
    _logger.i('  New period start: ${params.newPeriodStartDate}');

    // Get last period end date to validate
    final profileResponse = await SupabaseConfig.client
        .from('user_profiles')
        .select('last_period_date, menstrual_length, cycle_length')
        .eq('id', user.id)
        .maybeSingle();

    if (profileResponse == null) {
      throw Exception('User profile not found');
    }

    final lastPeriodDate = profileResponse['last_period_date'] != null
        ? DateTime.parse(profileResponse['last_period_date'] as String)
        : null;

    final menstrualLength = (profileResponse['menstrual_length'] as int?) ?? 5;

    // Auto-calculate last_period_end_date if not set
    final lastPeriodEndDate = lastPeriodDate?.add(Duration(days: menstrualLength));

    // Validate: new period must be after last period ended
    if (lastPeriodEndDate != null &&
        params.newPeriodStartDate.isBefore(lastPeriodEndDate)) {
      throw Exception(
          'Period cannot start before the last period ended (${lastPeriodEndDate.toString().split(' ')[0]})');
    }

    // Mark old cycle as inactive
    await SupabaseConfig.client
        .from('cycles')
        .update({'is_active': false})
        .eq('user_id', user.id)
        .eq('is_active', true);

    _logger.i('✅ Marked previous cycles as inactive');

    // Create new cycle
    await SupabaseConfig.client
        .from('cycles')
        .insert({
          'user_id': user.id,
          'start_date': params.newPeriodStartDate.toString().split(' ')[0],
          'is_active': true,
          'cycle_length': profileResponse['cycle_length'] ?? 28,
        })
        .select();

    _logger.i('✅ Created new cycle');

    // Update user_profiles with new last_period_date
    await SupabaseConfig.client
        .from('user_profiles')
        .update({
          'last_period_date': params.newPeriodStartDate.toString().split(' ')[0],
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', user.id);

    _logger.i('✅ Updated last_period_date to ${params.newPeriodStartDate}');

    // Invalidate dependent providers
    ref.invalidate(userCycleDataProvider);
  } catch (e) {
    _logger.e('❌ Error starting new period: $e');
    rethrow;
  }
});

/// Provider to end current period
/// Validates: end_date > start_date and end_date <= today
final periodEndedProvider = FutureProvider.family<void, ({
  DateTime endDate,
})>((ref, params) async {
  final user = ref.watch(currentUserProvider);

  if (user == null) {
    throw Exception('No authenticated user');
  }

  try {
    _logger.i('🔄 Ending current period for user: ${user.id}');
    _logger.i('  End date: ${params.endDate}');

    // Get current active cycle
    final cycleResponse = await SupabaseConfig.client
        .from('cycles')
        .select('id, start_date')
        .eq('user_id', user.id)
        .eq('is_active', true)
        .maybeSingle();

    if (cycleResponse == null) {
      throw Exception('No active cycle found');
    }

    final startDate = DateTime.parse(cycleResponse['start_date'] as String);

    // Validate
    if (params.endDate.isBefore(startDate)) {
      throw Exception('End date cannot be before start date');
    }

    if (params.endDate.isAfter(DateTime.now())) {
      throw Exception('End date cannot be in the future');
    }

    final menstrualLength = params.endDate.difference(startDate).inDays;

    if (menstrualLength < 2) {
      throw Exception('Period must be at least 2 days long');
    }

    // Update cycle with end_date
    await SupabaseConfig.client
        .from('cycles')
        .update({
          'end_date': params.endDate.toString().split(' ')[0],
          'actual_menstrual_length': menstrualLength,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', cycleResponse['id']);

    _logger.i('✅ Period ended on ${params.endDate}');
    _logger.i('  Actual menstrual length: $menstrualLength days');

    // Invalidate dependent providers
    ref.invalidate(userCycleDataProvider);
  } catch (e) {
    _logger.e('❌ Error ending period: $e');
    rethrow;
  }
});

/// Provider to edit current period (start or end date)
final editPeriodProvider = FutureProvider.family<void, ({
  DateTime? newStartDate,
  DateTime? newEndDate,
})>((ref, params) async {
  final user = ref.watch(currentUserProvider);

  if (user == null) {
    throw Exception('No authenticated user');
  }

  try {
    _logger.i('🔄 Editing period for user: ${user.id}');

    // Handle start date change
    if (params.newStartDate != null) {
      _logger.i('  Changing start date to ${params.newStartDate}');

      // Update last_period_date in user_profiles
      await SupabaseConfig.client
          .from('user_profiles')
          .update({
            'last_period_date':
                params.newStartDate.toString().split(' ')[0],
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', user.id);

      // Update start_date in current cycle
      final cycleResponse = await SupabaseConfig.client
          .from('cycles')
          .select('id')
          .eq('user_id', user.id)
          .eq('is_active', true)
          .maybeSingle();

      if (cycleResponse != null) {
        await SupabaseConfig.client
            .from('cycles')
            .update({
              'start_date': params.newStartDate.toString().split(' ')[0],
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', cycleResponse['id']);
      }

      _logger.i('✅ Updated start date');
    }

    // Handle end date change
    if (params.newEndDate != null) {
      _logger.i('  Changing end date to ${params.newEndDate}');

      final cycleResponse = await SupabaseConfig.client
          .from('cycles')
          .select('id, start_date')
          .eq('user_id', user.id)
          .eq('is_active', true)
          .maybeSingle();

      if (cycleResponse != null) {
        final startDate =
            DateTime.parse(cycleResponse['start_date'] as String);
        final menstrualLength =
            params.newEndDate!.difference(startDate).inDays;

        if (menstrualLength < 2) {
          throw Exception('Period must be at least 2 days long');
        }

        await SupabaseConfig.client
            .from('cycles')
            .update({
              'end_date': params.newEndDate.toString().split(' ')[0],
              'actual_menstrual_length': menstrualLength,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', cycleResponse['id']);

        _logger.i('✅ Updated end date');
      }
    }

    // Invalidate dependent providers
    ref.invalidate(userCycleDataProvider);
  } catch (e) {
    _logger.e('❌ Error editing period: $e');
    rethrow;
  }
});

/// Provider to edit cycle settings (cycle_length, menstrual_length, luteal_phase_length)
final editCycleSettingsProvider = FutureProvider.family<void, ({
  int? cycleLength,
  int? menstrualLength,
  int? lutealPhaseLength,
})>((ref, params) async {
  final user = ref.watch(currentUserProvider);

  if (user == null) {
    throw Exception('No authenticated user');
  }

  try {
    _logger.i('🔄 Updating cycle settings for user: ${user.id}');

    final updateData = <String, dynamic>{};

    if (params.cycleLength != null) {
      if (params.cycleLength! < 21 || params.cycleLength! > 35) {
        throw Exception('Cycle length must be between 21 and 35 days');
      }
      updateData['cycle_length'] = params.cycleLength;
      _logger.i('  Cycle length: ${params.cycleLength}');
    }

    if (params.menstrualLength != null) {
      if (params.menstrualLength! < 2 || params.menstrualLength! > 10) {
        throw Exception('Menstrual length must be between 2 and 10 days');
      }
      updateData['menstrual_length'] = params.menstrualLength;
      _logger.i('  Menstrual length: ${params.menstrualLength}');
    }

    if (params.lutealPhaseLength != null) {
      if (params.lutealPhaseLength! < 10 || params.lutealPhaseLength! > 18) {
        throw Exception('Luteal phase length must be between 10 and 18 days');
      }
      updateData['luteal_phase_length'] = params.lutealPhaseLength;
      _logger.i('  Luteal phase length: ${params.lutealPhaseLength}');
    }

    if (updateData.isEmpty) {
      throw Exception('No settings to update');
    }

    updateData['updated_at'] = DateTime.now().toIso8601String();

    await SupabaseConfig.client
        .from('user_profiles')
        .update(updateData)
        .eq('id', user.id);

    _logger.i('✅ Cycle settings updated');

    // Invalidate all phase-related providers
    ref.invalidate(userCycleDataProvider);
  } catch (e) {
    _logger.e('❌ Error updating cycle settings: $e');
    rethrow;
  }
});
