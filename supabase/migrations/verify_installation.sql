-- Verification Script for Database Automation Installation
-- Run this after deploying migrations to verify everything is installed correctly

-- ============================================================================
-- Check Functions
-- ============================================================================

SELECT 
  '1. Functions Check' AS check_name,
  COUNT(*) AS installed,
  7 AS expected,
  CASE WHEN COUNT(*) >= 7 THEN '✓ PASS' ELSE '✗ FAIL' END AS status
FROM information_schema.routines
WHERE routine_schema = 'public' 
  AND routine_type = 'FUNCTION'
  AND routine_name IN (
    'calculate_shift_hours',
    'check_shift_conflicts',
    'assign_shift',
    'generate_recurring_shifts',
    'generate_pattern_shifts',
    'approve_shift_request',
    'deny_shift_request'
  );

-- List all installed functions
SELECT 
  '   - ' || routine_name || '(' || 
  COALESCE(
    (SELECT STRING_AGG(parameter_name || ' ' || data_type, ', ' ORDER BY ordinal_position)
     FROM information_schema.parameters p
     WHERE p.specific_name = r.specific_name
       AND parameter_mode = 'IN'),
    'no params'
  ) || ')' AS function_signature
FROM information_schema.routines r
WHERE routine_schema = 'public' 
  AND routine_type = 'FUNCTION'
  AND routine_name IN (
    'calculate_shift_hours',
    'check_shift_conflicts',
    'assign_shift',
    'generate_recurring_shifts',
    'generate_pattern_shifts',
    'approve_shift_request',
    'deny_shift_request'
  )
ORDER BY routine_name;

-- ============================================================================
-- Check Trigger Functions
-- ============================================================================

SELECT 
  '2. Trigger Functions Check' AS check_name,
  COUNT(*) AS installed,
  10 AS expected,
  CASE WHEN COUNT(*) >= 10 THEN '✓ PASS' ELSE '✗ FAIL' END AS status
FROM information_schema.routines
WHERE routine_schema = 'public' 
  AND routine_type = 'FUNCTION'
  AND routine_name IN (
    'update_updated_at_column',
    'calculate_checkin_hours',
    'set_checkin_status',
    'set_request_status',
    'update_request_reviewed_at',
    'notify_shift_assigned',
    'notify_request_status_change',
    'handle_schedule_deletion',
    'validate_shift_times',
    'prevent_past_shift_deletion'
  );

-- List all trigger functions
SELECT 
  '   - ' || routine_name AS trigger_function
FROM information_schema.routines
WHERE routine_schema = 'public' 
  AND routine_type = 'FUNCTION'
  AND routine_name IN (
    'update_updated_at_column',
    'calculate_checkin_hours',
    'set_checkin_status',
    'set_request_status',
    'update_request_reviewed_at',
    'notify_shift_assigned',
    'notify_request_status_change',
    'handle_schedule_deletion',
    'validate_shift_times',
    'prevent_past_shift_deletion'
  )
ORDER BY routine_name;

-- ============================================================================
-- Check Triggers
-- ============================================================================

SELECT 
  '3. Triggers Check' AS check_name,
  COUNT(*) AS installed,
  13 AS min_expected,
  CASE WHEN COUNT(*) >= 13 THEN '✓ PASS' ELSE '✗ FAIL' END AS status
FROM information_schema.triggers
WHERE trigger_schema = 'public';

-- List all triggers by table
SELECT 
  '   - ' || event_object_table || '.' || trigger_name AS trigger_info
FROM information_schema.triggers
WHERE trigger_schema = 'public'
ORDER BY event_object_table, trigger_name;

-- ============================================================================
-- Check Views
-- ============================================================================

SELECT 
  '4. Views Check' AS check_name,
  COUNT(*) AS installed,
  6 AS expected,
  CASE WHEN COUNT(*) >= 6 THEN '✓ PASS' ELSE '✗ FAIL' END AS status
FROM information_schema.views
WHERE table_schema = 'public'
  AND table_name IN (
    'timesheet_view',
    'attendance_summary_view',
    'labor_cost_view',
    'shift_coverage_view',
    'employee_schedule_view',
    'pending_requests_view'
  );

-- List all installed views
SELECT 
  '   - ' || table_name AS view_name
FROM information_schema.views
WHERE table_schema = 'public'
  AND table_name IN (
    'timesheet_view',
    'attendance_summary_view',
    'labor_cost_view',
    'shift_coverage_view',
    'employee_schedule_view',
    'pending_requests_view'
  )
ORDER BY table_name;

-- ============================================================================
-- Test Basic Functionality
-- ============================================================================

-- Test calculate_shift_hours
SELECT 
  '5. Function Test: calculate_shift_hours' AS test_name,
  calculate_shift_hours(
    '2024-01-15 08:00:00'::timestamptz,
    '2024-01-15 16:00:00'::timestamptz,
    30
  ) AS result,
  7.5 AS expected,
  CASE 
    WHEN calculate_shift_hours(
      '2024-01-15 08:00:00'::timestamptz,
      '2024-01-15 16:00:00'::timestamptz,
      30
    ) = 7.5
    THEN '✓ PASS' 
    ELSE '✗ FAIL' 
  END AS status;

-- Test check_shift_conflicts (should return false for non-existent user)
SELECT 
  '6. Function Test: check_shift_conflicts' AS test_name,
  check_shift_conflicts(
    'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'::uuid,
    CURRENT_DATE,
    '09:00'::time,
    '17:00'::time
  ) AS result,
  false AS expected,
  CASE 
    WHEN check_shift_conflicts(
      'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'::uuid,
      CURRENT_DATE,
      '09:00'::time,
      '17:00'::time
    ) = false
    THEN '✓ PASS' 
    ELSE '✗ FAIL' 
  END AS status;

-- ============================================================================
-- Check Required Tables Exist
-- ============================================================================

SELECT 
  '7. Required Tables Check' AS check_name,
  COUNT(*) AS installed,
  9 AS expected,
  CASE WHEN COUNT(*) >= 9 THEN '✓ PASS' ELSE '✗ FAIL' END AS status
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN (
    'organizations',
    'users',
    'stores',
    'shift_templates',
    'scheduled_shifts',
    'shift_checkins',
    'shift_requests',
    'notifications',
    'device_tokens'
  );

-- List missing tables if any
SELECT 
  '   Missing: ' || t.table_name AS missing_table
FROM (VALUES 
  ('organizations'),
  ('users'),
  ('stores'),
  ('shift_templates'),
  ('scheduled_shifts'),
  ('shift_checkins'),
  ('shift_requests'),
  ('notifications'),
  ('device_tokens')
) AS t(table_name)
WHERE NOT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'public'
    AND table_name = t.table_name
);

-- ============================================================================
-- Check Enum Types
-- ============================================================================

SELECT 
  '8. Enum Types Check' AS check_name,
  COUNT(*) AS installed,
  8 AS expected,
  CASE WHEN COUNT(*) >= 8 THEN '✓ PASS' ELSE '✗ FAIL - Run base schema first' END AS status
FROM pg_type
WHERE typname IN (
  'user_role',
  'employment_type',
  'shift_status',
  'checkin_status',
  'request_type',
  'request_status',
  'notification_type',
  'device_platform'
);

-- ============================================================================
-- Summary
-- ============================================================================

SELECT 
  '================================' AS summary,
  'Installation Verification Complete' AS message;

SELECT 
  'Expected Components:' AS summary,
  '  - 7 Functions' AS detail
UNION ALL SELECT '', '  - 10 Trigger Functions'
UNION ALL SELECT '', '  - 13+ Triggers'
UNION ALL SELECT '', '  - 6 Views'
UNION ALL SELECT '', '  - 9 Base Tables'
UNION ALL SELECT '', '  - 8 Enum Types';

-- Check if all tests passed
DO $$
DECLARE
  v_functions INT;
  v_trigger_funcs INT;
  v_triggers INT;
  v_views INT;
  v_tables INT;
  v_enums INT;
  v_all_passed BOOLEAN;
BEGIN
  SELECT COUNT(*) INTO v_functions FROM information_schema.routines
  WHERE routine_schema = 'public' AND routine_type = 'FUNCTION'
    AND routine_name IN ('calculate_shift_hours', 'check_shift_conflicts', 'assign_shift',
      'generate_recurring_shifts', 'generate_pattern_shifts', 'approve_shift_request', 'deny_shift_request');
  
  SELECT COUNT(*) INTO v_trigger_funcs FROM information_schema.routines
  WHERE routine_schema = 'public' AND routine_type = 'FUNCTION'
    AND routine_name IN ('update_updated_at_column', 'calculate_checkin_hours', 'set_checkin_status',
      'set_request_status', 'update_request_reviewed_at', 'notify_shift_assigned',
      'notify_request_status_change', 'handle_schedule_deletion', 'validate_shift_times', 'prevent_past_shift_deletion');
  
  SELECT COUNT(*) INTO v_triggers FROM information_schema.triggers WHERE trigger_schema = 'public';
  
  SELECT COUNT(*) INTO v_views FROM information_schema.views
  WHERE table_schema = 'public' AND table_name IN ('timesheet_view', 'attendance_summary_view',
    'labor_cost_view', 'shift_coverage_view', 'employee_schedule_view', 'pending_requests_view');
  
  SELECT COUNT(*) INTO v_tables FROM information_schema.tables
  WHERE table_schema = 'public' AND table_name IN ('organizations', 'users', 'stores',
    'shift_templates', 'scheduled_shifts', 'shift_checkins', 'shift_requests', 'notifications', 'device_tokens');
  
  SELECT COUNT(*) INTO v_enums FROM pg_type
  WHERE typname IN ('user_role', 'employment_type', 'shift_status', 'checkin_status',
    'request_type', 'request_status', 'notification_type', 'device_platform');
  
  v_all_passed := (v_functions >= 7 AND v_trigger_funcs >= 10 AND v_triggers >= 13 
    AND v_views >= 6 AND v_tables >= 9 AND v_enums >= 8);
  
  IF v_all_passed THEN
    RAISE NOTICE '';
    RAISE NOTICE '======================================';
    RAISE NOTICE '✓ ALL CHECKS PASSED';
    RAISE NOTICE '======================================';
    RAISE NOTICE 'Database automation is fully installed and ready to use.';
    RAISE NOTICE '';
    RAISE NOTICE 'Next Steps:';
    RAISE NOTICE '  1. Run tests from /docs/database/automation-tests.md';
    RAISE NOTICE '  2. Review usage examples in /docs/database/QUICK_REFERENCE.md';
    RAISE NOTICE '  3. Start using functions and views in your application';
  ELSE
    RAISE NOTICE '';
    RAISE NOTICE '======================================';
    RAISE NOTICE '✗ SOME CHECKS FAILED';
    RAISE NOTICE '======================================';
    RAISE NOTICE 'Components Status:';
    RAISE NOTICE '  Functions: % / 7 %', v_functions, CASE WHEN v_functions >= 7 THEN '✓' ELSE '✗' END;
    RAISE NOTICE '  Trigger Functions: % / 10 %', v_trigger_funcs, CASE WHEN v_trigger_funcs >= 10 THEN '✓' ELSE '✗' END;
    RAISE NOTICE '  Triggers: % / 13+ %', v_triggers, CASE WHEN v_triggers >= 13 THEN '✓' ELSE '✗' END;
    RAISE NOTICE '  Views: % / 6 %', v_views, CASE WHEN v_views >= 6 THEN '✓' ELSE '✗' END;
    RAISE NOTICE '  Tables: % / 9 %', v_tables, CASE WHEN v_tables >= 9 THEN '✓' ELSE '✗' END;
    RAISE NOTICE '  Enums: % / 8 %', v_enums, CASE WHEN v_enums >= 8 THEN '✓' ELSE '✗' END;
    RAISE NOTICE '';
    RAISE NOTICE 'Please ensure:';
    RAISE NOTICE '  1. Base schema is created (run schema migrations first)';
    RAISE NOTICE '  2. All three automation migrations have been applied';
    RAISE NOTICE '  3. Check error messages in migration output';
  END IF;
END $$;
