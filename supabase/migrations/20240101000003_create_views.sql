-- Migration: Create Database Views
-- Description: Reporting views for timesheet aggregation, attendance, and labor costs
-- Version: 1.0

-- ============================================================================
-- View: timesheet_view
-- Purpose: Aggregate hours per employee, store, date range
-- ============================================================================

DROP VIEW IF EXISTS timesheet_view;

CREATE VIEW timesheet_view AS
SELECT 
  c.organization_id,
  c.user_id,
  u.full_name AS employee_name,
  u.email AS employee_email,
  u.hourly_rate,
  c.store_id,
  s.name AS store_name,
  DATE(c.checkin_time) AS work_date,
  DATE_TRUNC('week', c.checkin_time)::DATE AS week_start,
  DATE_TRUNC('month', c.checkin_time)::DATE AS month_start,
  COUNT(c.id) AS shift_count,
  SUM(c.total_hours) AS total_hours,
  SUM(c.break_minutes) AS total_break_minutes,
  SUM(c.total_hours * COALESCE(u.hourly_rate, 0)) AS total_earnings,
  -- Calculate regular hours (up to 40/week) and overtime
  LEAST(SUM(c.total_hours), 40) AS regular_hours,
  GREATEST(SUM(c.total_hours) - 40, 0) AS overtime_hours,
  -- Average hours per shift
  AVG(c.total_hours) AS avg_hours_per_shift,
  -- First and last check-in times
  MIN(c.checkin_time) AS first_checkin,
  MAX(c.checkout_time) AS last_checkout
FROM shift_checkins c
JOIN users u ON c.user_id = u.id
LEFT JOIN stores s ON c.store_id = s.id
WHERE c.status = 'checked_out'
  AND c.total_hours IS NOT NULL
GROUP BY 
  c.organization_id,
  c.user_id,
  u.full_name,
  u.email,
  u.hourly_rate,
  c.store_id,
  s.name,
  DATE(c.checkin_time),
  DATE_TRUNC('week', c.checkin_time),
  DATE_TRUNC('month', c.checkin_time);

COMMENT ON VIEW timesheet_view IS 'Aggregated timesheet data per employee, store, and date with earnings calculations';


-- ============================================================================
-- View: attendance_summary_view
-- Purpose: Daily attendance statistics for admins
-- ============================================================================

DROP VIEW IF EXISTS attendance_summary_view;

CREATE VIEW attendance_summary_view AS
SELECT 
  ss.organization_id,
  ss.store_id,
  s.name AS store_name,
  ss.shift_date,
  COUNT(DISTINCT ss.id) AS total_scheduled,
  COUNT(DISTINCT c.id) FILTER (WHERE c.status = 'checked_in') AS currently_checked_in,
  COUNT(DISTINCT c.id) FILTER (WHERE c.status = 'checked_out') AS completed_shifts,
  COUNT(DISTINCT ss.id) FILTER (WHERE ss.status = 'no_show') AS no_shows,
  COUNT(DISTINCT ss.id) FILTER (WHERE ss.status = 'cancelled') AS cancelled,
  COUNT(DISTINCT ss.id) FILTER (WHERE ss.status = 'missed') AS missed,
  -- Calculate attendance rate (completed + checked_in / total_scheduled)
  ROUND(
    COALESCE(
      COUNT(DISTINCT c.id)::NUMERIC / NULLIF(COUNT(DISTINCT ss.id), 0) * 100,
      0
    ),
    2
  ) AS attendance_rate_percent,
  -- Count employees who are late (checked in more than 15 minutes after start)
  COUNT(DISTINCT c.id) FILTER (
    WHERE c.checkin_time > (ss.shift_date + ss.start_time + INTERVAL '15 minutes')
  ) AS late_checkins,
  -- Average check-in time for the day
  AVG(EXTRACT(EPOCH FROM (c.checkin_time - (ss.shift_date + ss.start_time))) / 60) AS avg_checkin_delay_minutes
FROM scheduled_shifts ss
LEFT JOIN shift_checkins c ON ss.id = c.shift_id
LEFT JOIN stores s ON ss.store_id = s.id
GROUP BY 
  ss.organization_id, 
  ss.store_id, 
  s.name, 
  ss.shift_date;

COMMENT ON VIEW attendance_summary_view IS 'Daily attendance statistics including rates, no-shows, and lateness';


-- ============================================================================
-- View: labor_cost_view
-- Purpose: Real-time labor cost tracking by store and date
-- ============================================================================

DROP VIEW IF EXISTS labor_cost_view;

CREATE VIEW labor_cost_view AS
SELECT 
  c.organization_id,
  c.store_id,
  s.name AS store_name,
  DATE(c.checkin_time) AS work_date,
  DATE_TRUNC('week', c.checkin_time)::DATE AS week_start,
  DATE_TRUNC('month', c.checkin_time)::DATE AS month_start,
  COUNT(DISTINCT c.user_id) AS employee_count,
  COUNT(c.id) AS shift_count,
  SUM(c.total_hours) AS total_hours_worked,
  SUM(c.total_hours * COALESCE(u.hourly_rate, 0)) AS total_labor_cost,
  AVG(u.hourly_rate) AS average_hourly_rate,
  -- Cost per hour of operation
  CASE 
    WHEN SUM(c.total_hours) > 0 
    THEN SUM(c.total_hours * COALESCE(u.hourly_rate, 0)) / SUM(c.total_hours)
    ELSE 0 
  END AS cost_per_hour,
  -- Break down by employment type
  SUM(CASE WHEN u.employment_type = 'full_time' THEN c.total_hours ELSE 0 END) AS full_time_hours,
  SUM(CASE WHEN u.employment_type = 'part_time' THEN c.total_hours ELSE 0 END) AS part_time_hours,
  SUM(CASE WHEN u.employment_type = 'contractor' THEN c.total_hours ELSE 0 END) AS contractor_hours,
  SUM(CASE WHEN u.employment_type = 'temporary' THEN c.total_hours ELSE 0 END) AS temporary_hours
FROM shift_checkins c
JOIN users u ON c.user_id = u.id
LEFT JOIN stores s ON c.store_id = s.id
WHERE c.status = 'checked_out'
  AND c.total_hours IS NOT NULL
GROUP BY 
  c.organization_id,
  c.store_id,
  s.name,
  DATE(c.checkin_time),
  DATE_TRUNC('week', c.checkin_time),
  DATE_TRUNC('month', c.checkin_time);

COMMENT ON VIEW labor_cost_view IS 'Labor cost analysis by store, date, and employment type';


-- ============================================================================
-- View: shift_coverage_view
-- Purpose: View upcoming shift coverage and gaps
-- ============================================================================

DROP VIEW IF EXISTS shift_coverage_view;

CREATE VIEW shift_coverage_view AS
SELECT 
  ss.organization_id,
  ss.store_id,
  s.name AS store_name,
  ss.shift_date,
  COUNT(DISTINCT ss.id) AS total_shifts,
  COUNT(DISTINCT ss.id) FILTER (WHERE ss.status = 'scheduled') AS scheduled_shifts,
  COUNT(DISTINCT ss.id) FILTER (WHERE ss.status = 'cancelled') AS cancelled_shifts,
  COUNT(DISTINCT ss.user_id) AS employees_scheduled,
  -- Calculate total hours needed
  SUM(
    EXTRACT(EPOCH FROM (ss.end_time - ss.start_time)) / 3600
  ) AS total_hours_scheduled,
  -- Identify if there are gaps (cancelled shifts)
  CASE 
    WHEN COUNT(DISTINCT ss.id) FILTER (WHERE ss.status = 'cancelled') > 0 
    THEN true 
    ELSE false 
  END AS has_coverage_gaps,
  -- List of employees scheduled
  STRING_AGG(DISTINCT u.full_name, ', ' ORDER BY u.full_name) AS employees_list,
  -- Earliest and latest shift times
  MIN(ss.start_time) AS earliest_shift_start,
  MAX(ss.end_time) AS latest_shift_end
FROM scheduled_shifts ss
JOIN users u ON ss.user_id = u.id
LEFT JOIN stores s ON ss.store_id = s.id
WHERE ss.shift_date >= CURRENT_DATE
  AND ss.status NOT IN ('no_show', 'missed', 'completed')
GROUP BY 
  ss.organization_id,
  ss.store_id,
  s.name,
  ss.shift_date;

COMMENT ON VIEW shift_coverage_view IS 'Upcoming shift coverage analysis with gap detection';


-- ============================================================================
-- View: employee_schedule_view
-- Purpose: Employee-friendly view of their schedule with check-in status
-- ============================================================================

DROP VIEW IF EXISTS employee_schedule_view;

CREATE VIEW employee_schedule_view AS
SELECT 
  ss.id AS shift_id,
  ss.organization_id,
  ss.user_id,
  u.full_name AS employee_name,
  ss.store_id,
  s.name AS store_name,
  ss.shift_date,
  ss.start_time,
  ss.end_time,
  ss.break_minutes,
  ss.status AS shift_status,
  ss.notes,
  -- Check-in information
  c.id AS checkin_id,
  c.checkin_time,
  c.checkout_time,
  c.total_hours,
  c.status AS checkin_status,
  -- Calculate if shift is upcoming, current, or past
  CASE 
    WHEN ss.shift_date > CURRENT_DATE THEN 'upcoming'
    WHEN ss.shift_date = CURRENT_DATE AND ss.start_time > CURRENT_TIME THEN 'upcoming'
    WHEN ss.shift_date = CURRENT_DATE AND ss.end_time > CURRENT_TIME THEN 'current'
    ELSE 'past'
  END AS shift_timing,
  -- Template information if applicable
  st.name AS template_name,
  st.color_hex AS template_color
FROM scheduled_shifts ss
JOIN users u ON ss.user_id = u.id
LEFT JOIN stores s ON ss.store_id = s.id
LEFT JOIN shift_checkins c ON ss.id = c.shift_id
LEFT JOIN shift_templates st ON ss.template_id = st.id
WHERE ss.status NOT IN ('cancelled', 'no_show');

COMMENT ON VIEW employee_schedule_view IS 'Employee schedule with check-in status and timing information';


-- ============================================================================
-- View: pending_requests_view
-- Purpose: Summary of pending shift requests for managers
-- ============================================================================

DROP VIEW IF EXISTS pending_requests_view;

CREATE VIEW pending_requests_view AS
SELECT 
  sr.id AS request_id,
  sr.organization_id,
  sr.requester_id,
  u.full_name AS requester_name,
  u.email AS requester_email,
  sr.request_type,
  sr.start_date,
  sr.end_date,
  sr.reason,
  sr.status,
  sr.created_at,
  -- Calculate how long the request has been pending
  EXTRACT(EPOCH FROM (NOW() - sr.created_at)) / 3600 AS hours_pending,
  -- Target shift information if applicable
  sr.target_shift_id,
  ss.shift_date AS target_shift_date,
  ss.start_time AS target_shift_start,
  ss.end_time AS target_shift_end,
  -- Swap partner information if applicable
  sr.swap_with_user_id,
  swap_user.full_name AS swap_with_name,
  -- Calculate number of affected shifts
  (
    SELECT COUNT(*)
    FROM scheduled_shifts affected_ss
    WHERE affected_ss.user_id = sr.requester_id
      AND affected_ss.shift_date BETWEEN sr.start_date AND COALESCE(sr.end_date, sr.start_date)
      AND affected_ss.status = 'scheduled'
  ) AS affected_shifts_count
FROM shift_requests sr
JOIN users u ON sr.requester_id = u.id
LEFT JOIN scheduled_shifts ss ON sr.target_shift_id = ss.id
LEFT JOIN users swap_user ON sr.swap_with_user_id = swap_user.id
WHERE sr.status = 'pending';

COMMENT ON VIEW pending_requests_view IS 'Pending shift requests with detailed information for managers';
