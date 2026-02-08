import 'package:flutter/material.dart';

/// Period Management FAB with 6 context-aware actions
/// 
/// Always shows all 6 actions:
/// 1. Period Started (🆕) - Log when a new period starts
/// 2. Period Ended (✓) - Mark when bleeding stops  
/// 3. Edit Period (✏️) - Correct existing dates
/// 4. Edit Cycle Settings (⚙️) - Adjust cycle/menstrual/luteal lengths
/// 5. Daily Logging (📝) - Log flow/symptoms for a specific day
/// 6. Legend (ℹ️) - View phase boundaries
class PeriodManagementFAB extends StatefulWidget {
  final VoidCallback onPeriodStarted;
  final VoidCallback onPeriodEnded;
  final VoidCallback onEditPeriod;
  final VoidCallback onEditCycleSettings;
  final VoidCallback onDailyLogging;
  final VoidCallback onLegend;

  const PeriodManagementFAB({
    super.key,
    required this.onPeriodStarted,
    required this.onPeriodEnded,
    required this.onEditPeriod,
    required this.onEditCycleSettings,
    required this.onDailyLogging,
    required this.onLegend,
  });

  @override
  State<PeriodManagementFAB> createState() => _PeriodManagementFABState();
}

class _PeriodManagementFABState extends State<PeriodManagementFAB>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toggleFAB() {
    if (_isExpanded) {
      _animationController.reverse();
    } else {
      _animationController.forward();
    }
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  void _handleAction(VoidCallback callback) {
    callback();
    _toggleFAB(); // Collapse after action
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Expanded menu items
        if (_isExpanded) ...[
          _buildFABMenuItem(
            emoji: 'ℹ️',
            label: 'Legend',
            color: Colors.indigo,
            onTap: () => _handleAction(widget.onLegend),
          ),
          SizedBox(height: 8),
          _buildFABMenuItem(
            emoji: '📝',
            label: 'Daily Logging',
            color: Colors.cyan,
            onTap: () => _handleAction(widget.onDailyLogging),
          ),
          SizedBox(height: 8),
          _buildFABMenuItem(
            emoji: '⚙️',
            label: 'Edit Cycle Settings',
            color: Colors.purple,
            onTap: () => _handleAction(widget.onEditCycleSettings),
          ),
          SizedBox(height: 8),
          _buildFABMenuItem(
            emoji: '✏️',
            label: 'Edit Period',
            color: Colors.orange,
            onTap: () => _handleAction(widget.onEditPeriod),
          ),
          SizedBox(height: 8),
          _buildFABMenuItem(
            emoji: '✓',
            label: 'Period Ended',
            color: Colors.green,
            onTap: () => _handleAction(widget.onPeriodEnded),
          ),
          SizedBox(height: 8),
          _buildFABMenuItem(
            emoji: '🆕',
            label: 'Period Started',
            color: Colors.red,
            onTap: () => _handleAction(widget.onPeriodStarted),
          ),
          SizedBox(height: 16),
        ],

        // Main FAB button
        FloatingActionButton(
          onPressed: _toggleFAB,
          tooltip: 'Period Management',
          backgroundColor: Colors.pink[300],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Transform.rotate(
            angle: _animationController.value * 0.785, // 45 degrees
            child: const Icon(Icons.add, size: 28),
          ),
        ),
      ],
    );
  }

  Widget _buildFABMenuItem({
    required String emoji,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ScaleTransition(
      scale: Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Curves.easeInOut,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(right: 0),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.3), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(emoji, style: TextStyle(fontSize: 18)),
                  SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
