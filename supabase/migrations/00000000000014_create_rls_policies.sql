-- Migration: Create Row Level Security Policies
-- Description: Comprehensive RLS policies for multi-tenant security
-- Created: 2024
-- Status: Production Ready

-- ============================================================================
-- ENABLE ROW LEVEL SECURITY ON ALL TABLES
-- ============================================================================

ALTER TABLE organizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE stores ENABLE ROW LEVEL SECURITY;
ALTER TABLE shift_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE scheduled_shifts ENABLE ROW LEVEL SECURITY;
ALTER TABLE shift_checkins ENABLE ROW LEVEL SECURITY;
ALTER TABLE shift_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE device_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- HELPER FUNCTION: Get User's Role and Organization
-- ============================================================================

CREATE OR REPLACE FUNCTION auth.user_role()
RETURNS user_role AS $$
  SELECT role FROM users WHERE id = auth.uid();
$$ LANGUAGE sql STABLE SECURITY DEFINER;

CREATE OR REPLACE FUNCTION auth.user_organization_id()
RETURNS UUID AS $$
  SELECT organization_id FROM users WHERE id = auth.uid();
$$ LANGUAGE sql STABLE SECURITY DEFINER;

CREATE OR REPLACE FUNCTION auth.user_store_id()
RETURNS UUID AS $$
  SELECT store_id FROM users WHERE id = auth.uid();
$$ LANGUAGE sql STABLE SECURITY DEFINER;

CREATE OR REPLACE FUNCTION auth.is_admin()
RETURNS BOOLEAN AS $$
  SELECT role = 'admin' FROM users WHERE id = auth.uid();
$$ LANGUAGE sql STABLE SECURITY DEFINER;

CREATE OR REPLACE FUNCTION auth.is_manager()
RETURNS BOOLEAN AS $$
  SELECT role IN ('admin', 'manager') FROM users WHERE id = auth.uid();
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- Helper to check if user manages a specific store
CREATE OR REPLACE FUNCTION auth.manages_store(store_uuid UUID)
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM users u
    WHERE u.id = auth.uid()
      AND (
        u.role = 'admin' 
        OR (u.role = 'manager' AND u.store_id = store_uuid)
      )
  );
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- ============================================================================
-- ORGANIZATIONS TABLE POLICIES
-- ============================================================================

-- Users can view their own organization
CREATE POLICY "organizations_select_own" ON organizations
  FOR SELECT
  USING (id = auth.user_organization_id());

-- Only admins can update organization settings
CREATE POLICY "organizations_update_admin" ON organizations
  FOR UPDATE
  USING (
    id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- ============================================================================
-- USERS TABLE POLICIES
-- ============================================================================

-- Employees can view their own profile
CREATE POLICY "users_select_own" ON users
  FOR SELECT
  USING (auth.uid() = id);

-- Managers can view users in their organization
CREATE POLICY "users_select_manager" ON users
  FOR SELECT
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_manager()
  );

-- Employees can update their own limited fields (not role or sensitive data)
CREATE POLICY "users_update_own" ON users
  FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (
    auth.uid() = id
    -- Prevent role escalation
    AND role = (SELECT role FROM users WHERE id = auth.uid())
    -- Prevent changing organization
    AND organization_id = (SELECT organization_id FROM users WHERE id = auth.uid())
  );

-- Admins can update all users in their organization
CREATE POLICY "users_update_admin" ON users
  FOR UPDATE
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- Only admins can insert users
CREATE POLICY "users_insert_admin" ON users
  FOR INSERT
  WITH CHECK (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- Only admins can delete users (soft delete recommended)
CREATE POLICY "users_delete_admin" ON users
  FOR DELETE
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- ============================================================================
-- STORES TABLE POLICIES
-- ============================================================================

-- Employees can view stores in their organization
CREATE POLICY "stores_select_employee" ON stores
  FOR SELECT
  USING (organization_id = auth.user_organization_id());

-- Only admins can create stores
CREATE POLICY "stores_insert_admin" ON stores
  FOR INSERT
  WITH CHECK (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- Only admins can update stores
CREATE POLICY "stores_update_admin" ON stores
  FOR UPDATE
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- Only admins can delete stores
CREATE POLICY "stores_delete_admin" ON stores
  FOR DELETE
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- ============================================================================
-- SHIFT TEMPLATES TABLE POLICIES
-- ============================================================================

-- Managers can view templates in their organization
CREATE POLICY "templates_select_manager" ON shift_templates
  FOR SELECT
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_manager()
  );

-- Only managers can create templates
CREATE POLICY "templates_insert_manager" ON shift_templates
  FOR INSERT
  WITH CHECK (
    organization_id = auth.user_organization_id()
    AND auth.is_manager()
  );

-- Only managers can update templates
CREATE POLICY "templates_update_manager" ON shift_templates
  FOR UPDATE
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_manager()
  );

-- Only admins can delete templates
CREATE POLICY "templates_delete_admin" ON shift_templates
  FOR DELETE
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- ============================================================================
-- SCHEDULED SHIFTS TABLE POLICIES
-- ============================================================================

-- Employees can view their own shifts
CREATE POLICY "shifts_select_own" ON scheduled_shifts
  FOR SELECT
  USING (auth.uid() = user_id);

-- Managers can view shifts in their organization
-- Managers are restricted to their store's shifts
CREATE POLICY "shifts_select_manager" ON scheduled_shifts
  FOR SELECT
  USING (
    organization_id = auth.user_organization_id()
    AND (
      auth.is_admin()
      OR (
        auth.user_role() = 'manager'
        AND store_id = auth.user_store_id()
      )
    )
  );

-- Managers can create shifts
-- Managers can only create shifts for their store
CREATE POLICY "shifts_insert_manager" ON scheduled_shifts
  FOR INSERT
  WITH CHECK (
    organization_id = auth.user_organization_id()
    AND auth.is_manager()
    AND (
      auth.is_admin()
      OR store_id = auth.user_store_id()
    )
  );

-- Managers can update shifts
-- Managers can only update shifts for their store
CREATE POLICY "shifts_update_manager" ON scheduled_shifts
  FOR UPDATE
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_manager()
    AND (
      auth.is_admin()
      OR store_id = auth.user_store_id()
    )
  );

-- Only admins can delete shifts
CREATE POLICY "shifts_delete_admin" ON scheduled_shifts
  FOR DELETE
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- ============================================================================
-- SHIFT CHECKINS TABLE POLICIES
-- ============================================================================

-- Employees can view their own check-ins
CREATE POLICY "checkins_select_own" ON shift_checkins
  FOR SELECT
  USING (auth.uid() = user_id);

-- Managers can view check-ins in their organization
-- Managers restricted to their store
CREATE POLICY "checkins_select_manager" ON shift_checkins
  FOR SELECT
  USING (
    organization_id = auth.user_organization_id()
    AND (
      auth.is_admin()
      OR (
        auth.user_role() = 'manager'
        AND store_id = auth.user_store_id()
      )
    )
  );

-- Employees can create their own check-ins
-- Must match their user_id and organization
CREATE POLICY "checkins_insert_own" ON shift_checkins
  FOR INSERT
  WITH CHECK (
    auth.uid() = user_id
    AND organization_id = auth.user_organization_id()
  );

-- Employees can update their own check-ins (for checkout)
-- Cannot change user_id or organization_id
CREATE POLICY "checkins_update_own" ON shift_checkins
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (
    auth.uid() = user_id
    AND organization_id = auth.user_organization_id()
  );

-- Managers can update check-ins in their scope
-- Managers restricted to their store
CREATE POLICY "checkins_update_manager" ON shift_checkins
  FOR UPDATE
  USING (
    organization_id = auth.user_organization_id()
    AND (
      auth.is_admin()
      OR (
        auth.user_role() = 'manager'
        AND store_id = auth.user_store_id()
      )
    )
  );

-- Only admins can delete check-ins (should be rare)
CREATE POLICY "checkins_delete_admin" ON shift_checkins
  FOR DELETE
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- ============================================================================
-- SHIFT REQUESTS TABLE POLICIES
-- ============================================================================

-- Employees can view their own requests
CREATE POLICY "requests_select_own" ON shift_requests
  FOR SELECT
  USING (auth.uid() = requester_id);

-- Managers can view requests in their organization
-- Managers restricted to requests affecting their store's shifts
CREATE POLICY "requests_select_manager" ON shift_requests
  FOR SELECT
  USING (
    organization_id = auth.user_organization_id()
    AND (
      auth.is_admin()
      OR (
        auth.user_role() = 'manager'
        AND EXISTS (
          SELECT 1 FROM scheduled_shifts ss
          WHERE ss.id = shift_requests.target_shift_id
            AND ss.store_id = auth.user_store_id()
        )
      )
    )
  );

-- Employees can create their own requests
CREATE POLICY "requests_insert_own" ON shift_requests
  FOR INSERT
  WITH CHECK (
    auth.uid() = requester_id
    AND organization_id = auth.user_organization_id()
  );

-- Employees can update their own pending requests (to cancel)
CREATE POLICY "requests_update_own" ON shift_requests
  FOR UPDATE
  USING (
    auth.uid() = requester_id 
    AND status = 'pending'
  )
  WITH CHECK (
    auth.uid() = requester_id
    AND status IN ('pending', 'cancelled', 'withdrawn')
  );

-- Managers can update requests for approval
-- Managers restricted to requests affecting their store
CREATE POLICY "requests_update_manager" ON shift_requests
  FOR UPDATE
  USING (
    organization_id = auth.user_organization_id()
    AND (
      auth.is_admin()
      OR (
        auth.user_role() = 'manager'
        AND EXISTS (
          SELECT 1 FROM scheduled_shifts ss
          WHERE ss.id = shift_requests.target_shift_id
            AND ss.store_id = auth.user_store_id()
        )
      )
    )
  );

-- Only admins can delete requests
CREATE POLICY "requests_delete_admin" ON shift_requests
  FOR DELETE
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- ============================================================================
-- NOTIFICATIONS TABLE POLICIES
-- ============================================================================

-- Users can only view their own notifications
CREATE POLICY "notifications_select_own" ON notifications
  FOR SELECT
  USING (auth.uid() = user_id);

-- Users can update (mark as read) their own notifications
CREATE POLICY "notifications_update_own" ON notifications
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Users can delete their own notifications
CREATE POLICY "notifications_delete_own" ON notifications
  FOR DELETE
  USING (auth.uid() = user_id);

-- System can insert notifications (via service role key)
-- Note: INSERT policy intentionally omitted for regular users
-- Notifications should be created via triggers or service role

-- ============================================================================
-- DEVICE TOKENS TABLE POLICIES
-- ============================================================================

-- Users can view their own device tokens
CREATE POLICY "device_tokens_select_own" ON device_tokens
  FOR SELECT
  USING (auth.uid() = user_id);

-- Users can insert their own device tokens
CREATE POLICY "device_tokens_insert_own" ON device_tokens
  FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Users can update their own device tokens
CREATE POLICY "device_tokens_update_own" ON device_tokens
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Users can delete their own device tokens
CREATE POLICY "device_tokens_delete_own" ON device_tokens
  FOR DELETE
  USING (auth.uid() = user_id);

-- ============================================================================
-- AUDIT LOGS TABLE POLICIES
-- ============================================================================

-- Only admins can view audit logs in their organization
CREATE POLICY "audit_logs_select_admin" ON audit_logs
  FOR SELECT
  USING (
    organization_id = auth.user_organization_id()
    AND auth.is_admin()
  );

-- No direct INSERT policy - audit logs created via triggers or service role
-- No UPDATE or DELETE policies - audit logs are immutable

-- ============================================================================
-- GRANT PERMISSIONS ON HELPER FUNCTIONS
-- ============================================================================

GRANT EXECUTE ON FUNCTION auth.user_role() TO authenticated;
GRANT EXECUTE ON FUNCTION auth.user_organization_id() TO authenticated;
GRANT EXECUTE ON FUNCTION auth.user_store_id() TO authenticated;
GRANT EXECUTE ON FUNCTION auth.is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION auth.is_manager() TO authenticated;
GRANT EXECUTE ON FUNCTION auth.manages_store(UUID) TO authenticated;

-- ============================================================================
-- COMMENTS FOR DOCUMENTATION
-- ============================================================================

COMMENT ON FUNCTION auth.user_role() IS 'Returns the role of the currently authenticated user';
COMMENT ON FUNCTION auth.user_organization_id() IS 'Returns the organization_id of the currently authenticated user';
COMMENT ON FUNCTION auth.user_store_id() IS 'Returns the store_id of the currently authenticated user';
COMMENT ON FUNCTION auth.is_admin() IS 'Returns true if the current user is an admin';
COMMENT ON FUNCTION auth.is_manager() IS 'Returns true if the current user is a manager or admin';
COMMENT ON FUNCTION auth.manages_store(UUID) IS 'Returns true if the current user manages the specified store';

COMMENT ON POLICY "users_select_own" ON users IS 'Employees can view their own profile';
COMMENT ON POLICY "users_select_manager" ON users IS 'Managers can view all users in their organization';
COMMENT ON POLICY "shifts_select_own" ON scheduled_shifts IS 'Employees can view their own shifts';
COMMENT ON POLICY "shifts_select_manager" ON scheduled_shifts IS 'Managers can view shifts in their store/organization';
COMMENT ON POLICY "checkins_insert_own" ON shift_checkins IS 'Employees can create check-ins for their shifts';
COMMENT ON POLICY "requests_insert_own" ON shift_requests IS 'Employees can submit shift requests';

-- ============================================================================
-- END OF MIGRATION
-- ============================================================================
