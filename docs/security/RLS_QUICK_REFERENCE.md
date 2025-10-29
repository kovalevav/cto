# RLS Quick Reference Guide

Quick reference for common Row Level Security operations in ShiftTracker.

## Current User Context Functions

```sql
-- Get current user's UUID
SELECT auth.uid();

-- Get current user's role (employee, manager, admin)
SELECT auth.user_role();

-- Get current user's organization UUID
SELECT auth.user_organization_id();

-- Get current user's store UUID
SELECT auth.user_store_id();

-- Check if current user is admin
SELECT auth.is_admin();

-- Check if current user is manager or admin
SELECT auth.is_manager();

-- Check if current user manages specific store
SELECT auth.manages_store('store-uuid');
```

## Checking RLS Status

```sql
-- List all tables and their RLS status
SELECT 
  schemaname, 
  tablename, 
  rowsecurity as rls_enabled
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;

-- List all policies
SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  cmd as operation,
  roles
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;

-- Get specific policy definition
SELECT pg_get_policydef(oid) 
FROM pg_policy 
WHERE policyname = 'policy_name';
```

## Testing Policies Manually

```sql
-- Test as specific user
BEGIN;
SET LOCAL request.jwt.claims = '{"sub": "user-uuid-here"}';

-- Run your queries here
SELECT * FROM scheduled_shifts;

-- Check what you see
SELECT COUNT(*) FROM scheduled_shifts;

ROLLBACK;
```

## Common Access Patterns by Role

### Employee

```sql
-- View my profile
SELECT * FROM users WHERE id = auth.uid();

-- View my schedule
SELECT * FROM scheduled_shifts 
WHERE shift_date >= CURRENT_DATE 
ORDER BY shift_date;

-- Check in
INSERT INTO shift_checkins (shift_id, user_id, store_id, organization_id, checkin_time, checkin_latitude, checkin_longitude)
VALUES ($1, auth.uid(), $2, $3, NOW(), $4, $5);

-- Check out
UPDATE shift_checkins 
SET checkout_time = NOW(), checkout_latitude = $1, checkout_longitude = $2
WHERE id = $3 AND user_id = auth.uid();

-- Submit request
INSERT INTO shift_requests (organization_id, requester_id, request_type, start_date, end_date, reason, status)
VALUES (auth.user_organization_id(), auth.uid(), $1, $2, $3, $4, 'pending');
```

### Manager

```sql
-- View employees in my organization
SELECT * FROM users WHERE organization_id = auth.user_organization_id();

-- View shifts for my store today
SELECT ss.*, u.full_name
FROM scheduled_shifts ss
JOIN users u ON ss.user_id = u.id
WHERE ss.shift_date = CURRENT_DATE
ORDER BY ss.start_time;
-- RLS automatically filters to manager's store

-- Create shift for employee
INSERT INTO scheduled_shifts (organization_id, user_id, store_id, shift_date, start_time, end_time)
VALUES (auth.user_organization_id(), $1, auth.user_store_id(), $2, $3, $4);
-- Can only create for manager's store

-- Approve request
UPDATE shift_requests
SET status = 'approved', reviewed_by = auth.uid(), reviewed_at = NOW(), review_notes = $1
WHERE id = $2 AND status = 'pending';
-- RLS ensures request affects manager's store
```

### Admin

```sql
-- View all users in organization
SELECT * FROM users WHERE organization_id = auth.user_organization_id();

-- View all shifts in organization
SELECT * FROM scheduled_shifts 
WHERE organization_id = auth.user_organization_id()
ORDER BY shift_date, start_time;

-- Create new user
INSERT INTO users (id, organization_id, email, full_name, role, store_id)
VALUES ($1, auth.user_organization_id(), $2, $3, $4, $5);

-- Update organization settings
UPDATE organizations
SET settings = $1
WHERE id = auth.user_organization_id();

-- View audit logs
SELECT * FROM audit_logs
WHERE organization_id = auth.user_organization_id()
ORDER BY created_at DESC
LIMIT 100;
```

## Troubleshooting

### No Rows Returned

```sql
-- Check if you're authenticated
SELECT auth.uid(); -- Should return UUID, not NULL

-- Check your organization
SELECT organization_id FROM users WHERE id = auth.uid();

-- Check if data exists (needs service role or RLS disabled temporarily)
SELECT COUNT(*) FROM scheduled_shifts WHERE id = 'shift-uuid';
```

### Permission Denied

```sql
-- Check your role
SELECT role FROM users WHERE id = auth.uid();

-- Check policies for the table
SELECT * FROM pg_policies WHERE tablename = 'table_name';

-- Check if RLS is enabled
SELECT rowsecurity FROM pg_tables WHERE tablename = 'table_name';
```

### Checking What You Can See

```sql
-- Count what you can access
SELECT 
  'users' as table_name, COUNT(*) as visible_rows FROM users
UNION ALL
SELECT 'scheduled_shifts', COUNT(*) FROM scheduled_shifts
UNION ALL
SELECT 'shift_checkins', COUNT(*) FROM shift_checkins
UNION ALL
SELECT 'shift_requests', COUNT(*) FROM shift_requests
UNION ALL
SELECT 'stores', COUNT(*) FROM stores;
```

## Policy Patterns

### Employee Pattern (Own Data Only)

```sql
-- SELECT policy
CREATE POLICY "table_select_own" ON table_name
  FOR SELECT
  USING (auth.uid() = user_id);

-- INSERT policy
CREATE POLICY "table_insert_own" ON table_name
  FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- UPDATE policy
CREATE POLICY "table_update_own" ON table_name
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);
```

### Manager Pattern (Store-Scoped)

```sql
-- SELECT policy
CREATE POLICY "table_select_manager" ON table_name
  FOR SELECT
  USING (
    organization_id = auth.user_organization_id()
    AND (
      auth.is_admin()
      OR (auth.user_role() = 'manager' AND store_id = auth.user_store_id())
    )
  );
```

### Admin Pattern (Organization-Scoped)

```sql
-- SELECT policy
CREATE POLICY "table_select_admin" ON table_name
  FOR SELECT
  USING (organization_id = auth.user_organization_id() AND auth.is_admin());

-- INSERT policy
CREATE POLICY "table_insert_admin" ON table_name
  FOR INSERT
  WITH CHECK (organization_id = auth.user_organization_id() AND auth.is_admin());
```

## Emergency Operations (Development Only!)

### Temporarily Disable RLS

```sql
-- Disable RLS on a table
ALTER TABLE table_name DISABLE ROW LEVEL SECURITY;

-- Re-enable
ALTER TABLE table_name ENABLE ROW LEVEL SECURITY;
```

**⚠️ WARNING**: Never disable RLS in production!

### Drop and Recreate Policy

```sql
-- Drop existing policy
DROP POLICY "policy_name" ON table_name;

-- Create new policy
CREATE POLICY "policy_name" ON table_name
  FOR SELECT
  USING (your_new_logic);
```

## Performance Tips

```sql
-- Check if helper functions are being called efficiently
EXPLAIN ANALYZE
SELECT * FROM scheduled_shifts WHERE shift_date = CURRENT_DATE;

-- Ensure indexed columns are used in policies
-- These should already be indexed:
-- - organization_id
-- - user_id  
-- - store_id

-- Check index usage
SELECT 
  schemaname,
  tablename,
  indexname,
  idx_scan as index_scans
FROM pg_stat_user_indexes
WHERE schemaname = 'public'
ORDER BY idx_scan DESC;
```

## Useful Queries

### Audit Current Policies

```sql
-- Count policies per table
SELECT tablename, COUNT(*) as policy_count
FROM pg_policies
WHERE schemaname = 'public'
GROUP BY tablename
ORDER BY policy_count DESC;

-- Find tables without policies
SELECT tablename
FROM pg_tables
WHERE schemaname = 'public'
  AND tablename NOT IN (
    SELECT DISTINCT tablename FROM pg_policies WHERE schemaname = 'public'
  )
ORDER BY tablename;

-- Find tables with RLS enabled but no policies
SELECT t.tablename
FROM pg_tables t
WHERE t.schemaname = 'public'
  AND t.rowsecurity = true
  AND NOT EXISTS (
    SELECT 1 FROM pg_policies p 
    WHERE p.schemaname = t.schemaname 
    AND p.tablename = t.tablename
  );
```

### Test Data Isolation

```sql
-- Check organization isolation
-- (Run as different users and compare results)
SELECT 
  organization_id,
  COUNT(DISTINCT user_id) as employees,
  COUNT(*) as total_shifts
FROM scheduled_shifts
GROUP BY organization_id;
```

## Documentation Links

- Full RLS Documentation: `/docs/security/rls-policies.md`
- Database Schema: `/docs/database/schema-spec.md`
- Migration File: `/supabase/migrations/00000000000014_create_rls_policies.sql`
- Test Suite: `/supabase/tests/rls_policy_tests.sql`

---

**Last Updated**: 2024  
**For**: ShiftTracker Application
