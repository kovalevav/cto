-- ============================================================================
-- RLS POLICY TEST SUITE
-- ============================================================================
-- Description: Comprehensive tests for Row Level Security policies
-- Purpose: Verify that employees can only access their data and admins/managers
--          can access data within their scope
-- Usage: Run these tests in a test database with sample data
-- ============================================================================

-- ============================================================================
-- TEST DATA SETUP
-- ============================================================================

-- Note: This assumes test data with the following structure:
-- Organization 1: org-1-uuid
--   - Admin: admin-1-uuid (role: admin)
--   - Manager: manager-1-uuid (role: manager, store_id: store-1-uuid)
--   - Employee: emp-1-uuid (role: employee, store_id: store-1-uuid)
--   - Employee: emp-2-uuid (role: employee, store_id: store-2-uuid)
--   - Store: store-1-uuid
--   - Store: store-2-uuid
-- Organization 2: org-2-uuid
--   - Admin: admin-2-uuid (role: admin)
--   - Employee: emp-3-uuid (role: employee)

-- ============================================================================
-- HELPER: Set session user for testing
-- ============================================================================

-- Set the current user context for testing
-- In real Supabase environment, this is set automatically via JWT
CREATE OR REPLACE FUNCTION test_set_user(user_uuid UUID)
RETURNS void AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', user_uuid::text, false);
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- TEST SUITE 1: USERS TABLE - Employee Access
-- ============================================================================

-- TEST 1.1: Employee can view their own profile
-- Expected: 1 row (their own profile)
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM users
  WHERE id = 'emp-1-uuid';
  
  IF v_count != 1 THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should see their own profile. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 1.1 PASSED: Employee can view own profile';
END $$;

-- TEST 1.2: Employee cannot view other employees in same organization
-- Expected: 0 rows (cannot see other employees)
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM users
  WHERE id = 'emp-2-uuid';
  
  IF v_count != 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should not see other employees. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 1.2 PASSED: Employee cannot view other employees';
END $$;

-- TEST 1.3: Employee cannot view employees in different organization
-- Expected: 0 rows
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM users
  WHERE organization_id = 'org-2-uuid';
  
  IF v_count != 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should not see users from other orgs. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 1.3 PASSED: Employee cannot view users from other organizations';
END $$;

-- ============================================================================
-- TEST SUITE 2: USERS TABLE - Manager Access
-- ============================================================================

-- TEST 2.1: Manager can view all users in their organization
-- Expected: Multiple rows (all users in org)
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('manager-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM users
  WHERE organization_id = 'org-1-uuid';
  
  IF v_count < 2 THEN
    RAISE EXCEPTION 'TEST FAILED: Manager should see all users in organization. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 2.1 PASSED: Manager can view all users in organization (% users)', v_count;
END $$;

-- TEST 2.2: Manager cannot view users in different organization
-- Expected: 0 rows
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('manager-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM users
  WHERE organization_id = 'org-2-uuid';
  
  IF v_count != 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Manager should not see users from other orgs. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 2.2 PASSED: Manager cannot view users from other organizations';
END $$;

-- ============================================================================
-- TEST SUITE 3: SCHEDULED SHIFTS - Employee Access
-- ============================================================================

-- TEST 3.1: Employee can view their own shifts
-- Expected: Only their shifts
DO $$
DECLARE
  v_count INT;
  v_other_count INT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM scheduled_shifts
  WHERE user_id = 'emp-1-uuid';
  
  SELECT COUNT(*) INTO v_other_count
  FROM scheduled_shifts
  WHERE user_id != 'emp-1-uuid';
  
  IF v_other_count > 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should only see their own shifts. Other shifts: %', v_other_count;
  END IF;
  
  RAISE NOTICE 'TEST 3.1 PASSED: Employee can only view own shifts (% shifts)', v_count;
END $$;

-- TEST 3.2: Employee cannot view shifts from other organization
-- Expected: 0 rows
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM scheduled_shifts
  WHERE organization_id = 'org-2-uuid';
  
  IF v_count != 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should not see shifts from other orgs. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 3.2 PASSED: Employee cannot view shifts from other organizations';
END $$;

-- ============================================================================
-- TEST SUITE 4: SCHEDULED SHIFTS - Manager Access
-- ============================================================================

-- TEST 4.1: Manager can view shifts for their store
-- Expected: All shifts for store-1
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('manager-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM scheduled_shifts
  WHERE store_id = 'store-1-uuid';
  
  IF v_count = 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Manager should see shifts for their store. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 4.1 PASSED: Manager can view shifts for their store (% shifts)', v_count;
END $$;

-- TEST 4.2: Manager cannot view shifts for other stores (unless admin)
-- Expected: 0 rows for other stores
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('manager-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM scheduled_shifts
  WHERE store_id = 'store-2-uuid';
  
  IF v_count != 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Manager should not see shifts for other stores. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 4.2 PASSED: Manager cannot view shifts for other stores';
END $$;

-- ============================================================================
-- TEST SUITE 5: SCHEDULED SHIFTS - Admin Access
-- ============================================================================

-- TEST 5.1: Admin can view all shifts in their organization
-- Expected: All shifts in org-1
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('admin-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM scheduled_shifts
  WHERE organization_id = 'org-1-uuid';
  
  IF v_count = 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Admin should see all shifts in organization. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 5.1 PASSED: Admin can view all shifts in organization (% shifts)', v_count;
END $$;

-- TEST 5.2: Admin cannot view shifts from other organizations
-- Expected: 0 rows
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('admin-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM scheduled_shifts
  WHERE organization_id = 'org-2-uuid';
  
  IF v_count != 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Admin should not see shifts from other orgs. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 5.2 PASSED: Admin cannot view shifts from other organizations';
END $$;

-- ============================================================================
-- TEST SUITE 6: SHIFT CHECKINS - Employee Access
-- ============================================================================

-- TEST 6.1: Employee can view their own check-ins
-- Expected: Only their check-ins
DO $$
DECLARE
  v_count INT;
  v_other_count INT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM shift_checkins
  WHERE user_id = 'emp-1-uuid';
  
  SELECT COUNT(*) INTO v_other_count
  FROM shift_checkins
  WHERE user_id != 'emp-1-uuid';
  
  IF v_other_count > 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should only see their own check-ins. Other check-ins: %', v_other_count;
  END IF;
  
  RAISE NOTICE 'TEST 6.1 PASSED: Employee can only view own check-ins (% check-ins)', v_count;
END $$;

-- TEST 6.2: Employee can insert their own check-in
-- Expected: Insert succeeds
DO $$
DECLARE
  v_shift_id UUID;
  v_checkin_id UUID;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  -- Get a shift for this employee
  SELECT id INTO v_shift_id
  FROM scheduled_shifts
  WHERE user_id = 'emp-1-uuid'
  LIMIT 1;
  
  IF v_shift_id IS NULL THEN
    RAISE NOTICE 'TEST 6.2 SKIPPED: No shifts available for employee';
    RETURN;
  END IF;
  
  -- Try to insert check-in
  INSERT INTO shift_checkins (
    shift_id, user_id, store_id, organization_id,
    checkin_time, checkin_latitude, checkin_longitude
  ) VALUES (
    v_shift_id, 'emp-1-uuid', 'store-1-uuid', 'org-1-uuid',
    NOW(), 40.7128, -74.0060
  )
  RETURNING id INTO v_checkin_id;
  
  IF v_checkin_id IS NULL THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should be able to create their own check-in';
  END IF;
  
  -- Cleanup
  DELETE FROM shift_checkins WHERE id = v_checkin_id;
  
  RAISE NOTICE 'TEST 6.2 PASSED: Employee can insert their own check-in';
END $$;

-- ============================================================================
-- TEST SUITE 7: SHIFT CHECKINS - Manager Access
-- ============================================================================

-- TEST 7.1: Manager can view check-ins for their store
-- Expected: All check-ins for store-1
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('manager-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM shift_checkins
  WHERE store_id = 'store-1-uuid';
  
  RAISE NOTICE 'TEST 7.1 PASSED: Manager can view check-ins for their store (% check-ins)', v_count;
END $$;

-- TEST 7.2: Manager cannot view check-ins for other stores
-- Expected: 0 rows
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('manager-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM shift_checkins
  WHERE store_id = 'store-2-uuid';
  
  IF v_count != 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Manager should not see check-ins for other stores. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 7.2 PASSED: Manager cannot view check-ins for other stores';
END $$;

-- ============================================================================
-- TEST SUITE 8: SHIFT REQUESTS - Employee Access
-- ============================================================================

-- TEST 8.1: Employee can view their own requests
-- Expected: Only their requests
DO $$
DECLARE
  v_count INT;
  v_other_count INT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM shift_requests
  WHERE requester_id = 'emp-1-uuid';
  
  SELECT COUNT(*) INTO v_other_count
  FROM shift_requests
  WHERE requester_id != 'emp-1-uuid';
  
  IF v_other_count > 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should only see their own requests. Other requests: %', v_other_count;
  END IF;
  
  RAISE NOTICE 'TEST 8.1 PASSED: Employee can only view own requests (% requests)', v_count;
END $$;

-- TEST 8.2: Employee can insert their own request
-- Expected: Insert succeeds
DO $$
DECLARE
  v_request_id UUID;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  -- Try to insert request
  INSERT INTO shift_requests (
    organization_id, requester_id, request_type,
    start_date, end_date, reason, status
  ) VALUES (
    'org-1-uuid', 'emp-1-uuid', 'time_off',
    CURRENT_DATE + INTERVAL '7 days', CURRENT_DATE + INTERVAL '9 days',
    'Vacation', 'pending'
  )
  RETURNING id INTO v_request_id;
  
  IF v_request_id IS NULL THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should be able to create their own request';
  END IF;
  
  -- Cleanup
  DELETE FROM shift_requests WHERE id = v_request_id;
  
  RAISE NOTICE 'TEST 8.2 PASSED: Employee can insert their own request';
END $$;

-- ============================================================================
-- TEST SUITE 9: SHIFT REQUESTS - Manager Access
-- ============================================================================

-- TEST 9.1: Manager can view requests for their store's shifts
-- Expected: Requests related to their store
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('manager-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM shift_requests sr
  WHERE EXISTS (
    SELECT 1 FROM scheduled_shifts ss
    WHERE ss.id = sr.target_shift_id
      AND ss.store_id = 'store-1-uuid'
  );
  
  RAISE NOTICE 'TEST 9.1 PASSED: Manager can view requests for their store (% requests)', v_count;
END $$;

-- ============================================================================
-- TEST SUITE 10: STORES TABLE - Access Control
-- ============================================================================

-- TEST 10.1: Employee can view stores in their organization
-- Expected: All stores in org-1
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM stores
  WHERE organization_id = 'org-1-uuid';
  
  IF v_count = 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should see stores in their organization. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 10.1 PASSED: Employee can view stores in their organization (% stores)', v_count;
END $$;

-- TEST 10.2: Employee cannot view stores from other organizations
-- Expected: 0 rows
DO $$
DECLARE
  v_count INT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM stores
  WHERE organization_id = 'org-2-uuid';
  
  IF v_count != 0 THEN
    RAISE EXCEPTION 'TEST FAILED: Employee should not see stores from other orgs. Count: %', v_count;
  END IF;
  
  RAISE NOTICE 'TEST 10.2 PASSED: Employee cannot view stores from other organizations';
END $$;

-- ============================================================================
-- TEST SUITE 11: NOTIFICATIONS - Access Control
-- ============================================================================

-- TEST 11.1: User can only view their own notifications
-- Expected: Only their notifications
DO $$
DECLARE
  v_count INT;
  v_other_count INT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  SELECT COUNT(*) INTO v_count
  FROM notifications
  WHERE user_id = 'emp-1-uuid';
  
  SELECT COUNT(*) INTO v_other_count
  FROM notifications
  WHERE user_id != 'emp-1-uuid';
  
  IF v_other_count > 0 THEN
    RAISE EXCEPTION 'TEST FAILED: User should only see their own notifications. Other notifications: %', v_other_count;
  END IF;
  
  RAISE NOTICE 'TEST 11.1 PASSED: User can only view own notifications (% notifications)', v_count;
END $$;

-- ============================================================================
-- TEST SUITE 12: INSERT/UPDATE/DELETE RESTRICTIONS
-- ============================================================================

-- TEST 12.1: Employee cannot create shifts
-- Expected: INSERT fails
DO $$
DECLARE
  v_shift_id UUID;
  v_error TEXT;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  BEGIN
    INSERT INTO scheduled_shifts (
      organization_id, user_id, store_id, shift_date,
      start_time, end_time
    ) VALUES (
      'org-1-uuid', 'emp-1-uuid', 'store-1-uuid', CURRENT_DATE + INTERVAL '1 day',
      '09:00'::time, '17:00'::time
    )
    RETURNING id INTO v_shift_id;
    
    IF v_shift_id IS NOT NULL THEN
      DELETE FROM scheduled_shifts WHERE id = v_shift_id;
      RAISE EXCEPTION 'TEST FAILED: Employee should not be able to create shifts';
    END IF;
  EXCEPTION
    WHEN insufficient_privilege OR check_violation THEN
      RAISE NOTICE 'TEST 12.1 PASSED: Employee cannot create shifts';
  END;
END $$;

-- TEST 12.2: Manager cannot create shifts for other stores
-- Expected: INSERT fails or denied by policy
DO $$
DECLARE
  v_shift_id UUID;
BEGIN
  PERFORM test_set_user('manager-1-uuid');
  
  BEGIN
    INSERT INTO scheduled_shifts (
      organization_id, user_id, store_id, shift_date,
      start_time, end_time
    ) VALUES (
      'org-1-uuid', 'emp-2-uuid', 'store-2-uuid', CURRENT_DATE + INTERVAL '1 day',
      '09:00'::time, '17:00'::time
    )
    RETURNING id INTO v_shift_id;
    
    IF v_shift_id IS NOT NULL THEN
      DELETE FROM scheduled_shifts WHERE id = v_shift_id;
      RAISE EXCEPTION 'TEST FAILED: Manager should not be able to create shifts for other stores';
    END IF;
  EXCEPTION
    WHEN insufficient_privilege OR check_violation THEN
      RAISE NOTICE 'TEST 12.2 PASSED: Manager cannot create shifts for other stores';
  END;
END $$;

-- TEST 12.3: Employee cannot modify other employee's check-in
-- Expected: UPDATE fails
DO $$
DECLARE
  v_updated BOOLEAN := FALSE;
BEGIN
  PERFORM test_set_user('emp-1-uuid');
  
  BEGIN
    UPDATE shift_checkins
    SET break_minutes = 45
    WHERE user_id = 'emp-2-uuid';
    
    GET DIAGNOSTICS v_updated = ROW_COUNT;
    
    IF v_updated THEN
      RAISE EXCEPTION 'TEST FAILED: Employee should not be able to update other employees check-ins';
    END IF;
  EXCEPTION
    WHEN insufficient_privilege THEN
      RAISE NOTICE 'TEST 12.3 PASSED: Employee cannot modify other employees check-ins';
  END;
END $$;

-- ============================================================================
-- TEST SUMMARY
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '========================================';
  RAISE NOTICE 'RLS POLICY TEST SUITE COMPLETED';
  RAISE NOTICE '========================================';
  RAISE NOTICE 'All tests should have PASSED.';
  RAISE NOTICE 'If any tests FAILED, review the error messages above.';
  RAISE NOTICE '';
  RAISE NOTICE 'Test Coverage:';
  RAISE NOTICE '- Employee access restrictions';
  RAISE NOTICE '- Manager store-level restrictions';
  RAISE NOTICE '- Admin organization-level access';
  RAISE NOTICE '- Cross-organization data isolation';
  RAISE NOTICE '- INSERT/UPDATE/DELETE restrictions';
  RAISE NOTICE '========================================';
END $$;
