import 'package:cycle_sync_mvp_2/core/config/supabase_config.dart';
import 'package:cycle_sync_mvp_2/core/logger.dart';

final _logger = AppLogger('CycleConsistencyValidator');

/// Ensures data consistency between user_profiles.last_period_date and 
/// cycles table active cycle start_date
class CycleConsistencyValidator {
  /// Validates that user_profiles.last_period_date matches the active cycle's start_date
  /// Returns true if data is consistent, false if mismatch found
  static Future<bool> validateConsistency(String userId) async {
    try {
      _logger.d('🔍 Validating cycle consistency for user: $userId');

      // Fetch user's last_period_date
      final profileResponse = await SupabaseConfig.client
          .from('user_profiles')
          .select('last_period_date')
          .eq('user_id', userId)
          .maybeSingle();

      if (profileResponse == null) {
        _logger.w('⚠️ No user profile found for user: $userId');
        return false;
      }

      final lastPeriodDate = profileResponse['last_period_date'] as String?;

      // Fetch active cycle start_date
      final cycleResponse = await SupabaseConfig.client
          .from('cycles')
          .select('start_date')
          .eq('user_id', userId)
          .eq('is_active', true)
          .maybeSingle();

      if (cycleResponse == null) {
        _logger.w('⚠️ No active cycle found for user: $userId');
        return false;
      }

      final activeCycleStartDate = cycleResponse['start_date'] as String?;

      // Compare dates (normalize by removing time component)
      final profileDate = lastPeriodDate?.split('T')[0] ?? '';
      final cycleDate = activeCycleStartDate?.split('T')[0] ?? '';

      if (profileDate != cycleDate) {
        _logger.e('❌ CONSISTENCY MISMATCH:');
        _logger.e('   user_profiles.last_period_date: $profileDate');
        _logger.e('   cycles.start_date (active): $cycleDate');
        return false;
      }

      _logger.i('✅ Cycle data is consistent');
      return true;
    } catch (e) {
      _logger.e('❌ Error validating consistency: $e');
      rethrow;
    }
  }

  /// Syncs user_profiles.last_period_date to match active cycle start_date
  /// Use this if you detect a mismatch
  static Future<void> syncProfileToCycle(String userId) async {
    try {
      _logger.d('🔄 Syncing profile to active cycle for user: $userId');

      // Get active cycle start date
      final cycleResponse = await SupabaseConfig.client
          .from('cycles')
          .select('start_date')
          .eq('user_id', userId)
          .eq('is_active', true)
          .maybeSingle();

      if (cycleResponse == null) {
        throw Exception('No active cycle found to sync with');
      }

      final activeCycleStartDate = cycleResponse['start_date'] as String;

      // Update user_profiles
      await SupabaseConfig.client
          .from('user_profiles')
          .update({
            'last_period_date': activeCycleStartDate,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', userId);

      _logger.i('✅ Profile synced to cycle date: $activeCycleStartDate');
    } catch (e) {
      _logger.e('❌ Error syncing profile to cycle: $e');
      rethrow;
    }
  }

  /// Syncs active cycle start_date to match user_profiles.last_period_date
  /// Use this if you want cycle to follow profile
  static Future<void> syncCycleToProfile(String userId) async {
    try {
      _logger.d('🔄 Syncing active cycle to profile for user: $userId');

      // Get profile last_period_date
      final profileResponse = await SupabaseConfig.client
          .from('user_profiles')
          .select('last_period_date')
          .eq('user_id', userId)
          .maybeSingle();

      if (profileResponse == null) {
        throw Exception('No user profile found to sync with');
      }

      final lastPeriodDate = profileResponse['last_period_date'] as String;

      // Update active cycle
      final updateResponse = await SupabaseConfig.client
          .from('cycles')
          .update({
            'start_date': lastPeriodDate,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', userId)
          .eq('is_active', true)
          .select();

      if (updateResponse.isEmpty) {
        throw Exception('No active cycle found to update');
      }

      _logger.i('✅ Active cycle synced to profile date: $lastPeriodDate');
    } catch (e) {
      _logger.e('❌ Error syncing cycle to profile: $e');
      rethrow;
    }
  }
}
