import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cycle_sync_mvp_2/core/config/supabase_config.dart';
import 'package:cycle_sync_mvp_2/core/logger.dart';

final _logger = AppLogger('WorkoutProvider');

/// Fetches approved workouts for a specific cycle phase from the database
final workoutsByPhaseProvider = FutureProvider.family<List<String>, String>((ref, phase) async {
  try {
    _logger.d('📥 Fetching workouts for phase: $phase from database');

    final response = await SupabaseConfig.client
        .from('cycle_phase_recommendations')
        .select('tips')
        .eq('phase_name', phase)
        .eq('recommendation_type', 'Fitness')
        .timeout(const Duration(seconds: 10));

    if (response.isEmpty) {
      _logger.w('⚠️ No fitness recommendations found for phase: $phase');
      return [];
    }

    // Extract all tips (workouts) from all recommendations for this phase
    final Set<String> uniqueWorkouts = {};
    
    for (final rec in response) {
      final tips = rec['tips'] as List?;
      if (tips != null) {
        for (final tip in tips) {
          uniqueWorkouts.add(tip as String);
        }
      }
    }

    final workouts = uniqueWorkouts.toList();
    _logger.i('✅ Found ${workouts.length} unique workouts for $phase: $workouts');
    return workouts;
  } catch (e) {
    _logger.e('❌ Error fetching workouts: $e');
    rethrow;
  }
});

/// Fetches approved fasting styles for a specific cycle phase from the database
final fastingStylesByPhaseProvider = FutureProvider.family<List<String>, String>((ref, phase) async {
  try {
    _logger.d('📥 Fetching fasting styles for phase: $phase from database');

    final response = await SupabaseConfig.client
        .from('cycle_phase_recommendations')
        .select('fasting_beginner, fasting_advanced')
        .eq('phase_name', phase)
        .timeout(const Duration(seconds: 10));

    if (response.isEmpty) {
      _logger.w('⚠️ No fasting recommendations found for phase: $phase');
      return [];
    }

    // Extract unique fasting styles (both beginner and advanced)
    final Set<String> uniqueFastingStyles = {};
    
    for (final rec in response) {
      final fastingBeginner = rec['fasting_beginner'] as String?;
      final fastingAdvanced = rec['fasting_advanced'] as String?;
      
      if (fastingBeginner != null && fastingBeginner.isNotEmpty) {
        uniqueFastingStyles.add(fastingBeginner);
      }
      if (fastingAdvanced != null && fastingAdvanced.isNotEmpty) {
        uniqueFastingStyles.add(fastingAdvanced);
      }
    }

    final fastingStyles = uniqueFastingStyles.toList();
    _logger.i('✅ Found ${fastingStyles.length} unique fasting styles for $phase: $fastingStyles');
    return fastingStyles;
  } catch (e) {
    _logger.e('❌ Error fetching fasting styles: $e');
    rethrow;
  }
});

/// Fetches food vibe suggestions for a specific cycle phase from the database
final foodVibesByPhaseProvider = FutureProvider.family<String?, String>((ref, phase) async {
  try {
    _logger.d('📥 Fetching food vibe for phase: $phase from database');

    final response = await SupabaseConfig.client
        .from('cycle_phase_recommendations')
        .select('food_vibe')
        .eq('phase_name', phase)
        .limit(1)
        .timeout(const Duration(seconds: 10));

    if (response.isEmpty) {
      _logger.w('⚠️ No food vibe found for phase: $phase');
      return null;
    }

    final foodVibe = response.first['food_vibe'] as String?;
    _logger.i('✅ Found food vibe for $phase: $foodVibe');
    return foodVibe;
  } catch (e) {
    _logger.e('❌ Error fetching food vibe: $e');
    rethrow;
  }
});
