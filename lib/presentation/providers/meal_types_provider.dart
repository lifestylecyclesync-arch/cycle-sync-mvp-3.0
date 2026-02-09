import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cycle_sync_mvp_2/core/config/supabase_config.dart';
import 'package:logger/logger.dart';

final logger = Logger();

/// Fetches available meal types from database
/// Returns List<String> of meal types like ['Breakfast', 'Lunch', 'Dinner', 'Snack']
/// 
/// This provider fetches from the lifecycle_categories table where category='meal-type'
/// If no database records exist, falls back to default meal types for app functionality
final mealTypesProvider = FutureProvider<List<String>>((ref) async {
  try {
    logger.i('📋 Fetching meal types from database...');

    // Try to fetch from lifecycle_categories table
    final response = await SupabaseConfig.client
        .from('lifecycle_categories')
        .select('name')
        .eq('category', 'meal-type')
        .order('order_index', ascending: true)
        .timeout(const Duration(seconds: 10));

    if (response.isEmpty) {
      logger.w('⚠️ No meal types found in database, using defaults');
      return ['Breakfast', 'Lunch', 'Dinner', 'Snack'];
    }

    final mealTypes = (response as List)
        .map((item) => item['name'] as String)
        .toList();

    logger.i('✅ Fetched ${mealTypes.length} meal types: $mealTypes');
    return mealTypes;
  } catch (e) {
    logger.e('❌ Error fetching meal types: $e');
    // Fallback to defaults if database fetch fails
    logger.i('📋 Using default meal types as fallback');
    return ['Breakfast', 'Lunch', 'Dinner', 'Snack'];
  }
});
