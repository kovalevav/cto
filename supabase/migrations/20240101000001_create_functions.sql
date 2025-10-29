-- Migration: Create Database Functions
-- Description: Stored procedures and functions for shift management and calculations
-- Version: 1.0

-- ============================================================================
-- Function: calculate_shift_hours()
-- Purpose: Calculate total hours worked minus breaks
-- ============================================================================

DROP FUNCTION IF EXISTS calculate_shift_hours(TIMESTAMPTZ, TIMESTAMPTZ, INT);

CREATE OR REPLACE FUNCTION calculate_shift_hours(
  p_checkin_time TIMESTAMPTZ,
  p_checkout_time TIMESTAMPTZ,
  p_break_minutes INT
) RETURNS DECIMAL(5, 2) AS $$
DECLARE
  v_total_minutes INT;
  v_work_minutes INT;
  v_hours DECIMAL(5, 2);
BEGIN
  IF p_checkout_time IS NULL THEN
    RETURN NULL;
  END IF;
  
  -- Calculate total minutes
  v_total_minutes := EXTRACT(EPOCH FROM (p_checkout_time - p_checkin_time)) / 60;
  
  -- Subtract break
  v_work_minutes := v_total_minutes - COALESCE(p_break_minutes, 0);
  
  -- Convert to hours (round to 2 decimals)
  v_hours := ROUND(v_work_minutes::NUMERIC / 60, 2);
  
  RETURN v_hours;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

COMMENT ON FUNCTION calculate_shift_hours IS 'Calculate total hours worked minus breaks';


-- ============================================================================
-- Function: check_shift_conflicts()
-- Purpose: Validate no conflicting shifts exist for user
-- ============================================================================

DROP FUNCTION IF EXISTS check_shift_conflicts(UUID, DATE, TIME, TIME, UUID);

CREATE OR REPLACE FUNCTION check_shift_conflicts(
  p_user_id UUID,
  p_shift_date DATE,
  p_start_time TIME,
  p_end_time TIME,
  p_exclude_shift_id UUID DEFAULT NULL
) RETURNS BOOLEAN AS $$
DECLARE
  v_conflict_count INT;
BEGIN
  SELECT COUNT(*) INTO v_conflict_count
  FROM scheduled_shifts
  WHERE user_id = p_user_id
    AND shift_date = p_shift_date
    AND status NOT IN ('cancelled', 'no_show')
    AND (p_exclude_shift_id IS NULL OR id != p_exclude_shift_id)
    AND (
      (p_start_time >= start_time AND p_start_time < end_time) OR
      (p_end_time > start_time AND p_end_time <= end_time) OR
      (p_start_time <= start_time AND p_end_time >= end_time)
    );
  
  RETURN v_conflict_count > 0;
END;
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION check_shift_conflicts IS 'Check if user has conflicting shifts on a given date/time';


-- ============================================================================
-- Function: assign_shift()
-- Purpose: Assign shift to employee with validation
-- ============================================================================

DROP FUNCTION IF EXISTS assign_shift(UUID, UUID, UUID, DATE, TIME, TIME, UUID, INT, TEXT);

CREATE OR REPLACE FUNCTION assign_shift(
  p_organization_id UUID,
  p_user_id UUID,
  p_store_id UUID,
  p_shift_date DATE,
  p_start_time TIME,
  p_end_time TIME,
  p_template_id UUID DEFAULT NULL,
  p_break_minutes INT DEFAULT 0,
  p_notes TEXT DEFAULT NULL
) RETURNS UUID AS $$
DECLARE
  v_shift_id UUID;
  v_has_conflict BOOLEAN;
BEGIN
  -- Check for overlapping shifts
  v_has_conflict := check_shift_conflicts(
    p_user_id,
    p_shift_date,
    p_start_time,
    p_end_time
  );
  
  IF v_has_conflict THEN
    RAISE EXCEPTION 'Shift conflict: Employee already has an overlapping shift';
  END IF;
  
  -- Insert shift
  INSERT INTO scheduled_shifts (
    organization_id, user_id, store_id, shift_date,
    start_time, end_time, template_id, break_minutes, notes
  ) VALUES (
    p_organization_id, p_user_id, p_store_id, p_shift_date,
    p_start_time, p_end_time, p_template_id, p_break_minutes, p_notes
  ) RETURNING id INTO v_shift_id;
  
  RETURN v_shift_id;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION assign_shift IS 'Assign shift to employee with conflict validation';


-- ============================================================================
-- Function: generate_recurring_shifts()
-- Purpose: Create multiple shifts from template with recurrence pattern
-- ============================================================================

DROP FUNCTION IF EXISTS generate_recurring_shifts(UUID, UUID, UUID, UUID, DATE, DATE, INT[], UUID);

CREATE OR REPLACE FUNCTION generate_recurring_shifts(
  p_organization_id UUID,
  p_template_id UUID,
  p_user_id UUID,
  p_store_id UUID,
  p_start_date DATE,
  p_end_date DATE,
  p_days_of_week INT[], -- 0=Sunday, 1=Monday, etc.
  p_created_by UUID
) RETURNS TABLE (
  shift_id UUID,
  shift_date DATE,
  created BOOLEAN,
  error_message TEXT
) AS $$
DECLARE
  v_current_date DATE;
  v_template RECORD;
  v_shift_id UUID;
BEGIN
  -- Load template
  SELECT * INTO v_template
  FROM shift_templates
  WHERE id = p_template_id;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Template not found: %', p_template_id;
  END IF;
  
  -- Loop through date range
  v_current_date := p_start_date;
  WHILE v_current_date <= p_end_date LOOP
    -- Check if day of week matches
    IF EXTRACT(DOW FROM v_current_date)::INT = ANY(p_days_of_week) THEN
      BEGIN
        -- Attempt to create shift
        v_shift_id := assign_shift(
          p_organization_id,
          p_user_id,
          p_store_id,
          v_current_date,
          v_template.default_start_time,
          v_template.default_end_time,
          p_template_id,
          v_template.break_minutes,
          NULL
        );
        
        RETURN QUERY SELECT v_shift_id, v_current_date, true, NULL::TEXT;
      EXCEPTION WHEN OTHERS THEN
        RETURN QUERY SELECT NULL::UUID, v_current_date, false, SQLERRM;
      END;
    END IF;
    
    v_current_date := v_current_date + INTERVAL '1 day';
  END LOOP;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION generate_recurring_shifts IS 'Generate multiple shifts from template with day-of-week pattern';


-- ============================================================================
-- Function: generate_pattern_shifts()
-- Purpose: Generate shifts based on work pattern (e.g., 2/2, 5/2 rotations)
-- ============================================================================

DROP FUNCTION IF EXISTS generate_pattern_shifts(UUID, UUID, UUID, UUID, DATE, DATE, INT, INT, TIME, TIME, INT);

CREATE OR REPLACE FUNCTION generate_pattern_shifts(
  p_organization_id UUID,
  p_user_id UUID,
  p_store_id UUID,
  p_template_id UUID,
  p_start_date DATE,
  p_end_date DATE,
  p_days_on INT,        -- Number of consecutive work days
  p_days_off INT,       -- Number of consecutive days off
  p_shift_start TIME,
  p_shift_end TIME,
  p_break_minutes INT DEFAULT 0
) RETURNS TABLE (
  shift_id UUID,
  shift_date DATE,
  created BOOLEAN,
  error_message TEXT
) AS $$
DECLARE
  v_current_date DATE;
  v_days_counter INT;
  v_is_work_period BOOLEAN;
  v_shift_id UUID;
  v_cycle_length INT;
BEGIN
  -- Calculate full cycle length
  v_cycle_length := p_days_on + p_days_off;
  
  IF v_cycle_length = 0 THEN
    RAISE EXCEPTION 'Invalid pattern: days_on + days_off must be greater than 0';
  END IF;
  
  v_current_date := p_start_date;
  v_days_counter := 0;
  v_is_work_period := true;
  
  WHILE v_current_date <= p_end_date LOOP
    -- Determine if current day is a work day based on cycle position
    v_is_work_period := (v_days_counter < p_days_on);
    
    IF v_is_work_period THEN
      BEGIN
        -- Create shift for this work day
        v_shift_id := assign_shift(
          p_organization_id,
          p_user_id,
          p_store_id,
          v_current_date,
          p_shift_start,
          p_shift_end,
          p_template_id,
          p_break_minutes,
          FORMAT('Pattern shift: %s/%s rotation', p_days_on, p_days_off)
        );
        
        RETURN QUERY SELECT v_shift_id, v_current_date, true, NULL::TEXT;
      EXCEPTION WHEN OTHERS THEN
        RETURN QUERY SELECT NULL::UUID, v_current_date, false, SQLERRM;
      END;
    END IF;
    
    -- Move to next day and update cycle counter
    v_current_date := v_current_date + INTERVAL '1 day';
    v_days_counter := (v_days_counter + 1) % v_cycle_length;
  END LOOP;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION generate_pattern_shifts IS 'Generate shifts based on work pattern (e.g., 2 days on, 2 days off)';


-- ============================================================================
-- Function: approve_shift_request()
-- Purpose: Process shift request approval with side effects
-- ============================================================================

DROP FUNCTION IF EXISTS approve_shift_request(UUID, UUID, TEXT);

CREATE OR REPLACE FUNCTION approve_shift_request(
  p_request_id UUID,
  p_reviewed_by UUID,
  p_review_notes TEXT DEFAULT NULL
) RETURNS BOOLEAN AS $$
DECLARE
  v_request RECORD;
BEGIN
  -- Load request
  SELECT * INTO v_request
  FROM shift_requests
  WHERE id = p_request_id;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found: %', p_request_id;
  END IF;
  
  IF v_request.status != 'pending' THEN
    RAISE EXCEPTION 'Request is not pending: current status is %', v_request.status;
  END IF;
  
  -- Update request status
  UPDATE shift_requests
  SET 
    status = 'approved',
    reviewed_by = p_reviewed_by,
    reviewed_at = NOW(),
    review_notes = p_review_notes
  WHERE id = p_request_id;
  
  -- Handle different request types
  IF v_request.request_type = 'time_off' THEN
    -- Cancel affected shifts
    UPDATE scheduled_shifts
    SET status = 'cancelled'
    WHERE user_id = v_request.requester_id
      AND shift_date BETWEEN v_request.start_date AND v_request.end_date
      AND status = 'scheduled';
  
  ELSIF v_request.request_type = 'shift_swap' AND v_request.target_shift_id IS NOT NULL THEN
    -- Swap shift assignment
    UPDATE scheduled_shifts
    SET 
      user_id = v_request.swap_with_user_id,
      updated_at = NOW()
    WHERE id = v_request.target_shift_id;
  END IF;
  
  RETURN true;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION approve_shift_request IS 'Approve shift request and apply side effects (cancel shifts, swap assignments)';


-- ============================================================================
-- Function: deny_shift_request()
-- Purpose: Process shift request denial
-- ============================================================================

DROP FUNCTION IF EXISTS deny_shift_request(UUID, UUID, TEXT);

CREATE OR REPLACE FUNCTION deny_shift_request(
  p_request_id UUID,
  p_reviewed_by UUID,
  p_review_notes TEXT DEFAULT NULL
) RETURNS BOOLEAN AS $$
DECLARE
  v_request RECORD;
BEGIN
  -- Load request
  SELECT * INTO v_request
  FROM shift_requests
  WHERE id = p_request_id;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found: %', p_request_id;
  END IF;
  
  IF v_request.status != 'pending' THEN
    RAISE EXCEPTION 'Request is not pending: current status is %', v_request.status;
  END IF;
  
  -- Update request status
  UPDATE shift_requests
  SET 
    status = 'denied',
    reviewed_by = p_reviewed_by,
    reviewed_at = NOW(),
    review_notes = p_review_notes
  WHERE id = p_request_id;
  
  RETURN true;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION deny_shift_request IS 'Deny shift request with reviewer notes';
