# Period Tracking Features - Test Guide

## Test Screen Location
- File: `lib/presentation/pages/screens/period_tracking_test_screen.dart`
- Import in your main.dart or routing and navigate to see all 6 features

## Features to Test

### 1. 🆕 Period Started
**What it does:**
- Opens a date picker to select when your period started
- Auto-calculates the end date based on your menstrual_length setting
- Validates that the start date is AFTER the previous period ended
- Creates a new cycle entry

**To test:**
1. Tap FAB → "Period Started"
2. Select a date (e.g., today)
3. Tap "Confirm Period Start"
4. Expected: Should create new cycle and show success message

**Validation rules:**
- Date must be after previous period ended
- Auto-calculates end_date = start_date + menstrual_length days

---

### 2. ✓ Period Ended
**What it does:**
- Opens a date picker to select when your period ended
- Calculates actual menstrual length
- Updates the cycles table with end_date

**To test:**
1. Tap FAB → "Period Ended"
2. Select a date (e.g., 5 days from now)
3. Tap "Confirm Period End"
4. Expected: Should show duration and save to database

**Validation rules:**
- End date must be > start date
- End date must be <= today

---

### 3. ✏️ Edit Period
**What it does:**
- Allows editing the start or end date of current period
- Updates last_period_date if changing start
- Updates cycles.end_date if changing end

**To test:**
1. Tap FAB → "Edit Period"
2. Modify start or end date
3. Tap "Save Changes"
4. Expected: Should update dates without breaking cycle chain

**Validation rules:**
- Period must be ≥ 2 days long
- End date must be > start date

---

### 4. ⚙️ Edit Cycle Settings
**What it does:**
- Adjust cycle length (21-35 days)
- Adjust menstrual length (2-10 days)
- Adjust luteal phase length (10-18 days)
- Invalidates all phase calculations when changed

**To test:**
1. Tap FAB → "Edit Cycle Settings"
2. Adjust sliders (e.g., cycle 30, menstrual 6, luteal 15)
3. Tap "Save Settings"
4. Expected: Should update user_profiles and recalculate all phases

**Validation:**
- Cycle: 21-35 days
- Menstrual: 2-10 days
- Luteal: 10-18 days

---

### 5. 📝 Daily Logging
**What it does:**
- Log flow intensity (0-5 scale)
- Log symptoms (cramps, bloating, headache, etc.)
- Add notes for the day

**To test:**
1. Tap FAB → "Daily Logging"
2. Pick a date
3. Set flow intensity slider
4. Check symptoms (e.g., "Cramps", "Fatigue")
5. Add a note
6. Tap "Save Log"
7. Expected: Should save to cycle_entries table

**Features:**
- Flow scale: 0=None, 1=Spotting, 2=Light, 3=Moderate, 4=Heavy, 5=Very Heavy
- Multiple symptoms selectable
- Free-text notes support

---

### 6. ℹ️ Legend
**What it does:**
- Displays all 4 cycle phases with:
  - Dynamic day ranges (calculated from your cycle settings)
  - Phase descriptions
  - Color coding

**To test:**
1. Tap FAB → "Legend"
2. View the phases (Menstrual, Follicular, Ovulation, Luteal)
3. Expected: Day ranges should match your cycle settings

**Dynamic calculation:**
- Menstrual: Days 1 to menstrual_length
- Follicular: Days (menstrual_length + 1) to (cycle_length - luteal_phase_length - 2)
- Ovulation: Days (cycle_length - luteal_phase_length - 1) to (cycle_length - luteal_phase_length + 1)
- Luteal: Days (cycle_length - luteal_phase_length + 2) to cycle_length

---

## Known Issues to Watch For

### Potential Issues
1. **Daily logging not saving**: Provider needs cycle_entries table schema
2. **Period ended validation**: Make sure start date is set first
3. **Database connection**: Verify Supabase client is configured
4. **RLS policies**: Ensure user can read/write to their own cycles and entries

### Testing Prerequisites
- [ ] User must be authenticated (onboarding completed)
- [ ] Supabase client must be configured
- [ ] Database tables must exist: user_profiles, cycles
- [ ] (Optional) cycle_entries table for daily logging

---

## Success Criteria

✅ All 6 FAB actions open modals without crashes
✅ Date pickers work and show selected dates
✅ Sliders show real-time value updates
✅ Checkboxes for symptoms can be selected/deselected
✅ Submit buttons show loading state
✅ Success messages appear on save
✅ Error messages show for invalid inputs
✅ Modals close after successful save
✅ Legend displays correct phase day ranges

---

## Next Steps

1. **Test on real device/emulator** using `period_tracking_test_screen.dart`
2. **Verify database saves** by checking Supabase directly
3. **Check logs** for any error messages from providers
4. **Integrate into my_cycle_screen** once verified working
5. **Add context-aware calendar taps** to show different options by date
6. **Commit feature** once all tests pass
