# Onboarding UX Improvements (To-Do)

## Potential Improvements to Address Later

### 1. Clear Screen Context
- When users land on Screen 2 or 3 after login, they don't know where they are
- **Action**: Add a subtitle like "Step 1 of 2: Your Cycle" or a progress indicator
- **Impact**: Better UX clarity and user confidence

### 2. Back Button Logic 
- If a returning user starts at Screen 3 (lifestyle only), pressing back takes them to Screen 2 (cycle data they already entered)
- This might feel redundant
- **Action**: Consider disabling back button or hiding Screen 2 navigation for that case
- **Impact**: Prevents user confusion on returning user flows

### 3. "Skip for now" Behavior
- Makes sense on first-time onboarding, but for Scenario 2c, users already committed to the app
- **Action**: Maybe change button to "Skip" on Screen 3 only during fresh onboarding, or require at least one selection for returning users
- **Impact**: Better UX for committed users

### 4. Success Feedback
- After completing lifestyle selection, users redirect straight to main app
- **Action**: Add a brief success message or confirmation
- **Impact**: More polished, satisfying UX

### 5. Screen Titles/Labels
- Screen 2 could say "Your Cycle Information" (not just "Tell us about your cycle")
- Screen 3 could say "Complete Your Profile" or similar
- **Action**: Update screen headers for clarity
- **Impact**: Better contextual messaging

---

## Related Files
- `lib/presentation/pages/screens/onboarding_screen.dart`
- `lib/presentation/providers/onboarding_provider.dart`
- `lib/main.dart`

## Status
📝 Pending implementation
