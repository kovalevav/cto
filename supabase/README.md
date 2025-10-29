# Supabase Database Files

This directory contains Supabase database migrations and tests for the ShiftTracker application.

## Directory Structure

```
supabase/
├── README.md                              # This file
├── migrations/                            # Database migration files
│   └── 00000000000014_create_rls_policies.sql  # RLS policy definitions
└── tests/                                 # Database test files
    ├── test_data_setup.sql                # Test data for RLS testing
    └── rls_policy_tests.sql               # RLS policy test suite
```

## Migrations

### Available Migrations

#### `00000000000014_create_rls_policies.sql`
- **Purpose**: Comprehensive Row Level Security (RLS) policies
- **Description**: Enables RLS on all tables and creates policies for employee, manager, and admin roles
- **Dependencies**: Requires base schema (tables, enums) to be created first
- **Documentation**: See `/docs/security/rls-policies.md`

### Running Migrations

#### Using Supabase CLI

```bash
# Apply all pending migrations
supabase db push

# Create a new migration
supabase migration new migration_name

# Reset database (development only!)
supabase db reset
```

#### Using psql

```bash
# Apply single migration
psql $DATABASE_URL -f supabase/migrations/00000000000014_create_rls_policies.sql

# Verify migration
psql $DATABASE_URL -c "SELECT * FROM information_schema.tables WHERE table_schema = 'public';"
```

## Tests

### Test Suite Overview

The test suite verifies that RLS policies correctly enforce:
- Employee access restrictions (own data only)
- Manager access restrictions (store-level access)
- Admin access (organization-level access)
- Cross-organization isolation
- INSERT/UPDATE/DELETE restrictions

### Running Tests

#### Quick Start

```bash
# 1. Set up test data
psql $DATABASE_URL -f supabase/tests/test_data_setup.sql

# 2. Run policy tests
psql $DATABASE_URL -f supabase/tests/rls_policy_tests.sql
```

#### Expected Output

All tests should output `TEST X.X PASSED`. If any test fails, you'll see:
```
TEST FAILED: [description of what failed]
```

#### Test Data

The `test_data_setup.sql` creates:
- **Organization 1**: Multi-store setup with admin, manager, and 2 employees
- **Organization 2**: Single store with admin and 1 employee
- Sample shifts, check-ins, and requests for testing

**Note**: Test data uses fixed UUIDs for predictability. See file for UUID mapping.

#### Cleanup Test Data

```sql
-- Remove all test data
DELETE FROM shift_checkins WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM shift_requests WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM scheduled_shifts WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM notifications WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM users WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM stores WHERE organization_id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
DELETE FROM organizations WHERE id IN ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
```

### Adding New Tests

When adding new RLS policies, add corresponding tests:

1. Add test data to `test_data_setup.sql`
2. Add test cases to `rls_policy_tests.sql` following existing patterns
3. Verify tests pass before merging
4. Update test documentation

## RLS Policy Development Workflow

### 1. Design Phase
- Review requirements
- Determine access patterns for each role
- Document expected behavior in `/docs/security/rls-policies.md`

### 2. Implementation Phase
- Create migration file
- Enable RLS on table: `ALTER TABLE <table> ENABLE ROW LEVEL SECURITY;`
- Create helper functions if needed
- Create policies for SELECT/INSERT/UPDATE/DELETE as needed
- Add comments for documentation

### 3. Testing Phase
- Add test data if needed
- Add test cases covering:
  - Positive cases (should have access)
  - Negative cases (should be denied)
  - Edge cases (boundary conditions)
- Run full test suite
- Verify all tests pass

### 4. Documentation Phase
- Update `/docs/security/rls-policies.md`
- Add policy to matrix table
- Document any special considerations
- Update troubleshooting guide if needed

### 5. Review Phase
- Security review of policies
- Performance review (check indexes)
- Code review of migration
- Documentation review

### 6. Deployment Phase
- Apply to development environment
- Verify with integration tests
- Apply to staging
- Verify with QA team
- Apply to production
- Monitor for issues

## Common Operations

### Check RLS Status

```sql
-- List tables with RLS enabled
SELECT schemaname, tablename, rowsecurity
FROM pg_tables
WHERE schemaname = 'public';

-- List all policies
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;
```

### Disable RLS (Development Only)

```sql
-- Disable RLS on a table (for debugging)
ALTER TABLE <table_name> DISABLE ROW LEVEL SECURITY;

-- Re-enable
ALTER TABLE <table_name> ENABLE ROW LEVEL SECURITY;
```

**Warning**: Never disable RLS in production!

### Test Policy Manually

```sql
-- Simulate user context
BEGIN;
SET LOCAL request.jwt.claims = '{"sub": "<user-uuid>"}';

-- Run queries as that user
SELECT * FROM scheduled_shifts;

-- Cleanup
ROLLBACK;
```

### View Policy Definition

```sql
-- Get policy source code
SELECT pg_get_policydef(oid) 
FROM pg_policy 
WHERE policyname = 'policy_name';
```

## Troubleshooting

### "No rows returned" but data exists

**Possible causes:**
- RLS policy too restrictive
- User not authenticated (auth.uid() is NULL)
- User's organization_id doesn't match data

**Debug:**
```sql
-- Check user context
SELECT auth.uid(), auth.user_role(), auth.user_organization_id();

-- Check data exists (use service role or disable RLS temporarily)
SELECT * FROM <table> WHERE id = '<record-id>';
```

### "Permission denied" on INSERT/UPDATE

**Possible causes:**
- No policy exists for that operation
- WITH CHECK clause failing
- Trying to modify another user's data

**Debug:**
```sql
-- List policies for table
SELECT * FROM pg_policies WHERE tablename = '<table>';

-- Check WITH CHECK clause conditions
```

### Policies not taking effect

**Possible causes:**
- RLS not enabled on table
- Using service role key (bypasses RLS)
- Caching in application

**Debug:**
```sql
-- Verify RLS enabled
SELECT tablename, rowsecurity FROM pg_tables WHERE tablename = '<table>';

-- Check role being used
SELECT current_user, current_role;
```

## Best Practices

1. **Always enable RLS** on new tables immediately
2. **Start with most restrictive policies** then loosen as needed
3. **Test both positive and negative cases** for every policy
4. **Use helper functions** for complex logic (keeps policies readable)
5. **Index columns used in policies** (organization_id, user_id, store_id)
6. **Document all policies** in `/docs/security/rls-policies.md`
7. **Never disable RLS in production**
8. **Keep service role key secure** (never in client code)
9. **Review policies during security audits**
10. **Monitor query performance** after adding policies

## Additional Resources

- [RLS Policy Documentation](/docs/security/rls-policies.md)
- [Database Schema Specification](/docs/database/schema-spec.md)
- [Supabase RLS Guide](https://supabase.com/docs/guides/auth/row-level-security)
- [PostgreSQL RLS Documentation](https://www.postgresql.org/docs/current/ddl-rowsecurity.html)

## Support

For questions or issues:
1. Check troubleshooting section above
2. Review documentation in `/docs/security/rls-policies.md`
3. Check Supabase documentation
4. Review test suite for examples

---

**Last Updated**: 2024  
**Maintained by**: Development Team
