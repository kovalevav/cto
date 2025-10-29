# Row Level Security (RLS) Policies

## Document Information

- **Version:** 1.0
- **Last Updated:** 2024
- **Status:** Production Ready
- **Database:** PostgreSQL 15+ (Supabase)

---

## Table of Contents

1. [Overview](#overview)
2. [Security Model](#security-model)
3. [Policy Matrix](#policy-matrix)
4. [Detailed Policy Descriptions](#detailed-policy-descriptions)
5. [Testing and Verification](#testing-and-verification)
6. [Common Access Patterns](#common-access-patterns)
7. [Troubleshooting](#troubleshooting)
8. [Future Changes and Maintenance](#future-changes-and-maintenance)

---

## 1. Overview

### 1.1 Purpose

Row Level Security (RLS) is PostgreSQL's built-in feature that allows fine-grained control over which rows users can access in database tables. This document describes the RLS policies implemented for the ShiftTracker application to enforce multi-tenant security and role-based access control.

### 1.2 Key Principles

1. **Multi-Tenancy**: All data is organization-scoped. Users can only access data within their organization.
2. **Role-Based Access Control (RBAC)**: Three roles with different permissions:
   - **Employee**: Can view and manage only their own data
   - **Manager**: Can view and manage data for their assigned store(s)
   - **Admin**: Can view and manage all data within their organization
3. **Defense in Depth**: RLS policies act as the last line of defense, complementing application-level security
4. **Principle of Least Privilege**: Users are granted minimum necessary access

### 1.3 Authentication Context

RLS policies use Supabase's authentication system:
- `auth.uid()`: Returns the UUID of the currently authenticated user
- User metadata stored in `users` table includes: `organization_id`, `role`, `store_id`
- Helper functions provide convenient access to user context

---

## 2. Security Model

### 2.1 User Roles

| Role | Description | Access Scope |
|------|-------------|--------------|
| **employee** | Standard workforce member | Own records only (shifts, check-ins, requests) |
| **manager** | Store-level supervisor | All records for their assigned store(s) |
| **admin** | Organization administrator | All records within their organization |

### 2.2 Organization Isolation

**Critical**: Users in one organization can **never** access data from another organization, regardless of role. This is enforced at the database level through RLS policies.

```
Organization A          Organization B
├── Admin              ├── Admin
├── Manager            └── Employee
│   └── Store 1                ↓
└── Employee         [Cannot access Organization A data]
```

### 2.3 Store-Level Restrictions

Managers are restricted to data for stores they manage:
- Determined by `users.store_id` (their assigned/home store)
- Can only view/modify shifts, check-ins for their store
- Cannot access data from other stores in the same organization

Admins bypass store restrictions and can access all stores in their organization.

---

## 3. Policy Matrix

### 3.1 Summary Table

| Table | Employee SELECT | Employee INSERT | Employee UPDATE | Employee DELETE | Manager SELECT | Manager INSERT | Manager UPDATE | Manager DELETE | Admin SELECT | Admin INSERT | Admin UPDATE | Admin DELETE |
|-------|----------------|----------------|----------------|----------------|----------------|----------------|----------------|----------------|--------------|--------------|--------------|--------------|
| **organizations** | Own org | ❌ | ❌ | ❌ | Own org | ❌ | Own org | ❌ | Own org | ❌ | Own org | ❌ |
| **users** | Self | ❌ | Self (limited) | ❌ | All in org | ❌ | All in org | ❌ | All in org | ✅ | All in org | ✅ |
| **stores** | All in org | ❌ | ❌ | ❌ | All in org | ❌ | ❌ | ❌ | All in org | ✅ | All in org | ✅ |
| **shift_templates** | ❌ | ❌ | ❌ | ❌ | All in org | ✅ | All in org | ❌ | All in org | ✅ | All in org | ✅ |
| **scheduled_shifts** | Own shifts | ❌ | ❌ | ❌ | Their store | ✅ (store only) | ✅ (store only) | ❌ | All in org | ✅ | All in org | ✅ |
| **shift_checkins** | Own checkins | ✅ | ✅ (own) | ❌ | Their store | ❌ | ✅ (store only) | ❌ | All in org | ❌ | All in org | ✅ |
| **shift_requests** | Own requests | ✅ | ✅ (pending) | ❌ | Store-related | ❌ | ✅ (approval) | ❌ | All in org | ❌ | ✅ (approval) | ✅ |
| **notifications** | Own only | ❌ | ✅ (read) | ✅ | Own only | ❌ | ✅ (read) | ✅ | Own only | ❌ | ✅ (read) | ✅ |
| **device_tokens** | Own only | ✅ | ✅ | ✅ | Own only | ✅ | ✅ | ✅ | Own only | ✅ | ✅ | ✅ |
| **audit_logs** | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | All in org | ❌ | ❌ | ❌ |

**Legend:**
- ✅ = Allowed
- ❌ = Denied
- "Own/Self" = User's own records only
- "All in org" = All records in their organization
- "Their store" = Records for their assigned store only
- "Store-related" = Requests affecting their store's shifts

### 3.2 Helper Functions

The following helper functions are used by RLS policies:

```sql
auth.uid()                   -- Current user's UUID
auth.user_role()             -- Current user's role (employee/manager/admin)
auth.user_organization_id()  -- Current user's organization UUID
auth.user_store_id()         -- Current user's store UUID
auth.is_admin()              -- Returns true if user is admin
auth.is_manager()            -- Returns true if user is manager or admin
auth.manages_store(UUID)     -- Returns true if user manages specified store
```

---

## 4. Detailed Policy Descriptions

### 4.1 Organizations Table

**Purpose**: Multi-tenant organization management

#### Policies:

**`organizations_select_own`** (SELECT)
- **Who**: All authenticated users
- **Access**: Their own organization only
- **Logic**: `id = auth.user_organization_id()`

**`organizations_update_admin`** (UPDATE)
- **Who**: Admins only
- **Access**: Their own organization settings
- **Logic**: `id = auth.user_organization_id() AND auth.is_admin()`

**Notes**:
- No INSERT/DELETE policies - organizations created via admin interface or API
- Prevents users from viewing other organizations
- Admins cannot modify other organizations

---

### 4.2 Users Table

**Purpose**: User profiles and authentication

#### Policies:

**`users_select_own`** (SELECT)
- **Who**: All users
- **Access**: Their own profile
- **Logic**: `auth.uid() = id`

**`users_select_manager`** (SELECT)
- **Who**: Managers and admins
- **Access**: All users in their organization
- **Logic**: `organization_id = auth.user_organization_id() AND auth.is_manager()`

**`users_update_own`** (UPDATE)
- **Who**: All users
- **Access**: Their own profile (limited fields)
- **Logic**: User can update their profile but cannot change `role` or `organization_id`
- **WITH CHECK**: Prevents role escalation

**`users_update_admin`** (UPDATE)
- **Who**: Admins only
- **Access**: All users in their organization
- **Logic**: `organization_id = auth.user_organization_id() AND auth.is_admin()`

**`users_insert_admin`** (INSERT)
- **Who**: Admins only
- **Access**: Create users in their organization
- **Logic**: `organization_id = auth.user_organization_id() AND auth.is_admin()`

**`users_delete_admin`** (DELETE)
- **Who**: Admins only
- **Access**: Delete users in their organization (soft delete recommended)
- **Logic**: `organization_id = auth.user_organization_id() AND auth.is_admin()`

**Security Notes**:
- Employees see only their own profile to prevent data leakage
- Managers can view all employee profiles for scheduling purposes
- Role escalation prevented by checking existing role before update
- Organization transfers blocked to prevent security bypass

---

### 4.3 Stores Table

**Purpose**: Physical work locations

#### Policies:

**`stores_select_employee`** (SELECT)
- **Who**: All users
- **Access**: All stores in their organization
- **Logic**: `organization_id = auth.user_organization_id()`
- **Rationale**: Employees need to see store locations for check-in

**`stores_insert_admin`** (INSERT)
- **Who**: Admins only
- **Access**: Create stores in their organization

**`stores_update_admin`** (UPDATE)
- **Who**: Admins only
- **Access**: Update stores in their organization

**`stores_delete_admin`** (DELETE)
- **Who**: Admins only
- **Access**: Delete stores in their organization

**Security Notes**:
- All users can view stores (needed for map display, check-in location)
- Only admins can manage stores
- Managers cannot create/modify stores (business decision)

---

### 4.4 Shift Templates Table

**Purpose**: Reusable shift definitions

#### Policies:

**`templates_select_manager`** (SELECT)
- **Who**: Managers and admins
- **Access**: Templates in their organization

**`templates_insert_manager`** (INSERT)
- **Who**: Managers and admins
- **Access**: Create templates in their organization

**`templates_update_manager`** (UPDATE)
- **Who**: Managers and admins
- **Access**: Update templates in their organization

**`templates_delete_admin`** (DELETE)
- **Who**: Admins only
- **Access**: Delete templates (with caution)

**Security Notes**:
- Employees don't see templates (not needed for their workflow)
- Managers can create templates for efficiency
- Only admins can delete (templates may be in use)

---

### 4.5 Scheduled Shifts Table

**Purpose**: Assigned employee shifts

#### Policies:

**`shifts_select_own`** (SELECT)
- **Who**: All employees
- **Access**: Their own shifts only
- **Logic**: `auth.uid() = user_id`

**`shifts_select_manager`** (SELECT)
- **Who**: Managers and admins
- **Access**: 
  - Admins: All shifts in organization
  - Managers: Shifts for their store only
- **Logic**: 
  ```sql
  organization_id = auth.user_organization_id()
  AND (
    auth.is_admin()
    OR (auth.user_role() = 'manager' AND store_id = auth.user_store_id())
  )
  ```

**`shifts_insert_manager`** (INSERT)
- **Who**: Managers and admins
- **Access**: Create shifts with store restriction for managers
- **Logic**: Managers can only create shifts for their assigned store

**`shifts_update_manager`** (UPDATE)
- **Who**: Managers and admins
- **Access**: Update shifts with store restriction for managers

**`shifts_delete_admin`** (DELETE)
- **Who**: Admins only
- **Access**: Delete shifts (should be rare, usually cancel)

**Security Notes**:
- Employees cannot see other employees' schedules (privacy)
- Managers restricted to their store prevents cross-store interference
- Admins have full visibility for organizational planning

**Workflow Considerations**:
- Shift cancellations done via status update, not DELETE
- Managers can assign shifts to any employee in their store
- Conflict detection handled by application/triggers

---

### 4.6 Shift Check-ins Table

**Purpose**: Time tracking records

#### Policies:

**`checkins_select_own`** (SELECT)
- **Who**: All employees
- **Access**: Their own check-ins only
- **Logic**: `auth.uid() = user_id`

**`checkins_select_manager`** (SELECT)
- **Who**: Managers and admins
- **Access**: Check-ins for their store (managers) or all (admins)

**`checkins_insert_own`** (INSERT)
- **Who**: All employees
- **Access**: Create check-ins for themselves
- **WITH CHECK**: Must match their user_id and organization_id

**`checkins_update_own`** (UPDATE)
- **Who**: All employees
- **Access**: Update their own check-ins (for checkout)
- **WITH CHECK**: Cannot change user_id or organization_id

**`checkins_update_manager`** (UPDATE)
- **Who**: Managers and admins
- **Access**: Update check-ins for correction/adjustment
- **Store restriction**: Managers limited to their store

**`checkins_delete_admin`** (DELETE)
- **Who**: Admins only
- **Access**: Delete check-ins (should be rare)

**Security Notes**:
- Employees can check in/out without admin intervention
- Managers can adjust check-ins for corrections (e.g., missed checkout)
- Check-in records are immutable by employees after creation (except checkout)

**Workflow Considerations**:
1. Employee creates check-in record (INSERT)
2. Employee updates with checkout time (UPDATE own)
3. Manager adjusts if needed (UPDATE manager)
4. Records preserved for payroll/audit

---

### 4.7 Shift Requests Table

**Purpose**: Employee time-off and shift change requests

#### Policies:

**`requests_select_own`** (SELECT)
- **Who**: All employees
- **Access**: Their own requests only
- **Logic**: `auth.uid() = requester_id`

**`requests_select_manager`** (SELECT)
- **Who**: Managers and admins
- **Access**: 
  - Admins: All requests in organization
  - Managers: Requests affecting their store's shifts only
- **Logic**: 
  ```sql
  organization_id = auth.user_organization_id()
  AND (
    auth.is_admin()
    OR EXISTS (
      SELECT 1 FROM scheduled_shifts ss
      WHERE ss.id = shift_requests.target_shift_id
        AND ss.store_id = auth.user_store_id()
    )
  )
  ```

**`requests_insert_own`** (INSERT)
- **Who**: All employees
- **Access**: Create requests for themselves
- **WITH CHECK**: Must match their requester_id and organization_id

**`requests_update_own`** (UPDATE)
- **Who**: All employees
- **Access**: Update pending requests (to cancel/withdraw)
- **USING**: Only pending requests
- **WITH CHECK**: Can only set status to pending, cancelled, or withdrawn

**`requests_update_manager`** (UPDATE)
- **Who**: Managers and admins
- **Access**: Approve/deny requests in their scope
- **Store restriction**: Managers limited to requests for their store

**`requests_delete_admin`** (DELETE)
- **Who**: Admins only
- **Access**: Delete requests

**Security Notes**:
- Employees cannot approve their own requests
- Managers only see requests relevant to their store
- Request status transitions controlled by WITH CHECK clause

**Workflow Considerations**:
1. Employee submits request (status: pending)
2. Manager/admin reviews (SELECT)
3. Manager/admin approves/denies (UPDATE sets status, reviewed_by, reviewed_at)
4. Employee can cancel before review (UPDATE to cancelled)
5. Employee can withdraw after approval (UPDATE to withdrawn)

---

### 4.8 Notifications Table

**Purpose**: In-app notifications

#### Policies:

**`notifications_select_own`** (SELECT)
- **Who**: All users
- **Access**: Their own notifications only
- **Logic**: `auth.uid() = user_id`

**`notifications_update_own`** (UPDATE)
- **Who**: All users
- **Access**: Mark their notifications as read
- **Logic**: `auth.uid() = user_id`

**`notifications_delete_own`** (DELETE)
- **Who**: All users
- **Access**: Delete their notifications

**Security Notes**:
- No INSERT policy for regular users - notifications created by system (triggers, service role)
- Users cannot send notifications to other users
- Each user's notification feed is completely isolated

---

### 4.9 Device Tokens Table

**Purpose**: Push notification device registration

#### Policies:

**All operations (SELECT/INSERT/UPDATE/DELETE)**
- **Who**: All users
- **Access**: Their own device tokens only
- **Logic**: `auth.uid() = user_id`

**Security Notes**:
- Users manage only their own devices
- Multiple devices per user supported
- Token removal on logout handled by user

---

### 4.10 Audit Logs Table

**Purpose**: Immutable audit trail

#### Policies:

**`audit_logs_select_admin`** (SELECT)
- **Who**: Admins only
- **Access**: Audit logs for their organization
- **Logic**: `organization_id = auth.user_organization_id() AND auth.is_admin()`

**Security Notes**:
- No INSERT/UPDATE/DELETE policies for users
- Audit logs created via triggers or service role
- Audit logs are immutable (no UPDATE/DELETE)
- Only admins can view for compliance/investigations

---

## 5. Testing and Verification

### 5.1 Test Files

Three SQL files are provided for testing:

1. **`test_data_setup.sql`**: Creates sample data with known UUIDs
2. **`rls_policy_tests.sql`**: Comprehensive test suite (12 test suites, 25+ tests)
3. **Migration file**: `00000000000014_create_rls_policies.sql`

### 5.2 Running Tests

```bash
# 1. Apply RLS policies migration
supabase db push

# 2. Set up test data
psql $DATABASE_URL -f supabase/tests/test_data_setup.sql

# 3. Run policy tests
psql $DATABASE_URL -f supabase/tests/rls_policy_tests.sql
```

### 5.3 Test Coverage

Tests verify:
- ✅ Employees can access only their own data
- ✅ Employees cannot access other employees' data
- ✅ Managers can access data for their store
- ✅ Managers cannot access data for other stores
- ✅ Admins can access all data in their organization
- ✅ Users cannot access data from other organizations
- ✅ INSERT restrictions prevent unauthorized creation
- ✅ UPDATE restrictions prevent unauthorized modification
- ✅ DELETE restrictions prevent unauthorized deletion
- ✅ Workflow operations (check-in, request approval) work correctly

### 5.4 Expected Test Results

All tests should **PASS**. If any test fails:
1. Review the error message in the test output
2. Check the policy definition in the migration file
3. Verify test data matches expected structure
4. Confirm user context is set correctly (`auth.uid()`)

---

## 6. Common Access Patterns

### 6.1 Employee Mobile App

**Startup - Load Profile**
```sql
-- Automatically restricted to own profile
SELECT * FROM users WHERE id = auth.uid();
```

**View My Schedule**
```sql
-- Automatically restricted to own shifts
SELECT * FROM scheduled_shifts 
WHERE shift_date >= CURRENT_DATE 
ORDER BY shift_date, start_time;
```

**Check In**
```sql
-- Insert own check-in
INSERT INTO shift_checkins (
  shift_id, user_id, store_id, organization_id,
  checkin_time, checkin_latitude, checkin_longitude
) VALUES (...);
```

**Submit Time Off Request**
```sql
-- Insert own request
INSERT INTO shift_requests (
  organization_id, requester_id, request_type,
  start_date, end_date, reason, status
) VALUES (...);
```

### 6.2 Manager Dashboard

**View Store Employees**
```sql
-- Sees all employees in organization (application filters by store)
SELECT * FROM users 
WHERE organization_id = auth.user_organization_id();
```

**View Today's Shifts**
```sql
-- Automatically filtered to manager's store
SELECT ss.*, u.full_name, c.checkin_time
FROM scheduled_shifts ss
JOIN users u ON ss.user_id = u.id
LEFT JOIN shift_checkins c ON ss.id = c.shift_id
WHERE ss.shift_date = CURRENT_DATE
ORDER BY ss.start_time;
-- RLS ensures only their store's shifts are returned
```

**Approve Request**
```sql
-- Can only update requests for their store
UPDATE shift_requests
SET status = 'approved',
    reviewed_by = auth.uid(),
    reviewed_at = NOW()
WHERE id = $1 AND status = 'pending';
-- RLS checks if request affects manager's store
```

### 6.3 Admin Dashboard

**View All Shifts**
```sql
-- Sees all shifts in organization
SELECT * FROM scheduled_shifts 
WHERE shift_date = CURRENT_DATE
ORDER BY store_id, start_time;
```

**Create New User**
```sql
-- Can create users in their organization
INSERT INTO users (
  organization_id, email, full_name, role, store_id
) VALUES (...);
```

**View Audit Logs**
```sql
-- Only admins can see audit logs
SELECT * FROM audit_logs 
WHERE created_at >= CURRENT_DATE - INTERVAL '30 days'
ORDER BY created_at DESC;
```

---

## 7. Troubleshooting

### 7.1 Common Issues

#### Issue: "No rows returned" when user should have access

**Possible Causes:**
1. User not authenticated (`auth.uid()` returns NULL)
2. User record doesn't exist in `users` table
3. User's `organization_id` doesn't match data's `organization_id`
4. Manager's `store_id` doesn't match data's `store_id`

**Debug Steps:**
```sql
-- Check current user
SELECT auth.uid(), auth.user_role(), auth.user_organization_id();

-- Check user record
SELECT * FROM users WHERE id = auth.uid();

-- Check if data exists (use service role)
SELECT * FROM scheduled_shifts WHERE id = '<shift-id>';
```

#### Issue: "Permission denied" on INSERT/UPDATE

**Possible Causes:**
1. User doesn't have permission for that operation
2. WITH CHECK clause failing (e.g., trying to insert with wrong organization_id)
3. User trying to modify another user's data

**Debug Steps:**
```sql
-- Check user role
SELECT role FROM users WHERE id = auth.uid();

-- For INSERT, check WITH CHECK conditions
-- Ensure organization_id matches user's organization

-- For UPDATE, ensure USING clause conditions met
```

#### Issue: Manager cannot see expected data

**Possible Causes:**
1. Manager's `store_id` is NULL or incorrect
2. Data has different `store_id` than manager's store
3. Manager role not set correctly

**Debug Steps:**
```sql
-- Check manager's store assignment
SELECT id, role, store_id FROM users WHERE id = auth.uid();

-- Check data's store assignment
SELECT id, store_id FROM scheduled_shifts WHERE id = '<shift-id>';

-- Verify stores are in same organization
SELECT id, organization_id FROM stores WHERE id IN ('<store1>', '<store2>');
```

### 7.2 Testing RLS Policies

To test policies manually, use `SET LOCAL`:

```sql
-- Start transaction
BEGIN;

-- Set user context (simulate authentication)
SET LOCAL request.jwt.claims = '{"sub": "<user-uuid>"}';

-- Run queries
SELECT * FROM scheduled_shifts;

-- Rollback (cleanup)
ROLLBACK;
```

### 7.3 Bypassing RLS (Service Role)

The Supabase service role key bypasses RLS. Use for:
- System operations (triggers, background jobs)
- Admin tools with separate authentication
- Data migrations

**Security Warning**: Never expose service role key in client applications!

```typescript
// Client (user-level access, RLS enforced)
const { data } = await supabase
  .from('scheduled_shifts')
  .select('*');

// Server (service role, RLS bypassed)
const { data } = await supabaseAdmin
  .from('scheduled_shifts')
  .select('*');
```

---

## 8. Future Changes and Maintenance

### 8.1 Adding New Tables

When adding new tables, follow this checklist:

1. **Enable RLS**
   ```sql
   ALTER TABLE new_table ENABLE ROW LEVEL SECURITY;
   ```

2. **Add organization_id column** (for multi-tenancy)
   ```sql
   ALTER TABLE new_table ADD COLUMN organization_id UUID NOT NULL REFERENCES organizations(id);
   ```

3. **Create policies** using existing patterns:
   - SELECT policy for employees (own data)
   - SELECT policy for managers/admins (scoped data)
   - INSERT/UPDATE/DELETE policies based on role requirements

4. **Test policies** using test suite as template

5. **Document policies** in this file

### 8.2 Modifying Existing Policies

**Process:**
1. Create new migration file (don't edit existing migrations)
2. Drop old policy: `DROP POLICY "policy_name" ON table_name;`
3. Create new policy with same name but updated logic
4. Test thoroughly in development environment
5. Update this documentation
6. Deploy to staging, verify, then production

**Example:**
```sql
-- Migration: Update shift policy to allow team leads
DROP POLICY "shifts_select_own" ON scheduled_shifts;

CREATE POLICY "shifts_select_own" ON scheduled_shifts
  FOR SELECT
  USING (
    auth.uid() = user_id
    OR (auth.user_role() = 'team_lead' AND store_id = auth.user_store_id())
  );
```

### 8.3 Adding New Roles

If adding a new role (e.g., `team_lead`):

1. **Update enum:**
   ```sql
   ALTER TYPE user_role ADD VALUE 'team_lead';
   ```

2. **Update helper functions:**
   ```sql
   CREATE OR REPLACE FUNCTION auth.is_team_lead()
   RETURNS BOOLEAN AS $$
     SELECT role = 'team_lead' FROM users WHERE id = auth.uid();
   $$ LANGUAGE sql STABLE SECURITY DEFINER;
   ```

3. **Update relevant policies** to include new role

4. **Update policy matrix** in this document

5. **Add tests** for new role

### 8.4 Multi-Store Manager Support

Currently, managers are assigned to one store via `users.store_id`. To support managers managing multiple stores:

**Option 1: Many-to-Many Table (Recommended)**

```sql
-- Create junction table
CREATE TABLE store_managers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id UUID NOT NULL REFERENCES stores(id),
  user_id UUID NOT NULL REFERENCES users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(store_id, user_id)
);

-- Enable RLS
ALTER TABLE store_managers ENABLE ROW LEVEL SECURITY;

-- Update helper function
CREATE OR REPLACE FUNCTION auth.manages_store(store_uuid UUID)
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM users u
    LEFT JOIN store_managers sm ON u.id = sm.user_id
    WHERE u.id = auth.uid()
      AND (
        u.role = 'admin'
        OR (u.role = 'manager' AND sm.store_id = store_uuid)
      )
  );
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- Update policies to use new function
DROP POLICY "shifts_select_manager" ON scheduled_shifts;
CREATE POLICY "shifts_select_manager" ON scheduled_shifts
  FOR SELECT
  USING (
    organization_id = auth.user_organization_id()
    AND auth.manages_store(store_id)
  );
```

### 8.5 Performance Monitoring

RLS policies can impact query performance. Monitor:

1. **Slow query logs** - Look for RLS policy evaluation overhead
2. **Index usage** - Ensure policies use indexed columns
3. **Helper function performance** - Functions called for each row

**Optimization Tips:**
- Use `STABLE` or `IMMUTABLE` for helper functions when possible
- Ensure `organization_id`, `user_id`, `store_id` are indexed
- Consider materialized views for complex manager queries
- Use `EXPLAIN ANALYZE` to understand query plans

### 8.6 Security Audits

Regular security audit checklist:

- [ ] All tables have RLS enabled
- [ ] All tables have appropriate policies
- [ ] No service role key in client code
- [ ] Policy tests pass
- [ ] No users without organization_id
- [ ] Manager store assignments are correct
- [ ] Audit logs reviewed for anomalies
- [ ] Helper functions have correct permissions

---

## 9. References

### 9.1 Related Documentation

- [Database Schema Specification](../database/schema-spec.md)
- [Architecture Document](../architecture.md)
- [Supabase RLS Documentation](https://supabase.com/docs/guides/auth/row-level-security)
- [PostgreSQL RLS Documentation](https://www.postgresql.org/docs/current/ddl-rowsecurity.html)

### 9.2 Migration Files

- `supabase/migrations/00000000000014_create_rls_policies.sql` - Policy definitions
- `supabase/tests/test_data_setup.sql` - Test data creation
- `supabase/tests/rls_policy_tests.sql` - Policy verification tests

---

## Document Status

**Completeness Checklist:**

- [x] All tables documented with policies
- [x] Policy matrix complete
- [x] Test suite provided
- [x] Common access patterns documented
- [x] Troubleshooting guide included
- [x] Maintenance procedures documented
- [x] Security considerations addressed

**Next Steps:**
1. Review and approve policies
2. Apply migration to development environment
3. Run test suite and verify all tests pass
4. Deploy to staging for integration testing
5. Conduct security audit
6. Deploy to production

---

**Document Version:** 1.0  
**Last Updated:** 2024  
**Status:** ✅ Complete - Ready for Implementation
