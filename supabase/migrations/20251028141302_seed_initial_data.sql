-- =====================================================
-- SEED DATA
-- =====================================================
-- This migration provides baseline data for development and testing.
-- It can be rerun idempotently using ON CONFLICT clauses.

-- Sample Organization
INSERT INTO organizations (id, name, slug, timezone, locale, settings)
VALUES (
  '00000000-0000-0000-0000-000000000001'::UUID,
  'Demo Organization',
  'demo-org',
  'America/New_York',
  'ru',
  jsonb_build_object(
    'geofence_required', true,
    'geofence_radius_default', 100,
    'overtime_threshold_hours', 40,
    'break_auto_deduct', true,
    'allow_early_checkin_minutes', 15,
    'require_checkout', true,
    'business_hours', jsonb_build_object(
      'start', '08:00',
      'end', '22:00'
    )
  )
)
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  timezone = EXCLUDED.timezone,
  locale = EXCLUDED.locale,
  settings = EXCLUDED.settings,
  updated_at = NOW();

-- Sample Stores
INSERT INTO stores (id, organization_id, name, code, address, city, state, postal_code, country, latitude, longitude, geofence_radius_meters, timezone, phone, is_active)
VALUES 
  (
    '00000000-0000-0000-0000-000000000011'::UUID,
    '00000000-0000-0000-0000-000000000001'::UUID,
    'Главный магазин',
    'MAIN-001',
    'ул. Пушкина, 10',
    'Москва',
    'Московская область',
    '101000',
    'RU',
    55.751244,
    37.618423,
    150,
    'Europe/Moscow',
    '+7 (495) 123-45-67',
    true
  ),
  (
    '00000000-0000-0000-0000-000000000012'::UUID,
    '00000000-0000-0000-0000-000000000001'::UUID,
    'Филиал №2',
    'BRANCH-002',
    'Невский проспект, 25',
    'Санкт-Петербург',
    'Ленинградская область',
    '191186',
    'RU',
    59.934280,
    30.335099,
    120,
    'Europe/Moscow',
    '+7 (812) 987-65-43',
    true
  )
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  code = EXCLUDED.code,
  address = EXCLUDED.address,
  city = EXCLUDED.city,
  state = EXCLUDED.state,
  postal_code = EXCLUDED.postal_code,
  latitude = EXCLUDED.latitude,
  longitude = EXCLUDED.longitude,
  geofence_radius_meters = EXCLUDED.geofence_radius_meters,
  timezone = EXCLUDED.timezone,
  phone = EXCLUDED.phone,
  is_active = EXCLUDED.is_active,
  updated_at = NOW();

-- Sample Shift Templates
INSERT INTO shift_templates (id, organization_id, name, description, default_start_time, default_end_time, break_minutes, color_hex, is_active)
VALUES 
  (
    '00000000-0000-0000-0000-000000000021'::UUID,
    '00000000-0000-0000-0000-000000000001'::UUID,
    'Утренняя смена',
    'Стандартная утренняя смена с 8:00 до 16:00',
    '08:00'::TIME,
    '16:00'::TIME,
    30,
    '#3B82F6',
    true
  ),
  (
    '00000000-0000-0000-0000-000000000022'::UUID,
    '00000000-0000-0000-0000-000000000001'::UUID,
    'Дневная смена',
    'Стандартная дневная смена с 12:00 до 20:00',
    '12:00'::TIME,
    '20:00'::TIME,
    30,
    '#10B981',
    true
  ),
  (
    '00000000-0000-0000-0000-000000000023'::UUID,
    '00000000-0000-0000-0000-000000000001'::UUID,
    'Вечерняя смена',
    'Стандартная вечерняя смена с 16:00 до 00:00',
    '16:00'::TIME,
    '00:00'::TIME,
    30,
    '#F59E0B',
    true
  ),
  (
    '00000000-0000-0000-0000-000000000024'::UUID,
    '00000000-0000-0000-0000-000000000001'::UUID,
    'Ночная смена',
    'Стандартная ночная смена с 00:00 до 08:00',
    '00:00'::TIME,
    '08:00'::TIME,
    30,
    '#8B5CF6',
    true
  ),
  (
    '00000000-0000-0000-0000-000000000025'::UUID,
    '00000000-0000-0000-0000-000000000001'::UUID,
    'Сокращённая смена',
    'Сокращённая смена на 4 часа',
    '09:00'::TIME,
    '13:00'::TIME,
    0,
    '#EC4899',
    true
  )
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  default_start_time = EXCLUDED.default_start_time,
  default_end_time = EXCLUDED.default_end_time,
  break_minutes = EXCLUDED.break_minutes,
  color_hex = EXCLUDED.color_hex,
  is_active = EXCLUDED.is_active,
  updated_at = NOW();

-- Note: Sample users are not seeded here as they require proper Supabase Auth integration.
-- Users should be created through the application's sign-up flow or via Supabase Auth API.
-- The following is a comment showing the structure for reference:

/*
Example user creation (to be done via Supabase Auth):

1. Admin User:
   - email: admin@demo.org
   - role: admin
   - organization_id: 00000000-0000-0000-0000-000000000001
   - store_id: 00000000-0000-0000-0000-000000000011

2. Manager User:
   - email: manager@demo.org
   - role: manager
   - organization_id: 00000000-0000-0000-0000-000000000001
   - store_id: 00000000-0000-0000-0000-000000000011

3. Employee Users:
   - email: employee1@demo.org
   - role: employee
   - organization_id: 00000000-0000-0000-0000-000000000001
   - store_id: 00000000-0000-0000-0000-000000000011
*/

-- =====================================================
-- HELPER FUNCTIONS FOR DEVELOPMENT
-- =====================================================

-- Function to clean all seed data (useful for testing)
CREATE OR REPLACE FUNCTION clean_seed_data()
RETURNS void AS $$
BEGIN
  -- Delete in reverse order of dependencies
  DELETE FROM notifications WHERE organization_id = '00000000-0000-0000-0000-000000000001'::UUID;
  DELETE FROM device_tokens WHERE user_id IN (SELECT id FROM users WHERE organization_id = '00000000-0000-0000-0000-000000000001'::UUID);
  DELETE FROM audit_logs WHERE organization_id = '00000000-0000-0000-0000-000000000001'::UUID;
  DELETE FROM shift_requests WHERE organization_id = '00000000-0000-0000-0000-000000000001'::UUID;
  DELETE FROM shift_checkins WHERE organization_id = '00000000-0000-0000-0000-000000000001'::UUID;
  DELETE FROM scheduled_shifts WHERE organization_id = '00000000-0000-0000-0000-000000000001'::UUID;
  DELETE FROM shift_templates WHERE organization_id = '00000000-0000-0000-0000-000000000001'::UUID;
  DELETE FROM users WHERE organization_id = '00000000-0000-0000-0000-000000000001'::UUID;
  DELETE FROM stores WHERE organization_id = '00000000-0000-0000-0000-000000000001'::UUID;
  DELETE FROM organizations WHERE id = '00000000-0000-0000-0000-000000000001'::UUID;
  
  RAISE NOTICE 'Seed data cleaned successfully';
END;
$$ LANGUAGE plpgsql;
