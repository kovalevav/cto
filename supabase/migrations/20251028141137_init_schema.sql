-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "cube";
CREATE EXTENSION IF NOT EXISTS "earthdistance";

-- =====================================================
-- ENUMERATION TYPES
-- =====================================================

-- User access levels
CREATE TYPE user_role AS ENUM (
  'employee',
  'manager',
  'admin'
);

-- Employment classification
CREATE TYPE employment_type AS ENUM (
  'full_time',
  'part_time',
  'contractor',
  'temporary'
);

-- Shift lifecycle state
CREATE TYPE shift_status AS ENUM (
  'scheduled',
  'in_progress',
  'completed',
  'cancelled',
  'no_show',
  'missed'
);

-- Check-in record status
CREATE TYPE checkin_status AS ENUM (
  'checked_in',
  'checked_out',
  'incomplete'
);

-- Shift change request types
CREATE TYPE request_type AS ENUM (
  'time_off',
  'shift_swap',
  'schedule_change',
  'shift_coverage'
);

-- Request approval state
CREATE TYPE request_status AS ENUM (
  'pending',
  'approved',
  'denied',
  'cancelled',
  'withdrawn'
);

-- Notification categories
CREATE TYPE notification_type AS ENUM (
  'shift_assigned',
  'shift_updated',
  'shift_cancelled',
  'shift_reminder',
  'request_approved',
  'request_denied',
  'request_pending',
  'checkin_reminder',
  'checkout_reminder',
  'system_alert'
);

-- Device platforms for push notifications
CREATE TYPE device_platform AS ENUM (
  'ios',
  'android',
  'web'
);

-- =====================================================
-- CORE TABLES
-- =====================================================

-- Organizations (multi-tenant root)
CREATE TABLE organizations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL,
  timezone TEXT NOT NULL DEFAULT 'UTC',
  locale TEXT NOT NULL DEFAULT 'en',
  settings JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  
  CONSTRAINT organizations_name_check CHECK (LENGTH(name) >= 2),
  CONSTRAINT organizations_slug_check CHECK (slug ~ '^[a-z0-9-]+$')
);

-- Stores (physical work locations)
CREATE TABLE stores (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  name TEXT NOT NULL,
  code TEXT,
  address TEXT NOT NULL,
  city TEXT NOT NULL,
  state TEXT,
  postal_code TEXT,
  country TEXT NOT NULL DEFAULT 'US',
  latitude DECIMAL(10, 8) NOT NULL,
  longitude DECIMAL(11, 8) NOT NULL,
  geofence_radius_meters INT NOT NULL DEFAULT 100,
  timezone TEXT NOT NULL DEFAULT 'UTC',
  phone TEXT,
  manager_id UUID,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  settings JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  
  CONSTRAINT stores_name_check CHECK (LENGTH(name) >= 2),
  CONSTRAINT stores_latitude_check CHECK (latitude BETWEEN -90 AND 90),
  CONSTRAINT stores_longitude_check CHECK (longitude BETWEEN -180 AND 180),
  CONSTRAINT stores_geofence_check CHECK (geofence_radius_meters BETWEEN 10 AND 1000)
);

-- Users (employee and admin accounts)
CREATE TABLE users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  email TEXT UNIQUE NOT NULL,
  full_name TEXT NOT NULL,
  phone TEXT,
  avatar_url TEXT,
  role user_role NOT NULL DEFAULT 'employee',
  employment_type employment_type NOT NULL DEFAULT 'full_time',
  hourly_rate DECIMAL(10, 2),
  store_id UUID REFERENCES stores(id) ON DELETE SET NULL,
  hire_date DATE,
  birth_date DATE,
  address TEXT,
  emergency_contact_name TEXT,
  emergency_contact_phone TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  settings JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  
  CONSTRAINT users_email_check CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
  CONSTRAINT users_hourly_rate_check CHECK (hourly_rate >= 0),
  CONSTRAINT users_full_name_check CHECK (LENGTH(full_name) >= 2)
);

-- Add foreign key for stores.manager_id after users table exists
ALTER TABLE stores ADD CONSTRAINT stores_manager_id_fkey 
  FOREIGN KEY (manager_id) REFERENCES users(id) ON DELETE SET NULL;

-- Shift templates (reusable shift definitions)
CREATE TABLE shift_templates (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  name TEXT NOT NULL,
  description TEXT,
  default_start_time TIME NOT NULL,
  default_end_time TIME NOT NULL,
  break_minutes INT NOT NULL DEFAULT 0,
  color_hex TEXT NOT NULL DEFAULT '#3B82F6',
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT templates_name_check CHECK (LENGTH(name) >= 2),
  CONSTRAINT templates_break_check CHECK (break_minutes >= 0 AND break_minutes <= 480),
  CONSTRAINT templates_time_check CHECK (default_end_time > default_start_time),
  CONSTRAINT templates_color_check CHECK (color_hex ~ '^#[0-9A-Fa-f]{6}$')
);

-- Scheduled shifts (shift assignments)
CREATE TABLE scheduled_shifts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  template_id UUID REFERENCES shift_templates(id) ON DELETE SET NULL,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  store_id UUID NOT NULL REFERENCES stores(id) ON DELETE RESTRICT,
  shift_date DATE NOT NULL,
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  break_minutes INT NOT NULL DEFAULT 0,
  status shift_status NOT NULL DEFAULT 'scheduled',
  notes TEXT,
  created_by UUID REFERENCES users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  published_at TIMESTAMPTZ,
  
  CONSTRAINT shifts_break_check CHECK (break_minutes >= 0),
  CONSTRAINT shifts_time_check CHECK (end_time > start_time),
  CONSTRAINT shifts_no_overlap UNIQUE (user_id, shift_date, start_time)
);

-- Shift check-ins (attendance tracking)
CREATE TABLE shift_checkins (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  shift_id UUID NOT NULL REFERENCES scheduled_shifts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  store_id UUID NOT NULL REFERENCES stores(id) ON DELETE RESTRICT,
  
  -- Check-in details
  checkin_time TIMESTAMPTZ NOT NULL,
  checkin_latitude DECIMAL(10, 8),
  checkin_longitude DECIMAL(11, 8),
  checkin_within_geofence BOOLEAN,
  checkin_device_info JSONB,
  checkin_ip_address INET,
  checkin_notes TEXT,
  
  -- Check-out details
  checkout_time TIMESTAMPTZ,
  checkout_latitude DECIMAL(10, 8),
  checkout_longitude DECIMAL(11, 8),
  checkout_within_geofence BOOLEAN,
  checkout_device_info JSONB,
  checkout_ip_address INET,
  checkout_notes TEXT,
  
  -- Calculated fields
  total_hours DECIMAL(5, 2),
  break_minutes INT NOT NULL DEFAULT 0,
  status checkin_status NOT NULL DEFAULT 'checked_in',
  
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT checkins_total_hours_check CHECK (total_hours >= 0),
  CONSTRAINT checkins_break_check CHECK (break_minutes >= 0),
  CONSTRAINT checkins_checkout_after_checkin CHECK (checkout_time IS NULL OR checkout_time > checkin_time),
  CONSTRAINT checkins_shift_unique UNIQUE (shift_id)
);

-- Shift requests (time off, swaps, changes)
CREATE TABLE shift_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  requester_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  request_type request_type NOT NULL,
  
  -- Time range
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  
  -- Type-specific references
  target_shift_id UUID REFERENCES scheduled_shifts(id) ON DELETE SET NULL,
  swap_with_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  
  -- Request details
  reason TEXT,
  status request_status NOT NULL DEFAULT 'pending',
  
  -- Review information
  reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ,
  review_notes TEXT,
  
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT requests_date_check CHECK (end_date >= start_date),
  CONSTRAINT requests_swap_user_check CHECK (
    request_type != 'shift_swap' OR swap_with_user_id IS NOT NULL
  )
);

-- =====================================================
-- SUPPORTING TABLES
-- =====================================================

-- Notifications (in-app alerts)
CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  notification_type notification_type NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  related_entity_type TEXT,
  related_entity_id UUID,
  action_url TEXT,
  data JSONB NOT NULL DEFAULT '{}'::jsonb,
  read_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMPTZ,
  
  CONSTRAINT notifications_title_check CHECK (LENGTH(title) > 0),
  CONSTRAINT notifications_body_check CHECK (LENGTH(body) > 0)
);

-- Device tokens (push notification tokens)
CREATE TABLE device_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token TEXT NOT NULL,
  platform device_platform NOT NULL,
  device_name TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  last_used_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT device_tokens_unique UNIQUE (user_id, token)
);

-- Audit logs (compliance and security)
CREATE TABLE audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  action TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_id UUID,
  old_values JSONB,
  new_values JSONB,
  ip_address INET,
  user_agent TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT audit_logs_action_check CHECK (LENGTH(action) > 0)
);

-- =====================================================
-- INDEXES
-- =====================================================

-- Organizations indexes
CREATE INDEX idx_organizations_deleted_at ON organizations(deleted_at);

-- Stores indexes
CREATE INDEX idx_stores_organization_id ON stores(organization_id);
CREATE INDEX idx_stores_org_active ON stores(organization_id, is_active);
CREATE INDEX idx_stores_manager_id ON stores(manager_id);
CREATE INDEX idx_stores_coordinates ON stores USING GIST(ll_to_earth(latitude, longitude));

-- Users indexes
CREATE INDEX idx_users_organization_id ON users(organization_id);
CREATE INDEX idx_users_org_role ON users(organization_id, role);
CREATE INDEX idx_users_org_active ON users(organization_id, is_active);
CREATE INDEX idx_users_store_id ON users(store_id);

-- Shift templates indexes
CREATE INDEX idx_templates_org_active ON shift_templates(organization_id, is_active);

-- Scheduled shifts indexes
CREATE INDEX idx_shifts_org_date ON scheduled_shifts(organization_id, shift_date);
CREATE INDEX idx_shifts_user_date ON scheduled_shifts(user_id, shift_date DESC);
CREATE INDEX idx_shifts_store_date ON scheduled_shifts(store_id, shift_date);
CREATE INDEX idx_shifts_org_status ON scheduled_shifts(organization_id, status, shift_date);
CREATE INDEX idx_shifts_user_date_time ON scheduled_shifts(user_id, shift_date, start_time);

-- Shift check-ins indexes
CREATE INDEX idx_checkins_org_time ON shift_checkins(organization_id, checkin_time DESC);
CREATE INDEX idx_checkins_user_time ON shift_checkins(user_id, checkin_time DESC);
CREATE INDEX idx_checkins_store_time ON shift_checkins(store_id, checkin_time);
CREATE INDEX idx_checkins_status ON shift_checkins(status);

-- Shift requests indexes
CREATE INDEX idx_requests_org_status ON shift_requests(organization_id, status);
CREATE INDEX idx_requests_requester_status ON shift_requests(requester_id, status);
CREATE INDEX idx_requests_org_created ON shift_requests(organization_id, created_at DESC);
CREATE INDEX idx_requests_reviewed_by ON shift_requests(reviewed_by);
CREATE INDEX idx_requests_org_status_created ON shift_requests(organization_id, status, created_at DESC);

-- Notifications indexes
CREATE INDEX idx_notifications_user_created ON notifications(user_id, created_at DESC);
CREATE INDEX idx_notifications_user_unread ON notifications(user_id, created_at DESC) WHERE read_at IS NULL;
CREATE INDEX idx_notifications_org_created ON notifications(organization_id, created_at);
CREATE INDEX idx_notifications_expires_at ON notifications(expires_at);

-- Device tokens indexes
CREATE INDEX idx_device_tokens_user_active ON device_tokens(user_id, is_active);

-- Audit logs indexes
CREATE INDEX idx_audit_logs_org_created ON audit_logs(organization_id, created_at DESC);
CREATE INDEX idx_audit_logs_user_created ON audit_logs(user_id, created_at DESC);
CREATE INDEX idx_audit_logs_entity ON audit_logs(entity_type, entity_id);

-- =====================================================
-- TRIGGERS
-- =====================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply updated_at trigger to tables
CREATE TRIGGER update_organizations_updated_at
  BEFORE UPDATE ON organizations
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_stores_updated_at
  BEFORE UPDATE ON stores
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_users_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_shift_templates_updated_at
  BEFORE UPDATE ON shift_templates
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_scheduled_shifts_updated_at
  BEFORE UPDATE ON scheduled_shifts
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_shift_checkins_updated_at
  BEFORE UPDATE ON shift_checkins
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_shift_requests_updated_at
  BEFORE UPDATE ON shift_requests
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_device_tokens_updated_at
  BEFORE UPDATE ON device_tokens
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- ROW LEVEL SECURITY (RLS)
-- =====================================================

-- Enable RLS on all tables
ALTER TABLE organizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE stores ENABLE ROW LEVEL SECURITY;
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE shift_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE scheduled_shifts ENABLE ROW LEVEL SECURITY;
ALTER TABLE shift_checkins ENABLE ROW LEVEL SECURITY;
ALTER TABLE shift_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE device_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

-- Helper function to get user's organization_id from auth
CREATE OR REPLACE FUNCTION auth.user_organization_id()
RETURNS UUID AS $$
  SELECT organization_id FROM public.users WHERE id = auth.uid();
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- Helper function to get user's role from auth
CREATE OR REPLACE FUNCTION auth.user_role()
RETURNS user_role AS $$
  SELECT role FROM public.users WHERE id = auth.uid();
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- Organizations policies
CREATE POLICY "Users can view their organization"
  ON organizations FOR SELECT
  USING (id = auth.user_organization_id());

CREATE POLICY "Admins can update their organization"
  ON organizations FOR UPDATE
  USING (id = auth.user_organization_id() AND auth.user_role() = 'admin')
  WITH CHECK (id = auth.user_organization_id() AND auth.user_role() = 'admin');

-- Stores policies
CREATE POLICY "Users can view stores in their organization"
  ON stores FOR SELECT
  USING (organization_id = auth.user_organization_id());

CREATE POLICY "Managers and admins can manage stores"
  ON stores FOR ALL
  USING (organization_id = auth.user_organization_id() AND auth.user_role() IN ('manager', 'admin'))
  WITH CHECK (organization_id = auth.user_organization_id() AND auth.user_role() IN ('manager', 'admin'));

-- Users policies
CREATE POLICY "Users can view users in their organization"
  ON users FOR SELECT
  USING (organization_id = auth.user_organization_id());

CREATE POLICY "Users can update their own profile"
  ON users FOR UPDATE
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

CREATE POLICY "Admins can manage all users in organization"
  ON users FOR ALL
  USING (organization_id = auth.user_organization_id() AND auth.user_role() = 'admin')
  WITH CHECK (organization_id = auth.user_organization_id() AND auth.user_role() = 'admin');

-- Shift templates policies
CREATE POLICY "Users can view templates in their organization"
  ON shift_templates FOR SELECT
  USING (organization_id = auth.user_organization_id());

CREATE POLICY "Managers and admins can manage templates"
  ON shift_templates FOR ALL
  USING (organization_id = auth.user_organization_id() AND auth.user_role() IN ('manager', 'admin'))
  WITH CHECK (organization_id = auth.user_organization_id() AND auth.user_role() IN ('manager', 'admin'));

-- Scheduled shifts policies
CREATE POLICY "Users can view shifts in their organization"
  ON scheduled_shifts FOR SELECT
  USING (organization_id = auth.user_organization_id());

CREATE POLICY "Managers and admins can manage shifts"
  ON scheduled_shifts FOR ALL
  USING (organization_id = auth.user_organization_id() AND auth.user_role() IN ('manager', 'admin'))
  WITH CHECK (organization_id = auth.user_organization_id() AND auth.user_role() IN ('manager', 'admin'));

-- Shift check-ins policies
CREATE POLICY "Users can view their own check-ins"
  ON shift_checkins FOR SELECT
  USING (user_id = auth.uid() OR organization_id = auth.user_organization_id());

CREATE POLICY "Users can create their own check-ins"
  ON shift_checkins FOR INSERT
  WITH CHECK (user_id = auth.uid() AND organization_id = auth.user_organization_id());

CREATE POLICY "Users can update their own check-ins"
  ON shift_checkins FOR UPDATE
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "Managers and admins can manage check-ins"
  ON shift_checkins FOR ALL
  USING (organization_id = auth.user_organization_id() AND auth.user_role() IN ('manager', 'admin'))
  WITH CHECK (organization_id = auth.user_organization_id() AND auth.user_role() IN ('manager', 'admin'));

-- Shift requests policies
CREATE POLICY "Users can view requests in their organization"
  ON shift_requests FOR SELECT
  USING (organization_id = auth.user_organization_id());

CREATE POLICY "Users can create their own requests"
  ON shift_requests FOR INSERT
  WITH CHECK (requester_id = auth.uid() AND organization_id = auth.user_organization_id());

CREATE POLICY "Users can update their own pending requests"
  ON shift_requests FOR UPDATE
  USING (requester_id = auth.uid() AND status = 'pending')
  WITH CHECK (requester_id = auth.uid() AND status = 'pending');

CREATE POLICY "Managers and admins can manage requests"
  ON shift_requests FOR ALL
  USING (organization_id = auth.user_organization_id() AND auth.user_role() IN ('manager', 'admin'))
  WITH CHECK (organization_id = auth.user_organization_id() AND auth.user_role() IN ('manager', 'admin'));

-- Notifications policies
CREATE POLICY "Users can view their own notifications"
  ON notifications FOR SELECT
  USING (user_id = auth.uid());

CREATE POLICY "Users can update their own notifications"
  ON notifications FOR UPDATE
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "System can create notifications"
  ON notifications FOR INSERT
  WITH CHECK (organization_id = auth.user_organization_id());

-- Device tokens policies
CREATE POLICY "Users can manage their own device tokens"
  ON device_tokens FOR ALL
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- Audit logs policies
CREATE POLICY "Admins can view audit logs for their organization"
  ON audit_logs FOR SELECT
  USING (organization_id = auth.user_organization_id() AND auth.user_role() = 'admin');
