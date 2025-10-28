# ShiftTracker Database Documentation

This directory contains comprehensive database schema documentation for the ShiftTracker application.

## Documents

### 1. [schema-spec.md](./schema-spec.md)
**Comprehensive Database Schema Specification**

This is the primary specification document containing:
- Complete table definitions with columns, types, and constraints
- All enumeration types with business rules
- Foreign key relationships and cascade rules
- Strategic indexes for query optimization
- Database views for reporting
- Stored procedures and functions
- Database triggers for automation
- Row Level Security (RLS) policies
- Data integrity rules
- Migration strategy
- Performance considerations
- Sample queries and usage examples

**Status:** ✅ Complete and ready for implementation

### 2. [schema-erd.md](./schema-erd.md)
**Entity Relationship Diagram**

Contains:
- Mermaid ERD diagram showing all tables and relationships
- Detailed relationship descriptions with cardinalities
- Cascade rules summary
- Key indexes documentation
- Data flow examples for core workflows
- View relationship documentation

**Status:** ✅ Complete and ready for implementation

## How to Use This Documentation

### For Database Administrators
1. Review `schema-spec.md` for complete table definitions
2. Use the migration strategy section to plan database setup
3. Reference the performance considerations for optimization
4. Implement RLS policies for security

### For Backend Developers
1. Study the stored procedures and functions for complex operations
2. Reference the sample queries for common data access patterns
3. Understand triggers for automatic data processing
4. Review cascade rules before implementing delete operations

### For Frontend Developers
1. Review entity definitions to understand data structure
2. Study the enums for status values and types
3. Reference the views for pre-aggregated data
4. Understand RLS policies for data access rules

### For QA/Testing
1. Review data integrity rules for validation testing
2. Study business rules in enum definitions
3. Reference sample data seed for test data creation
4. Understand workflow examples for integration testing

## Implementation Checklist

- [ ] Review and approve schema specification
- [ ] Set up Supabase project (development environment)
- [ ] Create migration files from specification
- [ ] Apply migrations to development database
- [ ] Verify all tables, indexes, and constraints
- [ ] Implement and test stored procedures
- [ ] Configure RLS policies
- [ ] Test geofence validation with sample data
- [ ] Create database views
- [ ] Set up automated backups
- [ ] Configure monitoring and alerts
- [ ] Apply migrations to staging environment
- [ ] Conduct performance testing
- [ ] Document any deviations from spec
- [ ] Final approval for production deployment

## Key Design Principles

1. **Multi-Tenancy**: All data is organization-scoped via `organization_id`
2. **Security First**: Row Level Security enabled on all tables
3. **Audit Trail**: Comprehensive logging for compliance
4. **Performance**: Strategic indexing for common query patterns
5. **Data Integrity**: Foreign key constraints with appropriate cascade rules
6. **Soft Deletes**: `deleted_at` timestamps preserve audit history
7. **Geofencing**: PostGIS extensions for location validation
8. **Type Safety**: Enums for all status fields
9. **Timestamps**: All records track creation and updates
10. **UUID Keys**: All primary keys use UUID for scalability

## Database Technology Stack

- **Database**: PostgreSQL 15+
- **Backend**: Supabase (hosted PostgreSQL)
- **Extensions**: uuid-ossp, cube, earthdistance
- **API**: PostgREST (auto-generated REST API)
- **Realtime**: Supabase Realtime (WebSocket updates)
- **Auth**: Supabase Auth (JWT-based authentication)
- **Storage**: Supabase Storage (profile images, exports)

## Migration Process

### Development
```bash
# Initialize Supabase locally
supabase init

# Create new migration
supabase migration new migration_name

# Apply migrations
supabase db push

# Reset database (development only)
supabase db reset
```

### Staging/Production
```bash
# Review pending migrations
supabase db diff

# Apply migrations
supabase db push --db-url $DATABASE_URL

# Verify migration success
supabase db verify
```

## Common Queries

See `schema-spec.md` Appendix C for common query examples including:
- Employee schedule retrieval
- Admin attendance dashboard
- Pending request approval queue
- Timesheet generation
- Labor cost reporting

## Support and Questions

For questions about the schema or implementation:
1. Review the "Open Questions" section in schema-spec.md (currently none)
2. Check the "Assumptions" section for design decisions
3. Consult the architecture document at `/docs/architecture.md`
4. Refer to Supabase documentation: https://supabase.com/docs

## Version History

| Version | Date | Changes | Author |
|---------|------|---------|--------|
| 1.0 | 2024 | Initial schema specification | Development Team |

## Related Documentation

- [Architecture Document](../architecture.md) - Overall system architecture
- [Supabase Documentation](https://supabase.com/docs) - Platform documentation
- [PostgreSQL Documentation](https://www.postgresql.org/docs/) - Database reference

---

**Document Status:** ✅ Complete - Ready for Implementation  
**Next Step:** Create migration files and set up Supabase project
