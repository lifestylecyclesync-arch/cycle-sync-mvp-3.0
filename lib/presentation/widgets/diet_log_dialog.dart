import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cycle_sync_mvp_2/core/theme/app_typography.dart';
import 'package:cycle_sync_mvp_2/core/theme/app_spacing.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/diet_logs_provider.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/meal_types_provider.dart';
import 'package:logger/logger.dart';

/// Diet Log Dialog - Fetches meal types from database
void showDietLogDialog(BuildContext context, WidgetRef ref, {DateTime? selectedDate}) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return _DietLogDialogContent(selectedDate: selectedDate);
    },
  );
}

/// Diet log content - fetches meal types from database instead of hardcoded
class _DietLogDialogContent extends ConsumerStatefulWidget {
  final DateTime? selectedDate;
  
  const _DietLogDialogContent({this.selectedDate});

  @override
  ConsumerState<_DietLogDialogContent> createState() => _DietLogDialogContentState();
}

class _DietLogDialogContentState extends ConsumerState<_DietLogDialogContent> {
  String? selectedMealType;
  List<String> foodItems = [];
  String currentFood = '';
  int? calories;
  final Logger logger = Logger();

  @override
  void initState() {
    super.initState();
    selectedMealType = null; // Will be set from database
  }

  @override
  Widget build(BuildContext context) {
    final mealTypesAsync = ref.watch(mealTypesProvider);

    return mealTypesAsync.when(
      data: (mealTypes) {
        // Set default if not already selected
        if (selectedMealType == null && mealTypes.isNotEmpty) {
          selectedMealType = mealTypes.first;
        }

        return AlertDialog(
          title: const Text('Log Meal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Meal Type
                Text('Meal Type', style: AppTypography.subtitle2),
                SizedBox(height: AppSpacing.sm),
                DropdownButton<String>(
                  value: selectedMealType,
                  isExpanded: true,
                  items: mealTypes.map((meal) {
                    return DropdownMenuItem(
                      value: meal,
                      child: Text(meal),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedMealType = value ?? mealTypes.first);
                  },
                ),
                SizedBox(height: AppSpacing.lg),

                // Food Items
                Text('Food Items', style: AppTypography.subtitle2),
                SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Add food item',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
                          ),
                        ),
                        onChanged: (value) => currentFood = value,
                      ),
                    ),
                    SizedBox(width: AppSpacing.sm),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          if (currentFood.isNotEmpty) {
                            foodItems.add(currentFood);
                            currentFood = '';
                          }
                        });
                      },
                      child: const Icon(Icons.add),
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.md),

                // Food items list
                if (foodItems.isNotEmpty)
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: foodItems.map((food) {
                      return Chip(
                        label: Text(food),
                        onDeleted: () {
                          setState(() => foodItems.remove(food));
                        },
                      );
                    }).toList(),
                  ),
                SizedBox(height: AppSpacing.lg),

                // Calories
                Text('Calories (optional)', style: AppTypography.subtitle2),
                SizedBox(height: AppSpacing.sm),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Estimated calories',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    setState(() => calories = int.tryParse(value));
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (foodItems.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Add at least one food item')),
                  );
                  return;
                }

                try {
                  final mealType = selectedMealType ?? 'Breakfast';
                  await ref.read(
                    createDietLogProvider(
                      (mealType, foodItems, calories, '', widget.selectedDate),
                    ).future,
                  );

                  logger.i('✅ Meal logged: $mealType');
                  
                  // Invalidate providers to refresh UI with new meal
                  ref.invalidate(todaysDietLogsProvider);
                  ref.invalidate(dietLogsForDateProvider);
                  
                  // Give the invalidation time to propagate
                  await Future.delayed(const Duration(milliseconds: 500));

                  if (context.mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Meal logged! 🍽️'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                } catch (e) {
                  logger.e('❌ Error logging meal: $e');
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: const Text('Log Meal'),
            ),
          ],
        );
      },
      loading: () => AlertDialog(
        title: const Text('Loading Meal Types...'),
        content: const SizedBox(
          height: 100,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (err, stack) => AlertDialog(
        title: const Text('Error Loading Meal Types'),
        content: Text('Error: $err'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
