# ShiftTracker Database ERD

## Entity Relationship Diagram

```mermaid
erDiagram
    organizations ||--o{ stores : "has many"
    organizations ||--o{ users : "has many"
    organizations ||--o{ shift_templates : "has many"
    organizations ||--o{ scheduled_shifts : "scopes"
    organizations ||--o{ shift_checkins : "scopes"
    organizations ||--o{ shift_requests : "scopes"
    organizations ||--o{ notifications : "scopes"
    organizations ||--o{ audit_logs : "scopes"
    
    stores ||--o{ users : "employs"
    stores ||--o{ scheduled_shifts : "hosts"
    stores ||--o{ shift_checkins : "location"
    stores }o--|| users : "managed by"
    
    users ||--o{ scheduled_shifts : "assigned to"
    users ||--o{ shift_checkins : "performs"
    users ||--o{ shift_requests : "submits"
    users ||--o{ notifications : "receives"
    users ||--o{ device_tokens : "owns"
    users ||--o{ audit_logs : "performs"
    users }o--o{ shift_requests : "swaps with"
    users }o--o{ shift_requests : "reviews"
    users }o--o{ scheduled_shifts : "creates"
    
    shift_templates ||--o{ scheduled_shifts : "generates"
    
    scheduled_shifts ||--|| shift_checkins : "has one"
    scheduled_shifts ||--o{ shift_requests : "targeted by"
    
    organizations {
        uuid id PK
        text name
        text slug UK
        text timezone
        text locale
        jsonb settings
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at
    }
    
    users {
        uuid id PK,FK
        uuid organization_id FK
        text email UK
        text full_name
        text phone
        text avatar_url
        user_role role
        employment_type employment_type
        decimal hourly_rate
        uuid store_id FK
        date hire_date
        date birth_date
        text address
        text emergency_contact_name
        text emergency_contact_phone
        boolean is_active
        jsonb settings
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at
    }
    
    stores {
        uuid id PK
        uuid organization_id FK
        text name
        text code
        text address
        text city
        text state
        text postal_code
        text country
        decimal latitude
        decimal longitude
        int geofence_radius_meters
        text timezone
        text phone
        uuid manager_id FK
        boolean is_active
        jsonb settings
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at
    }
    
    shift_templates {
        uuid id PK
        uuid organization_id FK
        text name
        text description
        time default_start_time
        time default_end_time
        int break_minutes
        text color_hex
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    
    scheduled_shifts {
        uuid id PK
        uuid organization_id FK
        uuid template_id FK
        uuid user_id FK
        uuid store_id FK
        date shift_date
        time start_time
        time end_time
        int break_minutes
        shift_status status
        text notes
        uuid created_by FK
        timestamptz created_at
        timestamptz updated_at
        timestamptz published_at
    }
    
    shift_checkins {
        uuid id PK
        uuid organization_id FK
        uuid shift_id FK,UK
        uuid user_id FK
        uuid store_id FK
        timestamptz checkin_time
        decimal checkin_latitude
        decimal checkin_longitude
        boolean checkin_within_geofence
        jsonb checkin_device_info
        inet checkin_ip_address
        text checkin_notes
        timestamptz checkout_time
        decimal checkout_latitude
        decimal checkout_longitude
        boolean checkout_within_geofence
        jsonb checkout_device_info
        inet checkout_ip_address
        text checkout_notes
        decimal total_hours
        int break_minutes
        checkin_status status
        timestamptz created_at
        timestamptz updated_at
    }
    
    shift_requests {
        uuid id PK
        uuid organization_id FK
        uuid requester_id FK
        request_type request_type
        date start_date
        date end_date
        uuid target_shift_id FK
        uuid swap_with_user_id FK
        text reason
        request_status status
        uuid reviewed_by FK
        timestamptz reviewed_at
        text review_notes
        timestamptz created_at
        timestamptz updated_at
    }
    
    notifications {
        uuid id PK
        uuid organization_id FK
        uuid user_id FK
        notification_type notification_type
        text title
        text body
        text related_entity_type
        uuid related_entity_id
        text action_url
        jsonb data
        timestamptz read_at
        timestamptz created_at
        timestamptz expires_at
    }
    
    device_tokens {
        uuid id PK
        uuid user_id FK
        text token
        device_platform platform
        text device_name
        boolean is_active
        timestamptz last_used_at
        timestamptz created_at
        timestamptz updated_at
    }
    
    audit_logs {
        uuid id PK
        uuid organization_id FK
        uuid user_id FK
        text action
        text entity_type
        uuid entity_id
        jsonb old_values
        jsonb new_values
        inet ip_address
        text user_agent
        timestamptz created_at
    }
```

## Detailed Relationship Descriptions

### 1. Organization Relationships

| Relationship | Cardinality | Description |
|--------------|-------------|-------------|
| organizations → stores | 1:N | One organization has many physical store locations |
| organizations → users | 1:N | One organization has many employee and admin users |
| organizations → shift_templates | 1:N | One organization defines many reusable shift templates |
| organizations → scheduled_shifts | 1:N | All shifts are scoped to one organization |
| organizations → shift_checkins | 1:N | All check-ins are scoped to one organization |
| organizations → shift_requests | 1:N | All requests are scoped to one organization |
| organizations → notifications | 1:N | All notifications are organization-scoped |

### 2. Store Relationships

| Relationship | Cardinality | Description |
|--------------|-------------|-------------|
| stores → users (home store) | 1:N | Store has many employees assigned as primary location |
| stores → users (manager) | N:1 | Store has one manager (user with manager/admin role) |
| stores → scheduled_shifts | 1:N | Store hosts many scheduled shifts |
| stores → shift_checkins | 1:N | Check-ins occur at one store location |

### 3. User Relationships

| Relationship | Cardinality | Description |
|--------------|-------------|-------------|
| users → scheduled_shifts (assigned) | 1:N | User is assigned to many shifts |
| users → scheduled_shifts (created_by) | 1:N | Admin user creates many shifts for others |
| users → shift_checkins | 1:N | User performs many check-ins/check-outs |
| users → shift_requests (requester) | 1:N | User submits many requests |
| users → shift_requests (swap_with) | 1:N | User can be target of swap requests |
| users → shift_requests (reviewer) | 1:N | Admin/manager reviews many requests |
| users → notifications | 1:N | User receives many notifications |
| users → device_tokens | 1:N | User can have multiple devices registered |
| users → audit_logs | 1:N | User actions are logged |

### 4. Shift Template Relationships

| Relationship | Cardinality | Description |
|--------------|-------------|-------------|
| shift_templates → scheduled_shifts | 1:N | Template is used to generate many shift instances |

### 5. Scheduled Shift Relationships

| Relationship | Cardinality | Description |
|--------------|-------------|-------------|
| scheduled_shifts → shift_checkins | 1:1 | Each scheduled shift can have one check-in record |
| scheduled_shifts → shift_requests | 1:N | Shift can be referenced by multiple requests (e.g., coverage) |

## Cascade Rules Summary

| Parent | Child | On Delete | Rationale |
|--------|-------|-----------|-----------|
| organizations | stores | RESTRICT | Cannot delete org with active stores |
| organizations | users | RESTRICT | Cannot delete org with active users |
| organizations | All other org-scoped tables | RESTRICT | Preserve data integrity |
| stores | users (store_id) | SET NULL | Allow store deletion, preserve user account |
| stores | scheduled_shifts | RESTRICT | Preserve shift location history |
| users | scheduled_shifts | RESTRICT | Preserve shift assignment history |
| users | shift_checkins | RESTRICT | Preserve attendance records |
| users | shift_requests | CASCADE | Remove user's requests on account deletion |
| users | notifications | CASCADE | Remove user's notifications on account deletion |
| users | device_tokens | CASCADE | Remove user's device tokens on account deletion |
| shift_templates | scheduled_shifts | SET NULL | Allow template deletion, preserve shift data |
| scheduled_shifts | shift_checkins | CASCADE | Remove check-in when shift is deleted |
| scheduled_shifts | shift_requests (target) | SET NULL | Preserve request history |

## Key Indexes

### Primary Indexes (Performance Critical)

1. **Shift Scheduling Queries**
   - `idx_scheduled_shifts_user_date` on `(user_id, shift_date DESC)`
   - `idx_scheduled_shifts_store_date` on `(store_id, shift_date)`
   - `idx_scheduled_shifts_org_status` on `(organization_id, status, shift_date)`

2. **Attendance Queries**
   - `idx_checkins_user_time` on `(user_id, checkin_time DESC)`
   - `idx_checkins_org_time` on `(organization_id, checkin_time DESC)`

3. **Request Management**
   - `idx_shift_requests_org_status_created` on `(organization_id, status, created_at DESC)`

4. **Notifications**
   - `idx_notifications_user_unread` on `(user_id, created_at DESC) WHERE read_at IS NULL`

5. **Geofence Validation**
   - `idx_stores_coordinates` (GIST) on `ll_to_earth(latitude, longitude)`

## Data Flow Examples

### Check-In Flow

```
1. Employee opens app and taps "Check In"
2. App gets GPS coordinates
3. INSERT into shift_checkins with:
   - shift_id (from scheduled_shifts)
   - user_id (current user)
   - store_id (from scheduled shift)
   - checkin_time (NOW())
   - checkin_latitude, checkin_longitude
4. TRIGGER validates geofence and sets checkin_within_geofence
5. TRIGGER updates scheduled_shifts.status to 'in_progress'
6. App displays "Checked In Successfully"
```

### Shift Assignment Flow

```
1. Admin creates shift in scheduling UI
2. CALL assign_shift() function with parameters
3. Function checks for conflicts in scheduled_shifts
4. If no conflicts:
   - INSERT into scheduled_shifts
   - TRIGGER creates notification for employee
   - RETURN shift_id
5. Admin sees shift appear on calendar
6. Employee receives push notification
```

### Request Approval Flow

```
1. Employee submits time_off request
2. INSERT into shift_requests with status='pending'
3. TRIGGER creates notification for admin
4. Admin reviews and clicks "Approve"
5. CALL approve_shift_request() function
6. Function:
   - UPDATES shift_requests.status to 'approved'
   - UPDATES affected scheduled_shifts.status to 'cancelled'
   - INSERTS notification for employee
7. Employee receives approval notification
```

## View Relationships

### timesheet_view

**Joins:**
- shift_checkins → users (employee info)
- shift_checkins → organizations (org context)

**Aggregations:**
- Groups by user, week, and month
- Sums hours by various categories
- Calculates gross pay

### attendance_summary_view

**Joins:**
- scheduled_shifts → shift_checkins (LEFT JOIN for no-shows)
- scheduled_shifts → stores (location info)

**Aggregations:**
- Groups by organization, store, and date
- Counts various attendance statuses
- Calculates attendance rate

### labor_cost_view

**Joins:**
- shift_checkins → users (hourly rates)
- shift_checkins → stores (location context)

**Aggregations:**
- Groups by organization, store, and date
- Sums labor costs
- Calculates averages

---

**Diagram Tools:**

This ERD can be rendered using:
- Mermaid Live Editor: https://mermaid.live/
- GitHub Markdown (native Mermaid support)
- VS Code with Mermaid extension
- Draw.io (import as Mermaid)
- dbdiagram.io (convert to DBML)

**Export Formats:**
- SVG (vector graphics)
- PNG (raster image)
- PDF (documentation)

