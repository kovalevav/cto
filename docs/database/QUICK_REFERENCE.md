# Database Automation - Quick Reference Guide

## 📋 Summary

- **7 Functions** - Shift management and calculations
- **28 Triggers** - Automatic status updates and validation
- **6 Views** - Pre-aggregated reporting data
- **18 Test Cases** - Comprehensive validation suite

---

## 🚀 Quick Start

### Deploy Migrations

```bash
# Using Supabase CLI
supabase db push

# Or manually with psql
psql -f supabase/migrations/20240101000001_create_functions.sql
psql -f supabase/migrations/20240101000002_create_triggers.sql
psql -f supabase/migrations/20240101000003_create_views.sql
```

### Verify Installation

```sql
-- Check all components installed
SELECT 
  (SELECT COUNT(*) FROM information_schema.routines 
   WHERE routine_schema = 'public' AND routine_type = 'FUNCTION') AS functions,
  (SELECT COUNT(*) FROM information_schema.triggers 
   WHERE trigger_schema = 'public') AS triggers,
  (SELECT COUNT(*) FROM information_schema.views 
   WHERE table_schema = 'public') AS views;

-- Expected: 7 functions, 28+ triggers, 6 views
```

---

## 📚 Common Operations

### Generate Weekly Schedule (Mon-Fri)

```sql
SELECT * FROM generate_recurring_shifts(
  'org-id'::uuid,      -- Organization ID
  'template-id'::uuid, -- Shift template ID
  'user-id'::uuid,     -- Employee ID
  'store-id'::uuid,    -- Store ID
  '2024-02-01'::date,  -- Start date
  '2024-02-29'::date,  -- End date
  ARRAY[1,2,3,4,5],    -- Mon-Fri (0=Sun, 1=Mon, ..., 6=Sat)
  'admin-id'::uuid     -- Created by
);
```

### Generate 2/2 Rotation

```sql
SELECT * FROM generate_pattern_shifts(
  'org-id'::uuid,      -- Organization ID
  'user-id'::uuid,     -- Employee ID
  'store-id'::uuid,    -- Store ID
  'template-id'::uuid, -- Template ID (or NULL)
  '2024-02-01'::date,  -- Start date
  '2024-02-29'::date,  -- End date
  2,                   -- Days on
  2,                   -- Days off
  '08:00'::time,       -- Shift start
  '16:00'::time,       -- Shift end
  30                   -- Break minutes
);
```

### Assign Single Shift

```sql
SELECT assign_shift(
  'org-id'::uuid,
  'user-id'::uuid,
  'store-id'::uuid,
  '2024-02-15'::date,
  '09:00'::time,
  '17:00'::time,
  NULL,              -- No template
  30,                -- 30 min break
  'Special shift'    -- Notes
);
```

### Approve Request

```sql
SELECT approve_shift_request(
  'request-id'::uuid,
  'manager-id'::uuid,
  'Approved - coverage available'
);
```

### Check Today's Attendance

```sql
SELECT 
  store_name,
  total_scheduled,
  currently_checked_in,
  completed_shifts,
  attendance_rate_percent
FROM attendance_summary_view
WHERE organization_id = 'org-id'::uuid
  AND shift_date = CURRENT_DATE;
```

### View Employee Timesheet

```sql
SELECT 
  work_date,
  shift_count,
  total_hours,
  total_earnings,
  overtime_hours
FROM timesheet_view
WHERE user_id = 'user-id'::uuid
  AND month_start = '2024-02-01'::date
ORDER BY work_date;
```

---

## 🔧 Function Reference

| Function | Purpose | Key Parameters |
|----------|---------|----------------|
| `calculate_shift_hours()` | Calculate hours | checkin_time, checkout_time, break_minutes |
| `check_shift_conflicts()` | Detect conflicts | user_id, date, start_time, end_time |
| `assign_shift()` | Create shift | org_id, user_id, store_id, date, times |
| `generate_recurring_shifts()` | Weekly schedule | days_of_week array |
| `generate_pattern_shifts()` | Rotation schedule | days_on, days_off |
| `approve_shift_request()` | Approve request | request_id, reviewer_id |
| `deny_shift_request()` | Deny request | request_id, reviewer_id |

---

## 🎯 Trigger Behavior

### Automatic Actions

- **Check-in created** → Status set to 'checked_in', shift becomes 'in_progress'
- **Checkout recorded** → Hours calculated, status set to 'checked_out', shift becomes 'completed'
- **Request created** → Status set to 'pending'
- **Request approved/denied** → reviewed_at timestamp set, notification created
- **Shift assigned** → Notification created for employee
- **Template deleted** → Future shifts cancelled, historical preserved
- **Any record updated** → updated_at timestamp refreshed

### Validation Triggers

- **Shift times** → End time must be after start time
- **Completed shifts** → Cannot be deleted (hard delete blocked)

---

## 📊 View Reference

| View | Purpose | Key Columns |
|------|---------|-------------|
| `timesheet_view` | Employee hours | total_hours, earnings, overtime |
| `attendance_summary_view` | Daily stats | attendance_rate, no_shows |
| `labor_cost_view` | Cost tracking | total_labor_cost, avg_rate |
| `shift_coverage_view` | Coverage gaps | has_coverage_gaps, employees_list |
| `employee_schedule_view` | Employee schedule | shift_timing, checkin_status |
| `pending_requests_view` | Request queue | hours_pending, affected_shifts |

---

## 🧪 Testing

### Run All Tests

```bash
# Open docs/database/automation-tests.md
# Copy and execute test blocks in order
```

### Quick Smoke Test

```sql
-- Test hours calculation
SELECT calculate_shift_hours(
  '2024-01-15 08:00:00'::timestamptz,
  '2024-01-15 16:00:00'::timestamptz,
  30
); -- Should return 7.5

-- Test conflict detection
SELECT check_shift_conflicts(
  gen_random_uuid(),
  CURRENT_DATE,
  '09:00'::time,
  '17:00'::time
); -- Should return false (no shifts for random user)
```

---

## ⚠️ Common Issues

### Issue: Function not found
**Solution:** Run migrations in order: functions → triggers → views

### Issue: Trigger not firing
**Solution:** Check table exists and has proper permissions

### Issue: View returns no data
**Solution:** 
- Check tables have data
- Verify status filters (e.g., status = 'checked_out')
- Check date filters

### Issue: Conflict not detected
**Solution:** Verify shift statuses (cancelled/no_show are excluded from conflicts)

---

## 📖 Documentation

- **Full Specification:** `/docs/database/schema-spec.md`
- **Test Suite:** `/docs/database/automation-tests.md`
- **Migration Guide:** `/supabase/migrations/README.md`
- **Implementation Summary:** `/docs/database/IMPLEMENTATION_SUMMARY.md`

---

## 🔒 Security Notes

- Functions respect Row Level Security (RLS) policies
- Views inherit table-level security
- Approval functions should be restricted to managers/admins
- Pattern generation should be admin-only

---

## 🎨 Pattern Examples

### Standard Patterns

- **Mon-Fri:** `ARRAY[1,2,3,4,5]`
- **Weekends:** `ARRAY[0,6]`
- **Every Monday:** `ARRAY[1]`
- **Mon, Wed, Fri:** `ARRAY[1,3,5]`

### Rotation Patterns

- **2/2:** 2 days on, 2 days off
- **3/3:** 3 days on, 3 days off
- **5/2:** 5 days on, 2 days off (standard work week)
- **4/3:** 4 days on, 3 days off (compressed work week)

---

## 📈 Performance Tips

1. **Large date ranges:** Limit to 90 days for pattern generation
2. **High volume:** Add indexes on frequently queried columns
3. **Reporting:** Consider materialized views for > 1M rows
4. **Conflicts:** Ensure index on (user_id, shift_date, status)

---

## 🔄 Rollback

If needed, see complete rollback script in `/supabase/migrations/README.md`

Quick rollback:
```sql
-- Drop in reverse order
DROP VIEW IF EXISTS pending_requests_view, employee_schedule_view, 
  shift_coverage_view, labor_cost_view, attendance_summary_view, timesheet_view CASCADE;
  
DROP FUNCTION IF EXISTS prevent_past_shift_deletion, validate_shift_times,
  handle_schedule_deletion, notify_request_status_change, notify_shift_assigned,
  update_request_reviewed_at, set_request_status, set_checkin_status,
  calculate_checkin_hours, update_updated_at_column CASCADE;
  
DROP FUNCTION IF EXISTS deny_shift_request, approve_shift_request,
  generate_pattern_shifts, generate_recurring_shifts, assign_shift,
  check_shift_conflicts, calculate_shift_hours CASCADE;
```

---

## ✅ Acceptance Criteria Status

All ticket requirements met:

- ✅ Stored procedures for shift generation (with pattern support)
- ✅ Triggers for status maintenance (shift_checkins, shift_requests)
- ✅ Views for reporting (timesheet_view and 5 others)
- ✅ Edge case handling (deletions, conflicts, historical data)
- ✅ SQL-based tests (18 test cases documented)
- ✅ Migration scripts with DROP safeguards

---

**Version:** 1.0  
**Last Updated:** 2024-01-01  
**For Support:** See `/docs/database/README.md`
