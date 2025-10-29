-- ============================================================================
-- TEST DATA SETUP FOR RLS POLICY TESTING
-- ============================================================================
-- Description: Creates sample data for testing RLS policies
-- Usage: Run this before running rls_policy_tests.sql
-- Note: Uses fixed UUIDs for predictable testing
-- ============================================================================

-- Clean up existing test data (if any)
DELETE FROM shift_checkins WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM shift_requests WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM scheduled_shifts WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM shift_templates WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM device_tokens WHERE user_id IN (
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
  'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
  'cccccccc-cccc-cccc-cccc-cccccccccccc',
  'dddddddd-dddd-dddd-dddd-dddddddddddd',
  'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee',
  'ffffffff-ffff-ffff-ffff-ffffffffffff'
);
DELETE FROM notifications WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM users WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM stores WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM organizations WHERE id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');

-- ============================================================================
-- ORGANIZATION 1: Multi-store organization with admin, manager, employees
-- ============================================================================

INSERT INTO organizations (id, name, slug, timezone) VALUES
  ('11111111-1111-1111-1111-111111111111', 'Test Organization 1', 'test-org-1', 'America/New_York');

-- Stores for Organization 1
INSERT INTO stores (id, organization_id, name, address, city, country, latitude, longitude, geofence_radius_meters) VALUES
  ('10000001-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'Store 1', '123 Main St', 'New York', 'US', 40.7128, -74.0060, 100),
  ('10000001-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', 'Store 2', '456 Broadway', 'New York', 'US', 40.7580, -73.9855, 100);

-- Users for Organization 1
INSERT INTO users (id, organization_id, email, full_name, role, employment_type, hourly_rate, store_id) VALUES
  -- Admin
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'admin1@test.com', 'Admin One', 'admin', 'full_time', 50.00, NULL),
  -- Manager for Store 1
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '11111111-1111-1111-1111-111111111111', 'manager1@test.com', 'Manager One', 'manager', 'full_time', 30.00, '10000001-0000-0000-0000-000000000001'),
  -- Employee at Store 1
  ('cccccccc-cccc-cccc-cccc-cccccccccccc', '11111111-1111-1111-1111-111111111111', 'emp1@test.com', 'Employee One', 'employee', 'full_time', 20.00, '10000001-0000-0000-0000-000000000001'),
  -- Employee at Store 2
  ('dddddddd-dddd-dddd-dddd-dddddddddddd', '11111111-1111-1111-1111-111111111111', 'emp2@test.com', 'Employee Two', 'employee', 'part_time', 18.00, '10000001-0000-0000-0000-000000000002');

-- Update store manager reference
UPDATE stores SET manager_id = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb' WHERE id = '10000001-0000-0000-0000-000000000001';

-- Shift Templates for Organization 1
INSERT INTO shift_templates (id, organization_id, name, default_start_time, default_end_time, break_minutes, color_hex) VALUES
  ('30000001-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'Morning Shift', '08:00'::time, '16:00'::time, 30, '#FF6B6B'),
  ('30000001-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', 'Evening Shift', '16:00'::time, '00:00'::time, 30, '#4ECDC4');

-- Scheduled Shifts for Organization 1
INSERT INTO scheduled_shifts (id, organization_id, user_id, store_id, shift_date, start_time, end_time, status, template_id, break_minutes) VALUES
  -- Employee 1 at Store 1
  ('40000001-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'cccccccc-cccc-cccc-cccc-cccccccccccc', '10000001-0000-0000-0000-000000000001', CURRENT_DATE, '08:00'::time, '16:00'::time, 'scheduled', '30000001-0000-0000-0000-000000000001', 30),
  ('40000001-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', 'cccccccc-cccc-cccc-cccc-cccccccccccc', '10000001-0000-0000-0000-000000000001', CURRENT_DATE + INTERVAL '1 day', '08:00'::time, '16:00'::time, 'scheduled', '30000001-0000-0000-0000-000000000001', 30),
  -- Employee 2 at Store 2
  ('40000001-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111', 'dddddddd-dddd-dddd-dddd-dddddddddddd', '10000001-0000-0000-0000-000000000002', CURRENT_DATE, '16:00'::time, '00:00'::time, 'scheduled', '30000001-0000-0000-0000-000000000002', 30),
  ('40000001-0000-0000-0000-000000000004', '11111111-1111-1111-1111-111111111111', 'dddddddd-dddd-dddd-dddd-dddddddddddd', '10000001-0000-0000-0000-000000000002', CURRENT_DATE + INTERVAL '1 day', '16:00'::time, '00:00'::time, 'scheduled', '30000001-0000-0000-0000-000000000002', 30);

-- Shift Check-ins for Organization 1
INSERT INTO shift_checkins (id, organization_id, shift_id, user_id, store_id, checkin_time, checkin_latitude, checkin_longitude, status) VALUES
  ('50000001-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', '40000001-0000-0000-0000-000000000001', 'cccccccc-cccc-cccc-cccc-cccccccccccc', '10000001-0000-0000-0000-000000000001', CURRENT_DATE + TIME '08:05:00', 40.7128, -74.0060, 'checked_in'),
  ('50000001-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', '40000001-0000-0000-0000-000000000003', 'dddddddd-dddd-dddd-dddd-dddddddddddd', '10000001-0000-0000-0000-000000000002', CURRENT_DATE + TIME '16:03:00', 40.7580, -73.9855, 'checked_in');

-- Shift Requests for Organization 1
INSERT INTO shift_requests (id, organization_id, requester_id, request_type, start_date, end_date, reason, status, target_shift_id) VALUES
  ('60000001-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'time_off', CURRENT_DATE + INTERVAL '7 days', CURRENT_DATE + INTERVAL '9 days', 'Vacation request', 'pending', NULL),
  ('60000001-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'schedule_change', CURRENT_DATE + INTERVAL '2 days', CURRENT_DATE + INTERVAL '2 days', 'Change shift time', 'pending', '40000001-0000-0000-0000-000000000004');

-- Notifications for Organization 1
INSERT INTO notifications (id, organization_id, user_id, notification_type, title, body, related_entity_type, related_entity_id) VALUES
  ('70000001-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'shift_assigned', 'New Shift Assigned', 'You have a new shift tomorrow', 'scheduled_shifts', '40000001-0000-0000-0000-000000000002'),
  ('70000001-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'shift_reminder', 'Shift Starting Soon', 'Your shift starts in 1 hour', 'scheduled_shifts', '40000001-0000-0000-0000-000000000003');

-- Device Tokens for Organization 1
INSERT INTO device_tokens (id, user_id, token, platform, device_name) VALUES
  ('80000001-0000-0000-0000-000000000001', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'token-emp1-ios', 'ios', 'Employee One iPhone'),
  ('80000001-0000-0000-0000-000000000002', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'token-emp2-android', 'android', 'Employee Two Android');

-- ============================================================================
-- ORGANIZATION 2: Separate organization to test cross-org isolation
-- ============================================================================

INSERT INTO organizations (id, name, slug, timezone) VALUES
  ('22222222-2222-2222-2222-222222222222', 'Test Organization 2', 'test-org-2', 'America/Los_Angeles');

-- Stores for Organization 2
INSERT INTO stores (id, organization_id, name, address, city, country, latitude, longitude, geofence_radius_meters) VALUES
  ('20000002-0000-0000-0000-000000000001', '22222222-2222-2222-2222-222222222222', 'Store A', '789 Pacific Ave', 'Los Angeles', 'US', 34.0522, -118.2437, 100);

-- Users for Organization 2
INSERT INTO users (id, organization_id, email, full_name, role, employment_type, hourly_rate, store_id) VALUES
  -- Admin
  ('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', '22222222-2222-2222-2222-222222222222', 'admin2@test.com', 'Admin Two', 'admin', 'full_time', 50.00, NULL),
  -- Employee
  ('ffffffff-ffff-ffff-ffff-ffffffffffff', '22222222-2222-2222-2222-222222222222', 'emp3@test.com', 'Employee Three', 'employee', 'full_time', 20.00, '20000002-0000-0000-0000-000000000001');

-- Scheduled Shifts for Organization 2
INSERT INTO scheduled_shifts (id, organization_id, user_id, store_id, shift_date, start_time, end_time, status) VALUES
  ('40000002-0000-0000-0000-000000000001', '22222222-2222-2222-2222-222222222222', 'ffffffff-ffff-ffff-ffff-ffffffffffff', '20000002-0000-0000-0000-000000000001', CURRENT_DATE, '09:00'::time, '17:00'::time, 'scheduled');

-- Shift Check-ins for Organization 2
INSERT INTO shift_checkins (id, organization_id, shift_id, user_id, store_id, checkin_time, checkin_latitude, checkin_longitude, status) VALUES
  ('50000002-0000-0000-0000-000000000001', '22222222-2222-2222-2222-222222222222', '40000002-0000-0000-0000-000000000001', 'ffffffff-ffff-ffff-ffff-ffffffffffff', '20000002-0000-0000-0000-000000000001', CURRENT_DATE + TIME '09:02:00', 34.0522, -118.2437, 'checked_in');

-- Shift Requests for Organization 2
INSERT INTO shift_requests (id, organization_id, requester_id, request_type, start_date, end_date, reason, status) VALUES
  ('60000002-0000-0000-0000-000000000001', '22222222-2222-2222-2222-222222222222', 'ffffffff-ffff-ffff-ffff-ffffffffffff', 'time_off', CURRENT_DATE + INTERVAL '5 days', CURRENT_DATE + INTERVAL '5 days', 'Personal day', 'pending');

-- Notifications for Organization 2
INSERT INTO notifications (id, organization_id, user_id, notification_type, title, body, related_entity_type, related_entity_id) VALUES
  ('70000002-0000-0000-0000-000000000001', '22222222-2222-2222-2222-222222222222', 'ffffffff-ffff-ffff-ffff-ffffffffffff', 'shift_assigned', 'New Shift Assigned', 'You have a new shift today', 'scheduled_shifts', '40000002-0000-0000-0000-000000000001');

-- ============================================================================
-- TEST DATA SUMMARY
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '========================================';
  RAISE NOTICE 'TEST DATA SETUP COMPLETED';
  RAISE NOTICE '========================================';
  RAISE NOTICE '';
  RAISE NOTICE 'Organization 1 (test-org-1):';
  RAISE NOTICE '  Admin: admin1@test.com (aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa)';
  RAISE NOTICE '  Manager: manager1@test.com (bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb) - Store 1';
  RAISE NOTICE '  Employee: emp1@test.com (cccccccc-cccc-cccc-cccc-cccccccccccc) - Store 1';
  RAISE NOTICE '  Employee: emp2@test.com (dddddddd-dddd-dddd-dddd-dddddddddddd) - Store 2';
  RAISE NOTICE '  Stores: 2 (Store 1, Store 2)';
  RAISE NOTICE '  Shifts: 4';
  RAISE NOTICE '  Check-ins: 2';
  RAISE NOTICE '  Requests: 2';
  RAISE NOTICE '';
  RAISE NOTICE 'Organization 2 (test-org-2):';
  RAISE NOTICE '  Admin: admin2@test.com (eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee)';
  RAISE NOTICE '  Employee: emp3@test.com (ffffffff-ffff-ffff-ffff-ffffffffffff) - Store A';
  RAISE NOTICE '  Stores: 1 (Store A)';
  RAISE NOTICE '  Shifts: 1';
  RAISE NOTICE '  Check-ins: 1';
  RAISE NOTICE '  Requests: 1';
  RAISE NOTICE '';
  RAISE NOTICE 'You can now run rls_policy_tests.sql';
  RAISE NOTICE '========================================';
END $$;
