# Database Migrations - ShiftTracker

## Overview

This directory contains SQL migration files for the ShiftTracker database automation layer, including:
- Stored procedures and functions for shift management
- Triggers for automatic status updates and calculations
- Database views for reporting and analytics

## Migration Files

### 20240101000001_create_functions.sql
**Purpose:** Core database functions for shift management

**Functions Included:**
- `calculate_shift_hours()` - Calculate total hours worked minus breaks
- `check_shift_conflicts()` - Validate no conflicting shifts exist for user
- `assign_shift()` - Assign shift to employee with validation
- `generate_recurring_shifts()` - Create multiple shifts from template with day-of-week pattern
- `generate_pattern_shifts()` - Generate shifts based on work patterns (2/2, 5/2 rotations)
- `approve_shift_request()` - Process shift request approval with side effects
- `deny_shift_request()` - Process shift request denial

**Key Features:**
- Shift conflict detection prevents double-booking
- Pattern-based shift generation supports various rotation schedules
- Request approval automatically updates affected shifts

### 20240101000002_create_triggers.sql
**Purpose:** Automatic triggers for data consistency and business logic

**Triggers Included:**
- `update_updated_at_column()` - Auto-update timestamps on all tables
- `calculate_checkin_hours()` - Calculate hours and update statuses on checkout
- `set_checkin_status()` - Set initial status when employee checks in
- `set_request_status()` - Set initial request status to pending
- `update_request_reviewed_at()` - Set reviewed timestamp on status change
- `notify_shift_assigned()` - Create notification when shift assigned
- `notify_request_status_change()` - Notify when request approved/denied
- `handle_schedule_deletion()` - Cancel future shifts when template deleted
- `validate_shift_times()` - Ensure shift end time is after start time
- `prevent_past_shift_deletion()` - Prevent deletion of completed shifts

**Key Features:**
- Automatic status management prevents inconsistent data
- Notifications created automatically for important events
- Edge case handling (template deletion, historical data preservation)
- No infinite loops or recursion issues

### 20240101000003_create_views.sql
**Purpose:** Reporting and analytics views

**Views Included:**
- `timesheet_view` - Aggregate hours per employee, store, and date range
- `attendance_summary_view` - Daily attendance statistics for admins
- `labor_cost_view` - Real-time labor cost tracking by store and date
- `shift_coverage_view` - Upcoming shift coverage and gap detection
- `employee_schedule_view` - Employee-friendly schedule with check-in status
- `pending_requests_view` - Summary of pending shift requests for managers

**Key Features:**
- Pre-aggregated data for fast reporting
- Earnings and cost calculations included
- Employee and manager-specific views
- Coverage gap detection

## Prerequisites

Before running these migrations, ensure you have:

1. **Base schema created** - All core tables must exist:
   - organizations
   - users
   - stores
   - shift_templates
   - scheduled_shifts
   - shift_checkins
   - shift_requests
   - notifications
   - device_tokens

2. **Enum types created** - All enumeration types must exist:
   - user_role
   - employment_type
   - shift_status
   - checkin_status
   - request_type
   - request_status
   - notification_type
   - device_platform

3. **Extensions enabled** (if using geofencing):
   - cube
   - earthdistance

## Deployment Instructions

### Using Supabase CLI

1. **Initialize Supabase (if not already done):**
   ```bash
   supabase init
   ```

2. **Link to your project:**
   ```bash
   supabase link --project-ref your-project-ref
   ```

3. **Apply migrations:**
   ```bash
   supabase db push
   ```

### Using SQL Client (psql, pgAdmin, etc.)

1. **Connect to your database:**
   ```bash
   psql -h your-db-host -U your-username -d your-database
   ```

2. **Run migrations in order:**
   ```sql
   \i supabase/migrations/20240101000001_create_functions.sql
   \i supabase/migrations/20240101000002_create_triggers.sql
   \i supabase/migrations/20240101000003_create_views.sql
   ```

### Using Supabase Dashboard

1. Navigate to SQL Editor in your Supabase dashboard
2. Copy contents of each migration file
3. Execute in order (functions → triggers → views)

## Verification

After deploying migrations, verify success with:

```sql
-- Check functions exist
SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_schema = 'public'
  AND routine_name IN (
    'calculate_shift_hours',
    'check_shift_conflicts',
    'assign_shift',
    'generate_recurring_shifts',
    'generate_pattern_shifts',
    'approve_shift_request',
    'deny_shift_request'
  );

-- Check triggers exist
SELECT trigger_name, event_object_table, action_timing, event_manipulation
FROM information_schema.triggers
WHERE trigger_schema = 'public'
ORDER BY event_object_table, trigger_name;

-- Check views exist
SELECT table_name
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
```

Expected results:
- 7 functions
- 10+ triggers (1 per table + specific business logic triggers)
- 6 views

## Testing

Comprehensive tests are available in: `/docs/database/automation-tests.md`

### Quick Smoke Test

```sql
-- Test basic function
SELECT calculate_shift_hours(
  '2024-01-15 08:00:00'::timestamptz,
  '2024-01-15 16:00:00'::timestamptz,
  30
); -- Should return 7.5

-- Test conflict detection
SELECT check_shift_conflicts(
  'non-existent-user-id'::uuid,
  CURRENT_DATE,
  '09:00'::time,
  '17:00'::time
); -- Should return false

-- Check views accessible
SELECT COUNT(*) FROM timesheet_view;
```

## Rollback Instructions

If you need to rollback these migrations:

```sql
-- Drop views
DROP VIEW IF EXISTS pending_requests_view;
DROP VIEW IF EXISTS employee_schedule_view;
DROP VIEW IF EXISTS shift_coverage_view;
DROP VIEW IF EXISTS labor_cost_view;
DROP VIEW IF EXISTS attendance_summary_view;
DROP VIEW IF EXISTS timesheet_view;

-- Drop triggers and functions
DROP FUNCTION IF EXISTS prevent_past_shift_deletion() CASCADE;
DROP FUNCTION IF EXISTS validate_shift_times() CASCADE;
DROP FUNCTION IF EXISTS handle_schedule_deletion() CASCADE;
DROP FUNCTION IF EXISTS notify_request_status_change() CASCADE;
DROP FUNCTION IF EXISTS notify_shift_assigned() CASCADE;
DROP FUNCTION IF EXISTS update_request_reviewed_at() CASCADE;
DROP FUNCTION IF EXISTS set_request_status() CASCADE;
DROP FUNCTION IF EXISTS set_checkin_status() CASCADE;
DROP FUNCTION IF EXISTS calculate_checkin_hours() CASCADE;
DROP FUNCTION IF EXISTS update_updated_at_column() CASCADE;

-- Drop main functions
DROP FUNCTION IF EXISTS deny_shift_request(UUID, UUID, TEXT);
DROP FUNCTION IF EXISTS approve_shift_request(UUID, UUID, TEXT);
DROP FUNCTION IF EXISTS generate_pattern_shifts(UUID, UUID, UUID, UUID, DATE, DATE, INT, INT, TIME, TIME, INT);
DROP FUNCTION IF EXISTS generate_recurring_shifts(UUID, UUID, UUID, UUID, DATE, DATE, INT[], UUID);
DROP FUNCTION IF EXISTS assign_shift(UUID, UUID, UUID, DATE, TIME, TIME, UUID, INT, TEXT);
DROP FUNCTION IF EXISTS check_shift_conflicts(UUID, DATE, TIME, TIME, UUID);
DROP FUNCTION IF EXISTS calculate_shift_hours(TIMESTAMPTZ, TIMESTAMPTZ, INT);
```

## Usage Examples

### Example 1: Assign a Single Shift

```sql
SELECT assign_shift(
  p_organization_id := 'your-org-id'::uuid,
  p_user_id := 'employee-id'::uuid,
  p_store_id := 'store-id'::uuid,
  p_shift_date := '2024-02-01'::date,
  p_start_time := '09:00'::time,
  p_end_time := '17:00'::time,
  p_template_id := NULL,
  p_break_minutes := 30,
  p_notes := 'Opening shift'
);
```

### Example 2: Generate Weekly Schedule (Mon-Fri)

```sql
SELECT * FROM generate_recurring_shifts(
  p_organization_id := 'your-org-id'::uuid,
  p_template_id := 'template-id'::uuid,
  p_user_id := 'employee-id'::uuid,
  p_store_id := 'store-id'::uuid,
  p_start_date := '2024-02-01'::date,
  p_end_date := '2024-02-29'::date,
  p_days_of_week := ARRAY[1, 2, 3, 4, 5], -- Monday through Friday
  p_created_by := 'admin-id'::uuid
);
```

### Example 3: Generate 2/2 Rotation Pattern

```sql
SELECT * FROM generate_pattern_shifts(
  p_organization_id := 'your-org-id'::uuid,
  p_user_id := 'employee-id'::uuid,
  p_store_id := 'store-id'::uuid,
  p_template_id := 'template-id'::uuid,
  p_start_date := '2024-02-01'::date,
  p_end_date := '2024-02-29'::date,
  p_days_on := 2,  -- Work 2 days
  p_days_off := 2, -- Off 2 days
  p_shift_start := '08:00'::time,
  p_shift_end := '16:00'::time,
  p_break_minutes := 30
);
```

### Example 4: Approve Time-Off Request

```sql
SELECT approve_shift_request(
  p_request_id := 'request-id'::uuid,
  p_reviewed_by := 'manager-id'::uuid,
  p_review_notes := 'Approved - sufficient coverage available'
);
```

### Example 5: Query Employee Timesheet

```sql
SELECT 
  work_date,
  shift_count,
  total_hours,
  total_earnings,
  regular_hours,
  overtime_hours
FROM timesheet_view
WHERE user_id = 'employee-id'::uuid
  AND month_start = '2024-02-01'::date
ORDER BY work_date;
```

### Example 6: View Daily Attendance

```sql
SELECT 
  store_name,
  total_scheduled,
  completed_shifts,
  currently_checked_in,
  no_shows,
  attendance_rate_percent
FROM attendance_summary_view
WHERE organization_id = 'your-org-id'::uuid
  AND shift_date = CURRENT_DATE
ORDER BY store_name;
```

## Performance Considerations

1. **Indexes:** Ensure proper indexes exist on:
   - `scheduled_shifts (user_id, shift_date, status)`
   - `shift_checkins (user_id, checkin_time, status)`
   - `shift_requests (organization_id, status)`

2. **View Materialization:** For large datasets, consider materializing views:
   ```sql
   CREATE MATERIALIZED VIEW timesheet_view_materialized AS
   SELECT * FROM timesheet_view;
   
   -- Refresh periodically
   REFRESH MATERIALIZED VIEW timesheet_view_materialized;
   ```

3. **Function Performance:**
   - `generate_recurring_shifts` and `generate_pattern_shifts` can be slow for large date ranges
   - Consider limiting date ranges to 90 days or less
   - Run generation jobs during off-peak hours

## Security Considerations

1. **Row Level Security:** These migrations assume RLS is configured separately
2. **Function Security:** All functions use `SECURITY DEFINER` implicitly - ensure proper permissions
3. **API Access:** When exposing via Supabase API, create appropriate RPC endpoints

## Troubleshooting

### Issue: Trigger infinite loop

**Symptom:** Database hangs or times out on update
**Solution:** Check that triggers don't create update cycles. All triggers in this migration are designed to avoid recursion.

### Issue: Function returns NULL unexpectedly

**Symptom:** Function returns NULL when data expected
**Solution:** Check that prerequisite data exists (templates, users, etc.)

### Issue: View returns no data

**Symptom:** Views return empty result sets
**Solution:** Verify:
- Tables have data
- Status filters match your data (e.g., `status = 'checked_out'`)
- Date filters are appropriate

### Issue: Performance degradation

**Symptom:** Queries become slow
**Solution:**
- Check execution plans: `EXPLAIN ANALYZE SELECT * FROM timesheet_view WHERE ...`
- Add missing indexes
- Consider materialized views for complex aggregations

## Support

For issues or questions:
1. Review test documentation: `/docs/database/automation-tests.md`
2. Check schema specification: `/docs/database/schema-spec.md`
3. Review Supabase logs for error details

## Version History

- **v1.0 (2024-01-01):** Initial release
  - Core functions for shift management
  - Automatic triggers for status updates
  - Reporting views for analytics
