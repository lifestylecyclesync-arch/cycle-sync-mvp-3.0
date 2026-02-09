# Row-Level Security (RLS) Testing Guide

## Prerequisites
- Access to Supabase SQL Editor
- Your Supabase project deployed with the updated schema
- Test user accounts created (we'll use UUIDs from auth.users table)

---

## Step 1: Deploy the Schema

1. Go to Supabase Dashboard → SQL Editor
2. Run the updated `complete_database_schema.sql` file
3. Verify all tables created and RLS policies applied

**To verify RLS is enabled:**
```sql
-- Check RLS status on all tables
SELECT schemaname, tablename, rowsecurity
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;
```

Expected output: All tables should have `rowsecurity = true`

---

## Step 2: Test Reference Data (Public Read Access)

### Test 2.1: Verify Authenticated Users Can Read Reference Data
```sql
-- As authenticated user, read reference data
SELECT * FROM cycle_phases;
SELECT * FROM lifestyle_categories;
SELECT COUNT(*) FROM cycle_phase_recommendations;
```
✅ **Expected**: Data should be visible (returns rows)

---

### Test 2.2: Verify Users Cannot Modify Reference Data
```sql
-- Try to INSERT into reference table (should fail)
INSERT INTO cycle_phases (phase_name, phase_number, description)
VALUES ('Test', 99, 'Should fail');
```
❌ **Expected**: Permission denied error (RLS policy denies write)

---

## Step 3: Test User-Specific Data Isolation

### Setup: Create Test Data
First, get your authenticated user ID from the auth table:
```sql
-- Find your user ID
SELECT id, email FROM auth.users LIMIT 1;
```

Copy the UUID. We'll call it `YOUR_USER_ID`.

### Test 3.1: Insert User Profile for Testing
```sql
-- Insert a user profile (replace YOUR_USER_ID)
INSERT INTO user_profiles (user_id, name, cycle_length, menstrual_length, last_period_date)
VALUES (
  'YOUR_USER_ID'::uuid,
  'Test User',
  28,
  5,
  NOW() - INTERVAL '14 days'
);
```
✅ **Expected**: Insert succeeds (you own this record)

---

### Test 3.2: Verify You Can READ Your Own Data
```sql
-- Should see your own profile
SELECT * FROM user_profiles WHERE user_id = 'YOUR_USER_ID'::uuid;
```
✅ **Expected**: Returns 1 row (your profile)

---

### Test 3.3: Verify You CANNOT READ Other Users' Data
This requires simulating another user. In Supabase:
1. Create another test user account (sign up in the app or via Auth tab)
2. Get that user's UUID (`OTHER_USER_ID`)
3. Create a profile for that user

Then run this query AS yourself:
```sql
-- Try to read another user's profile
SELECT * FROM user_profiles WHERE user_id = 'OTHER_USER_ID'::uuid;
```
❌ **Expected**: Returns 0 rows (RLS policy blocks it)

---

### Test 3.4: Verify You CANNOT UPDATE Another User's Data
```sql
-- Try to update another user's profile (should fail)
UPDATE user_profiles 
SET name = 'Hacked' 
WHERE user_id = 'OTHER_USER_ID'::uuid;
```
❌ **Expected**: 0 rows updated (RLS policy blocks it)

---

### Test 3.5: Verify You CAN UPDATE Your Own Data
```sql
-- Update your own profile (should succeed)
UPDATE user_profiles 
SET name = 'Updated Name' 
WHERE user_id = 'YOUR_USER_ID'::uuid;
```
✅ **Expected**: 1 row updated

---

## Step 4: Test Logging Tables (Fitness, Diet, Fasting)

### Test 4.1: Insert Fitness Log for Your User
```sql
-- Insert fitness log
INSERT INTO fitness_logs (user_id, activity_date, activity_type, duration_minutes, intensity)
VALUES (
  'YOUR_USER_ID'::uuid,
  CURRENT_DATE,
  'Cardio',
  30,
  'High'
);
```
✅ **Expected**: Insert succeeds

---

### Test 4.2: Verify You Can READ Your Fitness Logs
```sql
-- Read your own fitness logs
SELECT * FROM fitness_logs WHERE user_id = 'YOUR_USER_ID'::uuid;
```
✅ **Expected**: Returns your logs

---

### Test 4.3: Verify You CANNOT READ Other Users' Fitness Logs
```sql
-- Try to read another user's fitness logs
SELECT * FROM fitness_logs WHERE user_id = 'OTHER_USER_ID'::uuid;
```
❌ **Expected**: Returns 0 rows (RLS policy blocks it)

---

## Step 5: Test From App (Flutter Client)

After verifying SQL works, test from your Flutter app:

### Test 5.1: Login as User A
1. Open the app
2. Sign up / Login as User A
3. Go to Fitness screen and log an activity
4. Verify data saves

### Test 5.2: Login as User B (Different Device/Browser)
1. Open incognito/private window
2. Sign up / Login as User B
3. Go to Fitness screen
4. Verify you see ONLY User B's activities (not User A's)

### Test 5.3: Switch Back to User A
1. Clear cache / logout and login as User A again
2. Verify you see ONLY User A's activities

---

## Troubleshooting

### Error: "new row violates row-level security policy"
**Cause**: Trying to insert/update with wrong user_id
**Fix**: Ensure the user_id matches the authenticated user (auth.uid())

### Error: "permission denied for schema public"
**Cause**: Not authenticated or wrong role
**Fix**: Ensure you're testing as `authenticated` role, not `anon`

### Query returns 0 rows unexpectedly
**Cause**: RLS policy blocking the query
**Expected**: This is correct behavior if accessing other user's data
**Verify**: Check the policy logic in the schema

### Reference data not visible
**Cause**: Reference table RLS might have wrong policy
**Fix**: Re-check the `_select_authenticated` policies allow `USING (true)`

---

## Summary Checklist

- [ ] All 11 tables have RLS enabled
- [ ] Reference data readable by all authenticated users
- [ ] Reference data not writable by authenticated users
- [ ] User data only readable by data owner
- [ ] User data only writable by data owner
- [ ] User A cannot see User B's data
- [ ] User B cannot see User A's data
- [ ] Fitness/Diet/Fasting logs isolated per user
- [ ] App works correctly after deployment
- [ ] No console errors related to permissions

---

## Next Steps

✅ Once all tests pass:
1. Commit the schema changes
2. Push to feature branch
3. Create PR with security improvements
4. Merge to main
5. Deploy to production Supabase

📝 Document the security model in README
