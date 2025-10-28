# ShiftTracker Database Schema Specification

## Document Information
- **Version:** 1.0
- **Last Updated:** 2024
- **Status:** Ready for Implementation
- **Database:** PostgreSQL 15+ (Supabase)
- **ORM/Client:** Supabase PostgREST API

---

## Table of Contents

1. [Overview](#overview)
2. [Entity Relationship Diagram](#entity-relationship-diagram)
3. [Enumeration Types](#enumeration-types)
4. [Core Tables](#core-tables)
5. [Supporting Tables](#supporting-tables)
6. [Indexes](#indexes)
7. [Database Views](#database-views)
8. [Stored Procedures & Functions](#stored-procedures--functions)
9. [Database Triggers](#database-triggers)
10. [Row Level Security Policies](#row-level-security-policies)
11. [Data Integrity Rules](#data-integrity-rules)
12. [Migration Strategy](#migration-strategy)
13. [Performance Considerations](#performance-considerations)

---

## 1. Overview

### 1.1 Purpose

This document provides a comprehensive specification of the ShiftTracker database schema, designed to support employee shift management, time tracking, scheduling, and workforce administration.

### 1.2 Key Design Principles

1. **Multi-tenancy**: All data is organization-scoped for isolation
2. **Audit Trail**: Track creation and modification timestamps on all entities
3. **Soft Deletes**: Use deleted_at columns instead of hard deletes where appropriate
4. **Referential Integrity**: Enforce foreign key constraints with appropriate cascade rules
5. **Type Safety**: Use enums for status fields and consistent UUID for all primary keys
6. **Performance**: Strategic indexing for common query patterns
7. **Security**: Row Level Security (RLS) policies on all tables

### 1.3 Naming Conventions

- **Tables**: Plural snake_case (e.g., `scheduled_shifts`)
- **Columns**: Snake_case (e.g., `created_at`)
- **Primary Keys**: `id` (UUID)
- **Foreign Keys**: `{entity}_id` (e.g., `user_id`)
- **Enums**: Singular snake_case (e.g., `user_role`)
- **Indexes**: `idx_{table}_{columns}` (e.g., `idx_shifts_user_date`)
- **Constraints**: `{table}_{column}_{type}` (e.g., `users_email_unique`)

---

## 2. Entity Relationship Diagram

### 2.1 ERD Diagram

```
┌─────────────────┐
│  organizations  │
│─────────────────│
│ id (PK)         │
│ name            │
│ settings        │
│ timezone        │
└────────┬────────┘
         │
         │ 1:N
         │
┌────────┴────────┐       ┌─────────────────┐
│     stores      │       │      users      │
│─────────────────│       │─────────────────│
│ id (PK)         │       │ id (PK, FK)     │───┐
│ organization_id │◄──────│ organization_id │   │
│ name            │       │ email           │   │
│ address         │       │ full_name       │   │
│ coordinates     │       │ role            │   │
│ geofence_radius │       │ employment_type │   │
└────────┬────────┘       │ hourly_rate     │   │
         │                │ store_id (FK)   │───┤
         │                └────────┬────────┘   │
         │                         │            │
         │                         │ 1:N        │
         │ 1:N                     │            │
         │                ┌────────┴─────────┐  │
         │                │ scheduled_shifts │  │
         │                │──────────────────│  │
         │                │ id (PK)          │  │
         │                │ organization_id  │  │
         │                │ template_id (FK) │◄─┤
         │                │ user_id (FK)     │──┤
         │                │ store_id (FK)    │──┤
         │                │ shift_date       │  │
         │                │ start_time       │  │
         │                │ end_time         │  │
         │                │ status           │  │
         │                └────────┬─────────┘  │
         │                         │            │
         │                         │ 1:1        │
         │                         │            │
         └─────────────────┬───────┴─────────┐  │
                           │ shift_checkins  │  │
                           │─────────────────│  │
                           │ id (PK)         │  │
                           │ shift_id (FK)   │──┘
                           │ user_id (FK)    │──┘
                           │ store_id (FK)   │──┘
                           │ checkin_time    │
                           │ checkout_time   │
                           │ checkin_lat     │
                           │ checkin_lng     │
                           │ checkout_lat    │
                           │ checkout_lng    │
                           │ total_hours     │
                           │ break_minutes   │
                           │ status          │
                           └─────────────────┘

┌──────────────────┐        ┌─────────────────┐
│ shift_templates  │        │ shift_requests  │
│──────────────────│        │─────────────────│
│ id (PK)          │        │ id (PK)         │
│ organization_id  │        │ requester_id    │──┐
│ name             │        │ organization_id │  │
│ default_start    │        │ request_type    │  │
│ default_end      │        │ start_date      │  │
│ break_minutes    │        │ end_date        │  │
│ color_hex        │        │ target_shift_id │──┤
└──────────────────┘        │ swap_user_id    │──┤
                            │ reason          │  │
┌──────────────────┐        │ status          │  │
│   notifications  │        │ reviewed_by     │──┤
│──────────────────│        │ reviewed_at     │  │
│ id (PK)          │        │ review_notes    │  │
│ user_id (FK)     │──┐     └─────────────────┘  │
│ organization_id  │  │                           │
│ title            │  │     ┌─────────────────┐  │
│ body             │  │     │  device_tokens  │  │
│ notification_type│  │     │─────────────────│  │
│ related_id       │  │     │ id (PK)         │  │
│ data             │  │     │ user_id (FK)    │──┘
│ read_at          │  │     │ token           │
│ created_at       │  │     │ platform        │
└──────────────────┘  │     │ device_name     │
                      │     └─────────────────┘
                      │
                      └─────users.id
```

### 2.2 Relationship Summary

| Parent Table | Child Table | Relationship | Cascade Rule | Notes |
|--------------|-------------|--------------|--------------|-------|
| organizations | stores | 1:N | RESTRICT | Cannot delete org with stores |
| organizations | users | 1:N | RESTRICT | Cannot delete org with users |
| organizations | scheduled_shifts | 1:N | RESTRICT | Organization scope |
| organizations | shift_requests | 1:N | RESTRICT | Organization scope |
| stores | scheduled_shifts | 1:N | SET NULL | Allow store deletion |
| stores | shift_checkins | 1:N | SET NULL | Preserve history |
| users | scheduled_shifts | 1:N | RESTRICT | Cannot delete user with shifts |
| users | shift_checkins | 1:N | RESTRICT | Cannot delete user with checkins |
| users | shift_requests | 1:N | CASCADE | Delete requests with user |
| users | notifications | 1:N | CASCADE | Delete notifications with user |
| users | device_tokens | 1:N | CASCADE | Delete tokens with user |
| scheduled_shifts | shift_checkins | 1:1 | CASCADE | Delete checkin with shift |
| scheduled_shifts | shift_requests | 1:N | SET NULL | Preserve requests |
| shift_templates | scheduled_shifts | 1:N | SET NULL | Allow template deletion |

---

## 3. Enumeration Types

### 3.1 user_role

Defines user access levels within the system.

```sql
CREATE TYPE user_role AS ENUM (
  'employee',    -- Standard employee: can check-in, view own schedule, submit requests
  'manager',     -- Store manager: can manage schedules for their store, approve requests
  'admin'        -- Organization admin: full access to all features and settings
);
```

**Business Rules:**
- Default role for new users: `employee`
- Role changes require admin privileges
- At least one admin must exist per organization

### 3.2 employment_type

Defines employment classification for labor law compliance and scheduling.

```sql
CREATE TYPE employment_type AS ENUM (
  'full_time',   -- Regular full-time employee (typically 40hrs/week)
  'part_time',   -- Part-time employee (< 40hrs/week)
  'contractor',  -- Independent contractor (different tax treatment)
  'temporary'    -- Temporary/seasonal worker
);
```

**Usage:** Affects scheduling rules, overtime calculations, and reporting.

### 3.3 shift_status

Tracks the lifecycle state of scheduled shifts.

```sql
CREATE TYPE shift_status AS ENUM (
  'scheduled',   -- Future shift, assigned to employee
  'in_progress', -- Employee has checked in, shift active
  'completed',   -- Employee checked out, hours recorded
  'cancelled',   -- Shift cancelled before start
  'no_show',     -- Employee did not check in (automated or manual)
  'missed'       -- Employee did not show up (confirmed absence)
);
```

**State Transitions:**
- scheduled → in_progress (on check-in)
- in_progress → completed (on check-out)
- scheduled → cancelled (admin action)
- scheduled → no_show (automated, 30min after start_time)

### 3.4 checkin_status

Tracks check-in record completion state.

```sql
CREATE TYPE checkin_status AS ENUM (
  'checked_in',  -- Employee checked in, shift active
  'checked_out', -- Employee checked out, hours finalized
  'incomplete'   -- Shift ended but no checkout recorded
);
```

### 3.5 request_type

Categorizes different types of shift change requests.

```sql
CREATE TYPE request_type AS ENUM (
  'time_off',        -- Request for time off (vacation, sick leave)
  'shift_swap',      -- Request to swap shifts with another employee
  'schedule_change', -- Request to modify shift times
  'shift_coverage'   -- Request for someone to cover a shift
);
```

### 3.6 request_status

Tracks approval workflow state for shift requests.

```sql
CREATE TYPE request_status AS ENUM (
  'pending',     -- Submitted, awaiting review
  'approved',    -- Approved by manager/admin
  'denied',      -- Rejected by manager/admin
  'cancelled',   -- Cancelled by requester before review
  'withdrawn'    -- Withdrawn by requester after approval
);
```

### 3.7 notification_type

Categorizes different notification purposes.

```sql
CREATE TYPE notification_type AS ENUM (
  'shift_assigned',     -- New shift assigned to employee
  'shift_updated',      -- Shift time or details changed
  'shift_cancelled',    -- Shift cancelled by admin
  'shift_reminder',     -- Upcoming shift reminder (e.g., 1 hour before)
  'request_approved',   -- Shift request approved
  'request_denied',     -- Shift request denied
  'request_pending',    -- New request needs admin review
  'checkin_reminder',   -- Reminder to check in (shift started)
  'checkout_reminder',  -- Reminder to check out (shift ending)
  'system_alert'        -- System-wide announcements
);
```

### 3.8 device_platform

Identifies device platform for push notifications.

```sql
CREATE TYPE device_platform AS ENUM (
  'ios',      -- Apple iOS device
  'android',  -- Android device
  'web'       -- Future web platform support
);
```

---

## 4. Core Tables

### 4.1 organizations

**Purpose:** Multi-tenant organization management. All data is scoped to an organization.

**Table Definition:**

```sql
CREATE TABLE organizations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL, -- URL-friendly identifier
  timezone TEXT NOT NULL DEFAULT 'UTC', -- IANA timezone (e.g., 'America/New_York')
  locale TEXT NOT NULL DEFAULT 'en', -- Default language/locale
  settings JSONB NOT NULL DEFAULT '{}'::jsonb, -- Organization-specific settings
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ, -- Soft delete
  
  CONSTRAINT organizations_name_check CHECK (LENGTH(name) >= 2),
  CONSTRAINT organizations_slug_check CHECK (slug ~ '^[a-z0-9-]+$')
);
```

**Columns:**

| Column | Type | Nullable | Default | Description |
|--------|------|----------|---------|-------------|
| id | UUID | NO | gen_random_uuid() | Primary key |
| name | TEXT | NO | - | Organization display name |
| slug | TEXT | NO | - | URL-safe unique identifier |
| timezone | TEXT | NO | 'UTC' | IANA timezone for date/time calculations |
| locale | TEXT | NO | 'en' | Default locale (en, es, fr, ru) |
| settings | JSONB | NO | {} | Configuration: geofence_required, overtime_threshold, etc. |
| created_at | TIMESTAMPTZ | NO | NOW() | Record creation timestamp |
| updated_at | TIMESTAMPTZ | NO | NOW() | Last update timestamp |
| deleted_at | TIMESTAMPTZ | YES | NULL | Soft delete timestamp |

**Settings JSONB Structure:**

```json
{
  "geofence_required": true,
  "geofence_radius_default": 100,
  "overtime_threshold_hours": 40,
  "break_auto_deduct": true,
  "allow_early_checkin_minutes": 15,
  "require_checkout": true,
  "business_hours": {
    "start": "08:00",
    "end": "22:00"
  }
}
```

**Indexes:**
- PRIMARY KEY on id
- UNIQUE index on slug
- Index on deleted_at (for filtering active organizations)

---

### 4.2 users

**Purpose:** User accounts for both employees and administrators. Links to Supabase auth.users.

**Table Definition:**

```sql
CREATE TABLE users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  email TEXT UNIQUE NOT NULL,
  full_name TEXT NOT NULL,
  phone TEXT,
  avatar_url TEXT,
  role user_role NOT NULL DEFAULT 'employee',
  employment_type employment_type NOT NULL DEFAULT 'full_time',
  hourly_rate DECIMAL(10, 2), -- Hourly wage for payroll calculations
  store_id UUID REFERENCES stores(id) ON DELETE SET NULL, -- Primary/home store
  hire_date DATE,
  birth_date DATE,
  address TEXT,
  emergency_contact_name TEXT,
  emergency_contact_phone TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE, -- Account enabled/disabled
  settings JSONB NOT NULL DEFAULT '{}'::jsonb, -- User preferences
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  
  CONSTRAINT users_email_check CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
  CONSTRAINT users_hourly_rate_check CHECK (hourly_rate >= 0),
  CONSTRAINT users_full_name_check CHECK (LENGTH(full_name) >= 2)
);
```

**Columns:**

| Column | Type | Nullable | Default | Description |
|--------|------|----------|---------|-------------|
| id | UUID | NO | - | Primary key, references auth.users |
| organization_id | UUID | NO | - | Organization membership |
| email | TEXT | NO | - | Email address (unique globally) |
| full_name | TEXT | NO | - | Display name |
| phone | TEXT | YES | NULL | Contact phone number |
| avatar_url | TEXT | YES | NULL | Profile picture URL (Supabase Storage) |
| role | user_role | NO | 'employee' | Access role |
| employment_type | employment_type | NO | 'full_time' | Employment classification |
| hourly_rate | DECIMAL(10,2) | YES | NULL | Wage rate for payroll |
| store_id | UUID | YES | NULL | Primary assigned store |
| hire_date | DATE | YES | NULL | Employment start date |
| birth_date | DATE | YES | NULL | Date of birth (for age verification) |
| address | TEXT | YES | NULL | Mailing address |
| emergency_contact_name | TEXT | YES | NULL | Emergency contact name |
| emergency_contact_phone | TEXT | YES | NULL | Emergency contact phone |
| is_active | BOOLEAN | NO | TRUE | Account enabled flag |
| settings | JSONB | NO | {} | User preferences (notifications, theme, etc.) |
| created_at | TIMESTAMPTZ | NO | NOW() | Account creation timestamp |
| updated_at | TIMESTAMPTZ | NO | NOW() | Last update timestamp |
| deleted_at | TIMESTAMPTZ | YES | NULL | Soft delete timestamp |

**Settings JSONB Structure:**

```json
{
  "notifications_enabled": true,
  "email_notifications": true,
  "push_notifications": true,
  "shift_reminder_minutes": 60,
  "preferred_language": "en",
  "theme": "light"
}
```

**Indexes:**
- PRIMARY KEY on id
- UNIQUE index on email
- Index on (organization_id, role)
- Index on (organization_id, is_active)
- Index on store_id

---

### 4.3 stores

**Purpose:** Physical work locations with geofencing capabilities.

**Table Definition:**

```sql
CREATE TABLE stores (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  name TEXT NOT NULL,
  code TEXT, -- Short store code (e.g., 'NYC-001')
  address TEXT NOT NULL,
  city TEXT NOT NULL,
  state TEXT,
  postal_code TEXT,
  country TEXT NOT NULL DEFAULT 'US',
  latitude DECIMAL(10, 8) NOT NULL,
  longitude DECIMAL(11, 8) NOT NULL,
  geofence_radius_meters INT NOT NULL DEFAULT 100,
  timezone TEXT NOT NULL DEFAULT 'UTC', -- Store-specific timezone
  phone TEXT,
  manager_id UUID REFERENCES users(id) ON DELETE SET NULL,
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
```

**Columns:**

| Column | Type | Nullable | Default | Description |
|--------|------|----------|---------|-------------|
| id | UUID | NO | gen_random_uuid() | Primary key |
| organization_id | UUID | NO | - | Parent organization |
| name | TEXT | NO | - | Store display name |
| code | TEXT | YES | NULL | Short identifier code |
| address | TEXT | NO | - | Street address |
| city | TEXT | NO | - | City name |
| state | TEXT | YES | NULL | State/province |
| postal_code | TEXT | YES | NULL | ZIP/postal code |
| country | TEXT | NO | 'US' | ISO country code |
| latitude | DECIMAL(10,8) | NO | - | GPS latitude |
| longitude | DECIMAL(11,8) | NO | - | GPS longitude |
| geofence_radius_meters | INT | NO | 100 | Geofence radius in meters |
| timezone | TEXT | NO | 'UTC' | IANA timezone |
| phone | TEXT | YES | NULL | Store contact phone |
| manager_id | UUID | YES | NULL | Assigned store manager |
| is_active | BOOLEAN | NO | TRUE | Store operational status |
| settings | JSONB | NO | {} | Store-specific configuration |
| created_at | TIMESTAMPTZ | NO | NOW() | Record creation timestamp |
| updated_at | TIMESTAMPTZ | NO | NOW() | Last update timestamp |
| deleted_at | TIMESTAMPTZ | YES | NULL | Soft delete timestamp |

**Indexes:**
- PRIMARY KEY on id
- Index on organization_id
- Index on (organization_id, is_active)
- Spatial index on (latitude, longitude) for geofence queries
- Index on manager_id

---

### 4.4 shift_templates

**Purpose:** Reusable shift definitions for scheduling.

**Table Definition:**

```sql
CREATE TABLE shift_templates (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  name TEXT NOT NULL, -- e.g., 'Morning Shift', 'Night Shift'
  description TEXT,
  default_start_time TIME NOT NULL, -- e.g., '09:00'
  default_end_time TIME NOT NULL,   -- e.g., '17:00'
  break_minutes INT NOT NULL DEFAULT 0,
  color_hex TEXT NOT NULL DEFAULT '#3B82F6', -- UI color coding
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT templates_name_check CHECK (LENGTH(name) >= 2),
  CONSTRAINT templates_break_check CHECK (break_minutes >= 0 AND break_minutes <= 480),
  CONSTRAINT templates_time_check CHECK (default_end_time > default_start_time),
  CONSTRAINT templates_color_check CHECK (color_hex ~ '^#[0-9A-Fa-f]{6}$')
);
```

**Columns:**

| Column | Type | Nullable | Default | Description |
|--------|------|----------|---------|-------------|
| id | UUID | NO | gen_random_uuid() | Primary key |
| organization_id | UUID | NO | - | Parent organization |
| name | TEXT | NO | - | Template name |
| description | TEXT | YES | NULL | Template description |
| default_start_time | TIME | NO | - | Standard start time |
| default_end_time | TIME | NO | - | Standard end time |
| break_minutes | INT | NO | 0 | Unpaid break duration |
| color_hex | TEXT | NO | '#3B82F6' | Color for UI display |
| is_active | BOOLEAN | NO | TRUE | Template enabled flag |
| created_at | TIMESTAMPTZ | NO | NOW() | Record creation timestamp |
| updated_at | TIMESTAMPTZ | NO | NOW() | Last update timestamp |

**Indexes:**
- PRIMARY KEY on id
- Index on (organization_id, is_active)

---

### 4.5 scheduled_shifts

**Purpose:** Actual shift assignments to employees for specific dates.

**Table Definition:**

```sql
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
  created_by UUID REFERENCES users(id) ON DELETE SET NULL, -- Admin who created shift
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  published_at TIMESTAMPTZ, -- When shift was published/notified to employee
  
  CONSTRAINT shifts_break_check CHECK (break_minutes >= 0),
  CONSTRAINT shifts_time_check CHECK (end_time > start_time),
  CONSTRAINT shifts_no_overlap UNIQUE (user_id, shift_date, start_time) -- Prevent double-booking
);
```

**Columns:**

| Column | Type | Nullable | Default | Description |
|--------|------|----------|---------|-------------|
| id | UUID | NO | gen_random_uuid() | Primary key |
| organization_id | UUID | NO | - | Parent organization |
| template_id | UUID | YES | NULL | Source template (if used) |
| user_id | UUID | NO | - | Assigned employee |
| store_id | UUID | NO | - | Work location |
| shift_date | DATE | NO | - | Date of shift |
| start_time | TIME | NO | - | Shift start time |
| end_time | TIME | NO | - | Shift end time |
| break_minutes | INT | NO | 0 | Unpaid break duration |
| status | shift_status | NO | 'scheduled' | Current shift status |
| notes | TEXT | YES | NULL | Additional instructions/notes |
| created_by | UUID | YES | NULL | Admin who created shift |
| created_at | TIMESTAMPTZ | NO | NOW() | Record creation timestamp |
| updated_at | TIMESTAMPTZ | NO | NOW() | Last update timestamp |
| published_at | TIMESTAMPTZ | YES | NULL | When employee was notified |

**Indexes:**
- PRIMARY KEY on id
- Index on (organization_id, shift_date)
- Index on (user_id, shift_date)
- Index on (store_id, shift_date)
- Index on (organization_id, status)
- Composite index on (user_id, shift_date, start_time) for conflict checks

---

### 4.6 shift_checkins

**Purpose:** Employee check-in and check-out records for attendance tracking.

**Table Definition:**

```sql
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
  checkin_device_info JSONB, -- Device details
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
  total_hours DECIMAL(5, 2), -- Auto-calculated on checkout
  break_minutes INT NOT NULL DEFAULT 0,
  status checkin_status NOT NULL DEFAULT 'checked_in',
  
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT checkins_total_hours_check CHECK (total_hours >= 0),
  CONSTRAINT checkins_break_check CHECK (break_minutes >= 0),
  CONSTRAINT checkins_checkout_after_checkin CHECK (checkout_time IS NULL OR checkout_time > checkin_time)
);
```

**Columns:**

| Column | Type | Nullable | Default | Description |
|--------|------|----------|---------|-------------|
| id | UUID | NO | gen_random_uuid() | Primary key |
| organization_id | UUID | NO | - | Parent organization |
| shift_id | UUID | NO | - | Associated scheduled shift |
| user_id | UUID | NO | - | Employee who checked in |
| store_id | UUID | NO | - | Work location |
| checkin_time | TIMESTAMPTZ | NO | - | Check-in timestamp |
| checkin_latitude | DECIMAL(10,8) | YES | NULL | Check-in GPS latitude |
| checkin_longitude | DECIMAL(11,8) | YES | NULL | Check-in GPS longitude |
| checkin_within_geofence | BOOLEAN | YES | NULL | Geofence validation result |
| checkin_device_info | JSONB | YES | NULL | Device metadata |
| checkin_ip_address | INET | YES | NULL | IP address at check-in |
| checkin_notes | TEXT | YES | NULL | Employee notes |
| checkout_time | TIMESTAMPTZ | YES | NULL | Check-out timestamp |
| checkout_latitude | DECIMAL(10,8) | YES | NULL | Check-out GPS latitude |
| checkout_longitude | DECIMAL(11,8) | YES | NULL | Check-out GPS longitude |
| checkout_within_geofence | BOOLEAN | YES | NULL | Geofence validation result |
| checkout_device_info | JSONB | YES | NULL | Device metadata |
| checkout_ip_address | INET | YES | NULL | IP address at check-out |
| checkout_notes | TEXT | YES | NULL | Employee notes |
| total_hours | DECIMAL(5,2) | YES | NULL | Total hours worked |
| break_minutes | INT | NO | 0 | Break duration |
| status | checkin_status | NO | 'checked_in' | Check-in status |
| created_at | TIMESTAMPTZ | NO | NOW() | Record creation timestamp |
| updated_at | TIMESTAMPTZ | NO | NOW() | Last update timestamp |

**Device Info JSONB Structure:**

```json
{
  "device_model": "iPhone 14 Pro",
  "os": "iOS",
  "os_version": "17.0",
  "app_version": "1.2.0",
  "user_agent": "ShiftTracker/1.2.0"
}
```

**Indexes:**
- PRIMARY KEY on id
- UNIQUE index on shift_id (one checkin per shift)
- Index on (organization_id, checkin_time)
- Index on (user_id, checkin_time)
- Index on (store_id, checkin_time)
- Index on status

---

### 4.7 shift_requests

**Purpose:** Employee requests for time off, shift swaps, or schedule changes.

**Table Definition:**

```sql
CREATE TABLE shift_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  requester_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  request_type request_type NOT NULL,
  
  -- Time range for request
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  
  -- Type-specific references
  target_shift_id UUID REFERENCES scheduled_shifts(id) ON DELETE SET NULL, -- For shift_swap/schedule_change
  swap_with_user_id UUID REFERENCES users(id) ON DELETE SET NULL, -- For shift_swap
  
  -- Request details
  reason TEXT,
  status request_status NOT NULL DEFAULT 'pending',
  
  -- Review information
  reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL, -- Admin/manager who reviewed
  reviewed_at TIMESTAMPTZ,
  review_notes TEXT,
  
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT requests_date_check CHECK (end_date >= start_date),
  CONSTRAINT requests_swap_user_check CHECK (
    request_type != 'shift_swap' OR swap_with_user_id IS NOT NULL
  )
);
```

**Columns:**

| Column | Type | Nullable | Default | Description |
|--------|------|----------|---------|-------------|
| id | UUID | NO | gen_random_uuid() | Primary key |
| organization_id | UUID | NO | - | Parent organization |
| requester_id | UUID | NO | - | Employee making request |
| request_type | request_type | NO | - | Type of request |
| start_date | DATE | NO | - | Request start date |
| end_date | DATE | NO | - | Request end date |
| target_shift_id | UUID | YES | NULL | Specific shift (if applicable) |
| swap_with_user_id | UUID | YES | NULL | Swap partner (for shift_swap) |
| reason | TEXT | YES | NULL | Request justification |
| status | request_status | NO | 'pending' | Approval status |
| reviewed_by | UUID | YES | NULL | Reviewer user ID |
| reviewed_at | TIMESTAMPTZ | YES | NULL | Review timestamp |
| review_notes | TEXT | YES | NULL | Admin's review comments |
| created_at | TIMESTAMPTZ | NO | NOW() | Request submission timestamp |
| updated_at | TIMESTAMPTZ | NO | NOW() | Last update timestamp |

**Indexes:**
- PRIMARY KEY on id
- Index on (organization_id, status)
- Index on (requester_id, status)
- Index on (organization_id, created_at)
- Index on reviewed_by

---

## 5. Supporting Tables

### 5.1 notifications

**Purpose:** In-app notification system for user alerts.

**Table Definition:**

```sql
CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  notification_type notification_type NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  related_entity_type TEXT, -- e.g., 'shift', 'request', 'user'
  related_entity_id UUID,   -- ID of related entity
  action_url TEXT,          -- Deep link URL
  data JSONB NOT NULL DEFAULT '{}'::jsonb, -- Additional metadata
  read_at TIMESTAMPTZ,      -- When user read notification
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMPTZ,   -- Auto-delete after this time
  
  CONSTRAINT notifications_title_check CHECK (LENGTH(title) > 0),
  CONSTRAINT notifications_body_check CHECK (LENGTH(body) > 0)
);
```

**Columns:**

| Column | Type | Nullable | Default | Description |
|--------|------|----------|---------|-------------|
| id | UUID | NO | gen_random_uuid() | Primary key |
| organization_id | UUID | NO | - | Parent organization |
| user_id | UUID | NO | - | Recipient user |
| notification_type | notification_type | NO | - | Notification category |
| title | TEXT | NO | - | Notification title |
| body | TEXT | NO | - | Notification message |
| related_entity_type | TEXT | YES | NULL | Related entity type |
| related_entity_id | UUID | YES | NULL | Related entity ID |
| action_url | TEXT | YES | NULL | Deep link for action |
| data | JSONB | NO | {} | Extra metadata |
| read_at | TIMESTAMPTZ | YES | NULL | Read timestamp |
| created_at | TIMESTAMPTZ | NO | NOW() | Creation timestamp |
| expires_at | TIMESTAMPTZ | YES | NULL | Expiration timestamp |

**Indexes:**
- PRIMARY KEY on id
- Index on (user_id, read_at, created_at DESC) for unread count
- Index on (organization_id, created_at)
- Index on expires_at (for cleanup job)

---

### 5.2 device_tokens

**Purpose:** Store FCM device tokens for push notifications.

**Table Definition:**

```sql
CREATE TABLE device_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token TEXT NOT NULL, -- FCM token
  platform device_platform NOT NULL,
  device_name TEXT,    -- e.g., 'John's iPhone'
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  last_used_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT device_tokens_unique UNIQUE (user_id, token)
);
```

**Columns:**

| Column | Type | Nullable | Default | Description |
|--------|------|----------|---------|-------------|
| id | UUID | NO | gen_random_uuid() | Primary key |
| user_id | UUID | NO | - | Token owner |
| token | TEXT | NO | - | FCM device token |
| platform | device_platform | NO | - | Device platform |
| device_name | TEXT | YES | NULL | User-friendly device name |
| is_active | BOOLEAN | NO | TRUE | Token validity flag |
| last_used_at | TIMESTAMPTZ | NO | NOW() | Last successful push |
| created_at | TIMESTAMPTZ | NO | NOW() | Token registration timestamp |
| updated_at | TIMESTAMPTZ | NO | NOW() | Last update timestamp |

**Indexes:**
- PRIMARY KEY on id
- UNIQUE index on (user_id, token)
- Index on (user_id, is_active)

---

### 5.3 audit_logs

**Purpose:** Track administrative actions for compliance and security.

**Table Definition:**

```sql
CREATE TABLE audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  action TEXT NOT NULL, -- e.g., 'shift.created', 'user.deleted'
  entity_type TEXT NOT NULL, -- e.g., 'scheduled_shifts', 'users'
  entity_id UUID,
  old_values JSONB,
  new_values JSONB,
  ip_address INET,
  user_agent TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT audit_logs_action_check CHECK (LENGTH(action) > 0)
);
```

**Columns:**

| Column | Type | Nullable | Default | Description |
|--------|------|----------|---------|-------------|
| id | UUID | NO | gen_random_uuid() | Primary key |
| organization_id | UUID | NO | - | Parent organization |
| user_id | UUID | YES | NULL | User who performed action |
| action | TEXT | NO | - | Action description |
| entity_type | TEXT | NO | - | Affected table/entity |
| entity_id | UUID | YES | NULL | Affected record ID |
| old_values | JSONB | YES | NULL | Previous state |
| new_values | JSONB | YES | NULL | New state |
| ip_address | INET | YES | NULL | Request IP |
| user_agent | TEXT | YES | NULL | Request user agent |
| created_at | TIMESTAMPTZ | NO | NOW() | Action timestamp |

**Indexes:**
- PRIMARY KEY on id
- Index on (organization_id, created_at DESC)
- Index on (user_id, created_at DESC)
- Index on (entity_type, entity_id)

---

## 6. Indexes

### 6.1 Performance Indexes

**Query Pattern: Fetch user's shifts for date range**

```sql
CREATE INDEX idx_scheduled_shifts_user_date 
  ON scheduled_shifts(user_id, shift_date DESC);
```

**Query Pattern: Fetch organization's shifts by status**

```sql
CREATE INDEX idx_scheduled_shifts_org_status 
  ON scheduled_shifts(organization_id, status, shift_date);
```

**Query Pattern: Find pending requests for approval dashboard**

```sql
CREATE INDEX idx_shift_requests_org_status_created 
  ON shift_requests(organization_id, status, created_at DESC);
```

**Query Pattern: Fetch store's shifts for scheduling UI**

```sql
CREATE INDEX idx_scheduled_shifts_store_date 
  ON scheduled_shifts(store_id, shift_date);
```

**Query Pattern: Geofence validation (spatial query)**

```sql
CREATE INDEX idx_stores_coordinates 
  ON stores USING GIST(ll_to_earth(latitude, longitude));
```

**Query Pattern: Unread notifications**

```sql
CREATE INDEX idx_notifications_user_unread 
  ON notifications(user_id, created_at DESC) 
  WHERE read_at IS NULL;
```

**Query Pattern: Recent check-ins for attendance dashboard**

```sql
CREATE INDEX idx_checkins_org_time 
  ON shift_checkins(organization_id, checkin_time DESC);
```

**Query Pattern: User timesheet query**

```sql
CREATE INDEX idx_checkins_user_time 
  ON shift_checkins(user_id, checkin_time DESC);
```

### 6.2 Unique Constraints Summary

| Table | Constraint | Purpose |
|-------|------------|---------|
| organizations | UNIQUE(slug) | URL-safe identifiers |
| users | UNIQUE(email) | Prevent duplicate accounts |
| scheduled_shifts | UNIQUE(user_id, shift_date, start_time) | Prevent double-booking |
| device_tokens | UNIQUE(user_id, token) | One token per device per user |

---

## 7. Database Views

### 7.1 timesheet_view

**Purpose:** Aggregated employee hours for payroll and reporting.

```sql
CREATE VIEW timesheet_view AS
SELECT 
  c.user_id,
  u.full_name,
  u.email,
  u.hourly_rate,
  u.employment_type,
  c.organization_id,
  o.name AS organization_name,
  DATE_TRUNC('week', c.checkin_time) AS week_start,
  DATE_TRUNC('month', c.checkin_time) AS month_start,
  COUNT(c.id) AS shift_count,
  SUM(c.total_hours) AS total_hours,
  SUM(c.total_hours) FILTER (WHERE EXTRACT(DOW FROM c.checkin_time) IN (0, 6)) AS weekend_hours,
  SUM(CASE 
    WHEN c.total_hours > 8 THEN c.total_hours - 8 
    ELSE 0 
  END) AS overtime_hours,
  SUM(c.total_hours * u.hourly_rate) AS gross_pay,
  MIN(c.checkin_time) AS period_start,
  MAX(c.checkout_time) AS period_end
FROM shift_checkins c
JOIN users u ON c.user_id = u.id
JOIN organizations o ON c.organization_id = o.id
WHERE c.status = 'checked_out'
  AND c.total_hours IS NOT NULL
GROUP BY 
  c.user_id, 
  u.full_name, 
  u.email, 
  u.hourly_rate,
  u.employment_type,
  c.organization_id,
  o.name,
  DATE_TRUNC('week', c.checkin_time),
  DATE_TRUNC('month', c.checkin_time);
```

**Usage:**
```sql
-- Get employee's monthly timesheet
SELECT * FROM timesheet_view 
WHERE user_id = 'user-uuid' 
  AND month_start = '2024-01-01'::date;

-- Get organization's weekly payroll
SELECT * FROM timesheet_view 
WHERE organization_id = 'org-uuid' 
  AND week_start = '2024-01-15'::date
ORDER BY total_hours DESC;
```

---

### 7.2 attendance_summary_view

**Purpose:** Daily attendance statistics for admins.

```sql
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
  ROUND(
    COUNT(DISTINCT c.id)::NUMERIC / NULLIF(COUNT(DISTINCT ss.id), 0) * 100, 
    2
  ) AS attendance_rate
FROM scheduled_shifts ss
LEFT JOIN shift_checkins c ON ss.id = c.shift_id
LEFT JOIN stores s ON ss.store_id = s.id
GROUP BY 
  ss.organization_id, 
  ss.store_id, 
  s.name, 
  ss.shift_date;
```

**Usage:**
```sql
-- Daily attendance for all stores
SELECT * FROM attendance_summary_view 
WHERE organization_id = 'org-uuid' 
  AND shift_date = CURRENT_DATE
ORDER BY store_name;
```

---

### 7.3 labor_cost_view

**Purpose:** Real-time labor cost tracking.

```sql
CREATE VIEW labor_cost_view AS
SELECT 
  c.organization_id,
  c.store_id,
  s.name AS store_name,
  DATE(c.checkin_time) AS work_date,
  COUNT(DISTINCT c.user_id) AS employee_count,
  SUM(c.total_hours) AS total_hours_worked,
  SUM(c.total_hours * u.hourly_rate) AS total_labor_cost,
  AVG(u.hourly_rate) AS average_hourly_rate
FROM shift_checkins c
JOIN users u ON c.user_id = u.id
JOIN stores s ON c.store_id = s.id
WHERE c.status = 'checked_out'
  AND c.total_hours IS NOT NULL
  AND u.hourly_rate IS NOT NULL
GROUP BY 
  c.organization_id,
  c.store_id,
  s.name,
  DATE(c.checkin_time);
```

**Usage:**
```sql
-- Weekly labor cost by store
SELECT * FROM labor_cost_view 
WHERE organization_id = 'org-uuid' 
  AND work_date >= CURRENT_DATE - INTERVAL '7 days'
ORDER BY total_labor_cost DESC;
```

---

## 8. Stored Procedures & Functions

### 8.1 assign_shift()

**Purpose:** Assign shift to employee with validation.

**Function Signature:**

```sql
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
  v_conflict_count INT;
BEGIN
  -- Check for overlapping shifts
  SELECT COUNT(*) INTO v_conflict_count
  FROM scheduled_shifts
  WHERE user_id = p_user_id
    AND shift_date = p_shift_date
    AND status NOT IN ('cancelled', 'no_show')
    AND (
      (p_start_time >= start_time AND p_start_time < end_time) OR
      (p_end_time > start_time AND p_end_time <= end_time) OR
      (p_start_time <= start_time AND p_end_time >= end_time)
    );
  
  IF v_conflict_count > 0 THEN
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
```

**Usage:**
```sql
SELECT assign_shift(
  'org-uuid',
  'user-uuid',
  'store-uuid',
  '2024-02-01'::date,
  '09:00'::time,
  '17:00'::time,
  NULL, -- no template
  30,   -- 30 min break
  'Opening shift'
);
```

---

### 8.2 calculate_shift_hours()

**Purpose:** Calculate total hours worked minus breaks.

**Function Signature:**

```sql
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
```

**Usage:**
```sql
SELECT calculate_shift_hours(
  '2024-01-15 09:00:00'::timestamptz,
  '2024-01-15 17:30:00'::timestamptz,
  30
); -- Returns 8.00
```

---

### 8.3 check_shift_conflicts()

**Purpose:** Validate no conflicting shifts exist for user.

**Function Signature:**

```sql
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
```

**Usage:**
```sql
SELECT check_shift_conflicts(
  'user-uuid',
  '2024-02-01'::date,
  '09:00'::time,
  '17:00'::time
); -- Returns true if conflict exists
```

---

### 8.4 generate_recurring_shifts()

**Purpose:** Create multiple shifts from template with recurrence pattern.

**Function Signature:**

```sql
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
```

**Usage:**
```sql
-- Generate Monday-Friday shifts for 2 weeks
SELECT * FROM generate_recurring_shifts(
  'org-uuid',
  'template-uuid',
  'user-uuid',
  'store-uuid',
  '2024-02-01'::date,
  '2024-02-14'::date,
  ARRAY[1, 2, 3, 4, 5], -- Mon-Fri
  'admin-uuid'
);
```

---

### 8.5 approve_shift_request()

**Purpose:** Process shift request approval with side effects.

**Function Signature:**

```sql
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
  
  -- Create notification
  INSERT INTO notifications (
    organization_id, user_id, notification_type,
    title, body, related_entity_type, related_entity_id
  ) VALUES (
    v_request.organization_id,
    v_request.requester_id,
    'request_approved',
    'Request Approved',
    'Your ' || v_request.request_type || ' request has been approved',
    'shift_requests',
    p_request_id
  );
  
  RETURN true;
END;
$$ LANGUAGE plpgsql;
```

**Usage:**
```sql
SELECT approve_shift_request(
  'request-uuid',
  'admin-uuid',
  'Approved due to sufficient coverage'
);
```

---

## 9. Database Triggers

### 9.1 Update Timestamps Trigger

**Purpose:** Automatically update `updated_at` timestamp on row changes.

```sql
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply to all tables with updated_at column
CREATE TRIGGER set_updated_at BEFORE UPDATE ON organizations
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON stores
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON shift_templates
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON scheduled_shifts
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON shift_checkins
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON shift_requests
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON device_tokens
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

---

### 9.2 Calculate Total Hours Trigger

**Purpose:** Automatically calculate total_hours on checkout.

```sql
CREATE OR REPLACE FUNCTION calculate_checkin_hours()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.checkout_time IS NOT NULL AND OLD.checkout_time IS NULL THEN
    NEW.total_hours := calculate_shift_hours(
      NEW.checkin_time,
      NEW.checkout_time,
      NEW.break_minutes
    );
    NEW.status := 'checked_out';
    
    -- Update scheduled shift status
    UPDATE scheduled_shifts
    SET status = 'completed'
    WHERE id = NEW.shift_id;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER calculate_hours BEFORE UPDATE ON shift_checkins
  FOR EACH ROW EXECUTE FUNCTION calculate_checkin_hours();
```

---

### 9.3 Shift Assignment Notification Trigger

**Purpose:** Send notification when shift is assigned.

```sql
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

CREATE TRIGGER notify_on_shift_creation AFTER INSERT ON scheduled_shifts
  FOR EACH ROW EXECUTE FUNCTION notify_shift_assigned();
```

---

### 9.4 Request Status Change Notification Trigger

**Purpose:** Notify employee when request status changes.

```sql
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

CREATE TRIGGER notify_on_request_review AFTER UPDATE ON shift_requests
  FOR EACH ROW EXECUTE FUNCTION notify_request_status_change();
```

---

### 9.5 Check-In Geofence Validation Trigger

**Purpose:** Validate check-in location is within geofence.

```sql
CREATE OR REPLACE FUNCTION validate_checkin_geofence()
RETURNS TRIGGER AS $$
DECLARE
  v_store RECORD;
  v_distance_meters NUMERIC;
BEGIN
  IF NEW.checkin_latitude IS NOT NULL AND NEW.checkin_longitude IS NOT NULL THEN
    -- Get store location
    SELECT * INTO v_store
    FROM stores
    WHERE id = NEW.store_id;
    
    -- Calculate distance using Haversine formula
    v_distance_meters := earth_distance(
      ll_to_earth(v_store.latitude, v_store.longitude),
      ll_to_earth(NEW.checkin_latitude, NEW.checkin_longitude)
    );
    
    NEW.checkin_within_geofence := v_distance_meters <= v_store.geofence_radius_meters;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER validate_geofence BEFORE INSERT ON shift_checkins
  FOR EACH ROW EXECUTE FUNCTION validate_checkin_geofence();
```

Note: Requires PostgreSQL `earthdistance` extension:
```sql
CREATE EXTENSION IF NOT EXISTS cube;
CREATE EXTENSION IF NOT EXISTS earthdistance;
```

---

## 10. Row Level Security Policies

### 10.1 Enable RLS on All Tables

```sql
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
```

---

### 10.2 Users Table Policies

```sql
-- Employees can view their own profile
CREATE POLICY "users_select_own" ON users
  FOR SELECT
  USING (auth.uid() = id);

-- Admins can view all users in their organization
CREATE POLICY "users_select_admin" ON users
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = users.organization_id
        AND u.role IN ('admin', 'manager')
    )
  );

-- Employees can update their own limited fields
CREATE POLICY "users_update_own" ON users
  FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (
    auth.uid() = id
    -- Prevent role escalation
    AND role = (SELECT role FROM users WHERE id = auth.uid())
  );

-- Admins can update all users in their organization
CREATE POLICY "users_update_admin" ON users
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = users.organization_id
        AND u.role = 'admin'
    )
  );

-- Only admins can insert/delete users
CREATE POLICY "users_insert_admin" ON users
  FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = organization_id
        AND u.role = 'admin'
    )
  );
```

---

### 10.3 Scheduled Shifts Policies

```sql
-- Employees can view their own shifts
CREATE POLICY "shifts_select_own" ON scheduled_shifts
  FOR SELECT
  USING (auth.uid() = user_id);

-- Admins/managers can view all shifts in their organization
CREATE POLICY "shifts_select_admin" ON scheduled_shifts
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = scheduled_shifts.organization_id
        AND u.role IN ('admin', 'manager')
    )
  );

-- Only admins/managers can create shifts
CREATE POLICY "shifts_insert_admin" ON scheduled_shifts
  FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = organization_id
        AND u.role IN ('admin', 'manager')
    )
  );

-- Only admins/managers can update shifts
CREATE POLICY "shifts_update_admin" ON scheduled_shifts
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = scheduled_shifts.organization_id
        AND u.role IN ('admin', 'manager')
    )
  );

-- Only admins can delete shifts
CREATE POLICY "shifts_delete_admin" ON scheduled_shifts
  FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = scheduled_shifts.organization_id
        AND u.role = 'admin'
    )
  );
```

---

### 10.4 Shift Check-ins Policies

```sql
-- Employees can view their own check-ins
CREATE POLICY "checkins_select_own" ON shift_checkins
  FOR SELECT
  USING (auth.uid() = user_id);

-- Admins can view all check-ins in their organization
CREATE POLICY "checkins_select_admin" ON shift_checkins
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = shift_checkins.organization_id
        AND u.role IN ('admin', 'manager')
    )
  );

-- Employees can create their own check-ins
CREATE POLICY "checkins_insert_own" ON shift_checkins
  FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Employees can update their own check-ins (for checkout)
CREATE POLICY "checkins_update_own" ON shift_checkins
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Admins can update any check-in in their organization
CREATE POLICY "checkins_update_admin" ON shift_checkins
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = shift_checkins.organization_id
        AND u.role IN ('admin', 'manager')
    )
  );
```

---

### 10.5 Shift Requests Policies

```sql
-- Employees can view their own requests
CREATE POLICY "requests_select_own" ON shift_requests
  FOR SELECT
  USING (auth.uid() = requester_id);

-- Admins can view all requests in their organization
CREATE POLICY "requests_select_admin" ON shift_requests
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = shift_requests.organization_id
        AND u.role IN ('admin', 'manager')
    )
  );

-- Employees can create their own requests
CREATE POLICY "requests_insert_own" ON shift_requests
  FOR INSERT
  WITH CHECK (auth.uid() = requester_id);

-- Employees can update their own pending requests
CREATE POLICY "requests_update_own" ON shift_requests
  FOR UPDATE
  USING (
    auth.uid() = requester_id 
    AND status = 'pending'
  )
  WITH CHECK (
    auth.uid() = requester_id
    AND status IN ('pending', 'cancelled')
  );

-- Admins can update any request for approval
CREATE POLICY "requests_update_admin" ON shift_requests
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = auth.uid()
        AND u.organization_id = shift_requests.organization_id
        AND u.role IN ('admin', 'manager')
    )
  );
```

---

### 10.6 Notifications Policies

```sql
-- Users can only view their own notifications
CREATE POLICY "notifications_select_own" ON notifications
  FOR SELECT
  USING (auth.uid() = user_id);

-- Users can update (mark as read) their own notifications
CREATE POLICY "notifications_update_own" ON notifications
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- System can insert notifications (via service role)
-- No user-facing INSERT policy needed
```

---

## 11. Data Integrity Rules

### 11.1 Referential Integrity

All foreign key relationships enforce referential integrity with appropriate cascade rules:

| Child Table | Parent Reference | On Delete Action | Rationale |
|-------------|-----------------|------------------|-----------|
| users → organizations | organization_id | RESTRICT | Prevent org deletion with users |
| users → stores | store_id | SET NULL | Allow store deletion, preserve user |
| scheduled_shifts → users | user_id | RESTRICT | Preserve shift history |
| scheduled_shifts → stores | store_id | RESTRICT | Preserve location history |
| shift_checkins → scheduled_shifts | shift_id | CASCADE | Delete checkins with shift |
| shift_checkins → users | user_id | RESTRICT | Preserve attendance records |
| shift_requests → users (requester) | requester_id | CASCADE | Remove requests with user |
| notifications → users | user_id | CASCADE | Remove notifications with user |
| device_tokens → users | user_id | CASCADE | Remove tokens with user |

---

### 11.2 Check Constraints

**Time Validation:**
- `scheduled_shifts.end_time > start_time`
- `shift_checkins.checkout_time > checkin_time`
- `shift_requests.end_date >= start_date`

**Numeric Ranges:**
- `users.hourly_rate >= 0`
- `stores.geofence_radius_meters BETWEEN 10 AND 1000`
- `shift_templates.break_minutes >= 0 AND <= 480`
- `shift_checkins.total_hours >= 0`

**String Formats:**
- `users.email` matches email regex
- `stores.latitude BETWEEN -90 AND 90`
- `stores.longitude BETWEEN -180 AND 180`
- `shift_templates.color_hex` matches hex color pattern

---

### 11.3 Business Rules Validation

**Shift Overlap Prevention:**
```sql
-- Enforced by UNIQUE constraint and check_shift_conflicts() function
CONSTRAINT shifts_no_overlap UNIQUE (user_id, shift_date, start_time)
```

**Role-Based Actions:**
- Enforced via RLS policies
- Admins can perform all actions
- Managers can manage schedules for their stores
- Employees can only manage their own data

**Geofence Validation:**
- Calculated via trigger on check-in
- Stored in `checkin_within_geofence` boolean
- Not blocking (allows manual override by admin)

---

## 12. Migration Strategy

### 12.1 Migration File Organization

```
supabase/
  migrations/
    00000000000000_initial_schema.sql       # Enums, extensions
    00000000000001_create_organizations.sql # Organizations table
    00000000000002_create_users.sql         # Users table
    00000000000003_create_stores.sql        # Stores table
    00000000000004_create_templates.sql     # Shift templates
    00000000000005_create_shifts.sql        # Scheduled shifts
    00000000000006_create_checkins.sql      # Shift checkins
    00000000000007_create_requests.sql      # Shift requests
    00000000000008_create_notifications.sql # Notifications
    00000000000009_create_support_tables.sql # Device tokens, audit logs
    00000000000010_create_indexes.sql       # Performance indexes
    00000000000011_create_views.sql         # Database views
    00000000000012_create_functions.sql     # Stored procedures
    00000000000013_create_triggers.sql      # Database triggers
    00000000000014_create_rls_policies.sql  # Row level security
    00000000000015_seed_data.sql            # Sample/test data
```

### 12.2 Migration Best Practices

1. **Atomicity**: Each migration file is a single transaction
2. **Idempotency**: Use `IF NOT EXISTS` and `IF EXISTS` clauses
3. **Rollback Scripts**: Provide corresponding down migrations
4. **Data Preservation**: Never drop columns with data; deprecate first
5. **Testing**: Test migrations on staging before production
6. **Versioning**: Use Supabase CLI timestamp-based naming

### 12.3 Sample Migration Template

```sql
-- Migration: Create scheduled_shifts table
-- Created: 2024-01-15
-- Description: Core table for shift assignments

BEGIN;

-- Create table
CREATE TABLE IF NOT EXISTS scheduled_shifts (
  -- ... table definition ...
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_scheduled_shifts_user_date 
  ON scheduled_shifts(user_id, shift_date DESC);

-- Enable RLS
ALTER TABLE scheduled_shifts ENABLE ROW LEVEL SECURITY;

-- Create policies
CREATE POLICY IF NOT EXISTS "shifts_select_own" 
  ON scheduled_shifts FOR SELECT
  USING (auth.uid() = user_id);

COMMIT;
```

---

## 13. Performance Considerations

### 13.1 Query Optimization Strategies

**1. Index Coverage for Common Queries**

| Query Pattern | Optimized Index |
|--------------|-----------------|
| Fetch user's upcoming shifts | `(user_id, shift_date DESC)` |
| Admin dashboard (all today's shifts) | `(organization_id, shift_date, status)` |
| Store schedule view | `(store_id, shift_date)` |
| Pending requests for approval | `(organization_id, status, created_at DESC)` |
| Unread notifications | `(user_id, created_at DESC) WHERE read_at IS NULL` |

**2. Denormalization Considerations**

- `scheduled_shifts` duplicates template data (start_time, end_time) for query performance
- `shift_checkins.total_hours` calculated and stored rather than computed on every query
- Views pre-aggregate common reporting queries

**3. Partitioning Strategy (Future)**

For organizations with > 1M shifts:
```sql
-- Partition by organization_id for multi-tenant isolation
CREATE TABLE scheduled_shifts_partitioned (
  -- ... columns ...
) PARTITION BY LIST (organization_id);
```

**4. Connection Pooling**

- Supabase provides built-in connection pooling (pgBouncer)
- Configure pool size based on concurrent users:
  - Small org (< 100 users): 10-20 connections
  - Medium org (100-1000 users): 20-50 connections
  - Large org (> 1000 users): 50-100 connections

---

### 13.2 Caching Strategy

**Application-Level Caching:**

| Data Type | Cache Duration | Invalidation Strategy |
|-----------|---------------|----------------------|
| User profile | 1 hour | On user update |
| Organization settings | 5 minutes | On settings change |
| Store list | 15 minutes | On store CRUD |
| Today's shifts | 5 minutes | On shift changes, realtime updates |
| Shift templates | 1 hour | On template CRUD |
| Past checkins | 24 hours | Immutable after checkout |

**Database-Level:**
- PostgreSQL query cache (automatic)
- Materialized views for heavy reports (refresh daily)

---

### 13.3 Monitoring & Maintenance

**Key Metrics to Monitor:**

1. **Query Performance**
   - Slow query log (> 1 second)
   - Index usage statistics
   - Table bloat

2. **Database Size**
   - Total database size
   - Table sizes (watch shift_checkins, audit_logs growth)
   - Index sizes

3. **Connection Usage**
   - Active connections
   - Idle connections
   - Connection wait time

**Maintenance Tasks:**

```sql
-- Weekly: Update table statistics
ANALYZE scheduled_shifts, shift_checkins, users;

-- Monthly: Vacuum to reclaim space
VACUUM ANALYZE;

-- Quarterly: Reindex for performance
REINDEX TABLE scheduled_shifts;

-- Yearly: Archive old data
-- Move shift_checkins older than 2 years to archive table
INSERT INTO shift_checkins_archive 
  SELECT * FROM shift_checkins 
  WHERE checkin_time < NOW() - INTERVAL '2 years';
  
DELETE FROM shift_checkins 
  WHERE checkin_time < NOW() - INTERVAL '2 years';
```

---

### 13.4 Estimated Table Sizes

**Assumptions:**
- 500 employees
- 250 working days/year
- Average 1 shift/day per employee
- 2 years of history

| Table | Rows/Year | Row Size | Annual Size | 2-Year Size |
|-------|-----------|----------|-------------|-------------|
| users | 500 | 1 KB | 500 KB | 500 KB |
| scheduled_shifts | 125,000 | 500 B | 60 MB | 120 MB |
| shift_checkins | 125,000 | 1 KB | 120 MB | 240 MB |
| shift_requests | 5,000 | 500 B | 2.5 MB | 5 MB |
| notifications | 250,000 | 300 B | 75 MB | 150 MB |
| audit_logs | 500,000 | 1 KB | 500 MB | 1 GB |
| **Total** | - | - | **~760 MB** | **~1.5 GB** |

**Conclusion:** Database size is manageable. Archive strategy needed after 3-5 years.

---

## Appendices

### A. SQL Setup Script

Complete setup script for initial database creation:

```sql
-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "cube";
CREATE EXTENSION IF NOT EXISTS "earthdistance";

-- Create enums
CREATE TYPE user_role AS ENUM ('employee', 'manager', 'admin');
CREATE TYPE employment_type AS ENUM ('full_time', 'part_time', 'contractor', 'temporary');
CREATE TYPE shift_status AS ENUM ('scheduled', 'in_progress', 'completed', 'cancelled', 'no_show', 'missed');
CREATE TYPE checkin_status AS ENUM ('checked_in', 'checked_out', 'incomplete');
CREATE TYPE request_type AS ENUM ('time_off', 'shift_swap', 'schedule_change', 'shift_coverage');
CREATE TYPE request_status AS ENUM ('pending', 'approved', 'denied', 'cancelled', 'withdrawn');
CREATE TYPE notification_type AS ENUM (
  'shift_assigned', 'shift_updated', 'shift_cancelled', 'shift_reminder',
  'request_approved', 'request_denied', 'request_pending',
  'checkin_reminder', 'checkout_reminder', 'system_alert'
);
CREATE TYPE device_platform AS ENUM ('ios', 'android', 'web');

-- Create tables (see sections 4 and 5 for table definitions)
-- Create indexes (see section 6)
-- Create views (see section 7)
-- Create functions (see section 8)
-- Create triggers (see section 9)
-- Create RLS policies (see section 10)
```

### B. Sample Data Seed

```sql
-- Sample organization
INSERT INTO organizations (id, name, slug, timezone) VALUES
  ('550e8400-e29b-41d4-a716-446655440000', 'Demo Company', 'demo-company', 'America/New_York');

-- Sample admin user
INSERT INTO users (id, organization_id, email, full_name, role) VALUES
  (auth.uid(), '550e8400-e29b-41d4-a716-446655440000', 'admin@demo.com', 'Admin User', 'admin');

-- Sample store
INSERT INTO stores (organization_id, name, address, city, country, latitude, longitude) VALUES
  ('550e8400-e29b-41d4-a716-446655440000', 'Main Street Store', '123 Main St', 'New York', 'US', 40.7128, -74.0060);
```

### C. Common Query Examples

**Get employee's schedule for next week:**
```sql
SELECT 
  ss.*,
  s.name AS store_name,
  st.name AS shift_template_name
FROM scheduled_shifts ss
LEFT JOIN stores s ON ss.store_id = s.id
LEFT JOIN shift_templates st ON ss.template_id = st.id
WHERE ss.user_id = $1
  AND ss.shift_date BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '7 days'
ORDER BY ss.shift_date, ss.start_time;
```

**Get today's attendance for admin dashboard:**
```sql
SELECT 
  u.full_name,
  u.email,
  s.name AS store_name,
  ss.start_time,
  ss.end_time,
  ss.status AS shift_status,
  c.checkin_time,
  c.checkout_time,
  c.checkin_within_geofence
FROM scheduled_shifts ss
JOIN users u ON ss.user_id = u.id
JOIN stores s ON ss.store_id = s.id
LEFT JOIN shift_checkins c ON ss.id = c.shift_id
WHERE ss.organization_id = $1
  AND ss.shift_date = CURRENT_DATE
ORDER BY ss.start_time;
```

**Get pending requests for approval:**
```sql
SELECT 
  sr.*,
  u.full_name AS requester_name,
  u.email AS requester_email,
  ss.shift_date,
  ss.start_time,
  ss.end_time
FROM shift_requests sr
JOIN users u ON sr.requester_id = u.id
LEFT JOIN scheduled_shifts ss ON sr.target_shift_id = ss.id
WHERE sr.organization_id = $1
  AND sr.status = 'pending'
ORDER BY sr.created_at DESC;
```

---

## Document Status

**Completeness Checklist:**

- [x] All core tables defined with columns, types, and constraints
- [x] All enumeration types specified with values and business rules
- [x] Foreign key relationships documented with cascade rules
- [x] Indexes identified for common query patterns
- [x] Database views specified for reporting requirements
- [x] Stored procedures/functions defined with signatures and usage
- [x] Triggers documented with purposes and implementations
- [x] Row Level Security policies specified for all tables
- [x] Data integrity rules enumerated
- [x] Migration strategy outlined
- [x] Performance considerations documented
- [x] ERD diagram provided
- [x] Sample queries included

**Open Questions:** None - All design decisions finalized.

**Assumptions:**
1. Primary language is Russian (ru), with support for English (en), Spanish (es), French (fr) planned
2. Geofence radius default is 100 meters (configurable per store)
3. Check-in/out geofence validation is informational, not blocking
4. Hourly rates stored in organization's default currency
5. All timestamps stored in UTC, converted to local timezone in application layer
6. Soft deletes preferred over hard deletes for audit trail
7. Maximum shift duration is 24 hours (no multi-day shifts)
8. Break time is unpaid and deducted from total hours

**Next Steps:**
1. Review and approve schema specification
2. Generate migration files from this specification
3. Set up Supabase project and apply migrations
4. Implement backend Edge Functions for complex operations
5. Begin Flutter application data layer implementation

---

**Document Prepared By:** Development Team  
**Last Updated:** 2024  
**Version:** 1.0 - Ready for Implementation  
**Status:** ✅ Complete - No unresolved TBD items

