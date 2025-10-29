-- Migration: Create Database Triggers
-- Description: Triggers for automatic status updates, calculations, and notifications
-- Version: 1.0

-- ============================================================================
-- Trigger Function: update_updated_at_column()
-- Purpose: Automatically update updated_at timestamp on row changes
-- ============================================================================

DROP FUNCTION IF EXISTS update_updated_at_column() CASCADE;

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION update_updated_at_column IS 'Automatically set updated_at to NOW() on UPDATE';

-- Apply to all tables with updated_at column
DROP TRIGGER IF EXISTS set_updated_at ON organizations;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON organizations
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS set_updated_at ON users;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS set_updated_at ON stores;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON stores
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS set_updated_at ON shift_templates;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON shift_templates
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS set_updated_at ON scheduled_shifts;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON scheduled_shifts
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS set_updated_at ON shift_checkins;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON shift_checkins
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS set_updated_at ON shift_requests;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON shift_requests
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS set_updated_at ON notifications;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON notifications
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS set_updated_at ON device_tokens;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON device_tokens
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();


-- ============================================================================
-- Trigger Function: calculate_checkin_hours()
-- Purpose: Automatically calculate total_hours on checkout and update shift status
-- ============================================================================

DROP FUNCTION IF EXISTS calculate_checkin_hours() CASCADE;

CREATE OR REPLACE FUNCTION calculate_checkin_hours()
RETURNS TRIGGER AS $$
BEGIN
  -- Only calculate when checkout_time is being set for the first time
  IF NEW.checkout_time IS NOT NULL AND (OLD.checkout_time IS NULL OR OLD.checkout_time IS DISTINCT FROM NEW.checkout_time) THEN
    -- Calculate total hours
    NEW.total_hours := calculate_shift_hours(
      NEW.checkin_time,
      NEW.checkout_time,
      COALESCE(NEW.break_minutes, 0)
    );
    
    -- Update checkin status to checked_out
    NEW.status := 'checked_out';
    
    -- Update scheduled shift status to completed
    UPDATE scheduled_shifts
    SET status = 'completed'
    WHERE id = NEW.shift_id
      AND status != 'completed'; -- Avoid unnecessary updates
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION calculate_checkin_hours IS 'Calculate hours and update statuses when employee checks out';

DROP TRIGGER IF EXISTS calculate_hours ON shift_checkins;
CREATE TRIGGER calculate_hours BEFORE UPDATE ON shift_checkins
  FOR EACH ROW EXECUTE FUNCTION calculate_checkin_hours();


-- ============================================================================
-- Trigger Function: set_checkin_status()
-- Purpose: Automatically set status to 'checked_in' when check-in is created
-- ============================================================================

DROP FUNCTION IF EXISTS set_checkin_status() CASCADE;

CREATE OR REPLACE FUNCTION set_checkin_status()
RETURNS TRIGGER AS $$
BEGIN
  -- Set initial status to checked_in if not specified
  IF NEW.status IS NULL THEN
    NEW.status := 'checked_in';
  END IF;
  
  -- Update scheduled shift status to in_progress
  UPDATE scheduled_shifts
  SET status = 'in_progress'
  WHERE id = NEW.shift_id
    AND status = 'scheduled'; -- Only update if currently scheduled
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION set_checkin_status IS 'Set initial check-in status and update shift to in_progress';

DROP TRIGGER IF EXISTS set_initial_checkin_status ON shift_checkins;
CREATE TRIGGER set_initial_checkin_status BEFORE INSERT ON shift_checkins
  FOR EACH ROW EXECUTE FUNCTION set_checkin_status();


-- ============================================================================
-- Trigger Function: set_request_status()
-- Purpose: Automatically set status to 'pending' and timestamp when request is created
-- ============================================================================

DROP FUNCTION IF EXISTS set_request_status() CASCADE;

CREATE OR REPLACE FUNCTION set_request_status()
RETURNS TRIGGER AS $$
BEGIN
  -- Set initial status to pending if not specified
  IF NEW.status IS NULL THEN
    NEW.status := 'pending';
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION set_request_status IS 'Set initial request status to pending';

DROP TRIGGER IF EXISTS set_initial_request_status ON shift_requests;
CREATE TRIGGER set_initial_request_status BEFORE INSERT ON shift_requests
  FOR EACH ROW EXECUTE FUNCTION set_request_status();


-- ============================================================================
-- Trigger Function: update_request_reviewed_at()
-- Purpose: Automatically set reviewed_at timestamp when status changes
-- ============================================================================

DROP FUNCTION IF EXISTS update_request_reviewed_at() CASCADE;

CREATE OR REPLACE FUNCTION update_request_reviewed_at()
RETURNS TRIGGER AS $$
BEGIN
  -- Set reviewed_at when status changes to approved or denied
  IF NEW.status != OLD.status AND NEW.status IN ('approved', 'denied') THEN
    IF NEW.reviewed_at IS NULL THEN
      NEW.reviewed_at = NOW();
    END IF;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION update_request_reviewed_at IS 'Automatically set reviewed_at when request is approved or denied';

DROP TRIGGER IF EXISTS set_request_reviewed_at ON shift_requests;
CREATE TRIGGER set_request_reviewed_at BEFORE UPDATE ON shift_requests
  FOR EACH ROW EXECUTE FUNCTION update_request_reviewed_at();


-- ============================================================================
-- Trigger Function: notify_shift_assigned()
-- Purpose: Send notification when shift is assigned
-- ============================================================================

DROP FUNCTION IF EXISTS notify_shift_assigned() CASCADE;

CREATE OR REPLACE FUNCTION notify_shift_assigned()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO notifications (
    organization_id, user_id, notification_type,
    title, body, related_entity_type, related_entity_id
  ) VALUES (
    NEW.organization_id,
    NEW.user_id,
    'shift_assigned',
    'New Shift Assigned',
    'You have been assigned a shift on ' || TO_CHAR(NEW.shift_date, 'Mon DD, YYYY') ||
    ' from ' || NEW.start_time::TEXT || ' to ' || NEW.end_time::TEXT,
    'scheduled_shifts',
    NEW.id
  );
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION notify_shift_assigned IS 'Create notification when new shift is assigned';

DROP TRIGGER IF EXISTS notify_on_shift_creation ON scheduled_shifts;
CREATE TRIGGER notify_on_shift_creation AFTER INSERT ON scheduled_shifts
  FOR EACH ROW EXECUTE FUNCTION notify_shift_assigned();


-- ============================================================================
-- Trigger Function: notify_request_status_change()
-- Purpose: Notify employee when request status changes
-- ============================================================================

DROP FUNCTION IF EXISTS notify_request_status_change() CASCADE;

CREATE OR REPLACE FUNCTION notify_request_status_change()
RETURNS TRIGGER AS $$
DECLARE
  v_notification_type notification_type;
  v_title TEXT;
  v_body TEXT;
BEGIN
  IF NEW.status != OLD.status AND NEW.status IN ('approved', 'denied') THEN
    IF NEW.status = 'approved' THEN
      v_notification_type := 'request_approved';
      v_title := 'Request Approved';
      v_body := 'Your ' || NEW.request_type || ' request has been approved';
    ELSE
      v_notification_type := 'request_denied';
      v_title := 'Request Denied';
      v_body := 'Your ' || NEW.request_type || ' request has been denied';
    END IF;
    
    INSERT INTO notifications (
      organization_id, user_id, notification_type,
      title, body, related_entity_type, related_entity_id
    ) VALUES (
      NEW.organization_id,
      NEW.requester_id,
      v_notification_type,
      v_title,
      v_body,
      'shift_requests',
      NEW.id
    );
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION notify_request_status_change IS 'Create notification when request status changes to approved or denied';

DROP TRIGGER IF EXISTS notify_on_request_review ON shift_requests;
CREATE TRIGGER notify_on_request_review AFTER UPDATE ON shift_requests
  FOR EACH ROW EXECUTE FUNCTION notify_request_status_change();


-- ============================================================================
-- Trigger Function: handle_schedule_deletion()
-- Purpose: Deactivate future shifts when schedule is deleted, keep historical
-- ============================================================================

DROP FUNCTION IF EXISTS handle_schedule_deletion() CASCADE;

CREATE OR REPLACE FUNCTION handle_schedule_deletion()
RETURNS TRIGGER AS $$
BEGIN
  -- When a shift template is soft-deleted, cancel future shifts using this template
  IF NEW.deleted_at IS NOT NULL AND OLD.deleted_at IS NULL THEN
    UPDATE scheduled_shifts
    SET status = 'cancelled'
    WHERE template_id = NEW.id
      AND shift_date >= CURRENT_DATE
      AND status = 'scheduled';
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION handle_schedule_deletion IS 'Cancel future scheduled shifts when template is deleted';

DROP TRIGGER IF EXISTS handle_template_deletion ON shift_templates;
CREATE TRIGGER handle_template_deletion AFTER UPDATE ON shift_templates
  FOR EACH ROW EXECUTE FUNCTION handle_schedule_deletion();


-- ============================================================================
-- Trigger Function: validate_shift_times()
-- Purpose: Ensure shift end time is after start time
-- ============================================================================

DROP FUNCTION IF EXISTS validate_shift_times() CASCADE;

CREATE OR REPLACE FUNCTION validate_shift_times()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.end_time <= NEW.start_time THEN
    RAISE EXCEPTION 'Shift end time must be after start time';
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION validate_shift_times IS 'Validate shift times are logical';

DROP TRIGGER IF EXISTS validate_shift_times_trigger ON scheduled_shifts;
CREATE TRIGGER validate_shift_times_trigger BEFORE INSERT OR UPDATE ON scheduled_shifts
  FOR EACH ROW EXECUTE FUNCTION validate_shift_times();


-- ============================================================================
-- Trigger Function: prevent_past_shift_deletion()
-- Purpose: Prevent deletion of historical shifts (completed check-ins)
-- ============================================================================

DROP FUNCTION IF EXISTS prevent_past_shift_deletion() CASCADE;

CREATE OR REPLACE FUNCTION prevent_past_shift_deletion()
RETURNS TRIGGER AS $$
BEGIN
  -- Prevent deletion of completed shifts
  IF OLD.status = 'completed' THEN
    RAISE EXCEPTION 'Cannot delete completed shifts. Use soft delete (cancelled status) instead.';
  END IF;
  
  RETURN OLD;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION prevent_past_shift_deletion IS 'Prevent hard deletion of completed shifts';

DROP TRIGGER IF EXISTS prevent_completed_shift_deletion ON scheduled_shifts;
CREATE TRIGGER prevent_completed_shift_deletion BEFORE DELETE ON scheduled_shifts
  FOR EACH ROW EXECUTE FUNCTION prevent_past_shift_deletion();
