# Database Security Assessment & Fix for RLS

## Issue Summary

**Table**: `public.cycle_phase_recommendations`  
**Problem**: RLS (Row-Level Security) is disabled on a public table exposed via PostgREST  
**Risk Level**: ⚠️ **MEDIUM** (mitigated by access model, but should be enabled as best practice)

---

## Root Cause

The table is explicitly set to `DISABLE ROW LEVEL SECURITY` in the schema:
```sql
ALTER TABLE cycle_phase_recommendations DISABLE ROW LEVEL SECURITY;
```

This was likely intentional because `cycle_phase_recommendations` is a **reference/lookup table** (not user-specific data). However, Supabase lint tools recommend enabling RLS even for read-only reference data.

---

## Current Security Model

### Current State:
- `cycle_phase_recommendations`: Contains static phase recommendations (follicular, ovulatory, luteal, menstrual)
- Access: `GRANT SELECT ON public.cycle_phase_recommendations TO authenticated;`
- No INSERT/UPDATE/DELETE permissions for users
- Data is identical for all users (not user-specific)

### Why RLS is Currently Disabled:
✅ This table is **read-only reference data** shared across all users  
✅ Users should only have `SELECT` permission (which is granted)  
✅ The threat model is low — all users see the same recommendations

---

## Recommended Fix

Even though this is reference data, enabling RLS is a security best practice. Here's the recommended approach:

### Option 1: Enable RLS with Permissive SELECT (Recommended)

```sql
-- Enable RLS
ALTER TABLE public.cycle_phase_recommendations ENABLE ROW LEVEL SECURITY;

-- Allow all authenticated users to READ (since it's shared reference data)
CREATE POLICY "cycle_phase_recommendations_select_all_authenticated"
  ON public.cycle_phase_recommendations
  FOR SELECT
  TO authenticated
  USING (true);

-- Explicitly deny INSERT/UPDATE/DELETE (defense in depth)
CREATE POLICY "cycle_phase_recommendations_deny_write"
  ON public.cycle_phase_recommendations
  FOR INSERT, UPDATE, DELETE
  TO authenticated
  USING (false);
```

### Option 2: If You Want Anonymous Read Access

```sql
-- Enable RLS
ALTER TABLE public.cycle_phase_recommendations ENABLE ROW LEVEL SECURITY;

-- Allow authenticated users to read
CREATE POLICY "cycle_phase_recommendations_select_authenticated"
  ON public.cycle_phase_recommendations
  FOR SELECT
  TO authenticated
  USING (true);

-- Allow anonymous users to read (e.g., for pre-login educational content)
CREATE POLICY "cycle_phase_recommendations_select_anon"
  ON public.cycle_phase_recommendations
  FOR SELECT
  TO anon
  USING (true);
```

---

## What About Other Tables?

Scan for other tables with RLS disabled:

```sql
-- Current tables with RLS disabled in your schema:
ALTER TABLE cycle_phases DISABLE ROW LEVEL SECURITY;
ALTER TABLE lifestyle_categories DISABLE ROW LEVEL SECURITY;
ALTER TABLE user_profiles DISABLE ROW LEVEL SECURITY;
```

**Assessment**:
- ✅ `cycle_phases`: Reference data (same fix as above)
- ✅ `lifestyle_categories`: Reference data (same fix as above)
- ⚠️ `user_profiles`: **Should have RLS enabled** — this is user-specific data!

---

## Security Improvements Needed

### High Priority: Fix `user_profiles` Table

```sql
ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;

-- Users can only read their own profile
CREATE POLICY "user_profiles_select_own"
  ON public.user_profiles
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

-- Users can only update their own profile
CREATE POLICY "user_profiles_update_own"
  ON public.user_profiles
  FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- Prevent users from deleting profiles (optional — use ON DELETE CASCADE instead)
CREATE POLICY "user_profiles_deny_delete"
  ON public.user_profiles
  FOR DELETE
  TO authenticated
  USING (false);
```

---

## Complete Remediation Checklist

- [ ] Enable RLS on `cycle_phase_recommendations` with permissive SELECT policy
- [ ] Enable RLS on `cycle_phases` with permissive SELECT policy
- [ ] Enable RLS on `lifestyle_categories` with permissive SELECT policy
- [ ] **Enable RLS on `user_profiles`** with strict user-specific policies
- [ ] Test access with different user tokens
- [ ] Run Supabase security lint again to verify compliance
- [ ] Document the access model in comments

---

## Testing the Fix

After applying RLS policies:

```sql
-- Test as authenticated user (should see reference data)
SELECT * FROM cycle_phase_recommendations;

-- Test as another authenticated user (should see same data)
SELECT * FROM cycle_phase_recommendations;

-- Test user_profiles (should only see own profile)
SELECT * FROM user_profiles;
```

---

## Implementation Status

📝 **Pending**: Apply RLS fixes to schema  
🔄 **Next Step**: Deploy updated schema to Supabase
