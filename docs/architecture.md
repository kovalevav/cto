# ShiftTracker Solution Blueprint

## Document Information
- **Version:** 1.0
- **Last Updated:** 2024
- **Status:** Draft for Development
- **Target Platform:** Flutter (Mobile: iOS/Android)
- **Backend:** Supabase

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [System Goals and User Roles](#2-system-goals-and-user-roles)
3. [High-Level Architecture](#3-high-level-architecture)
4. [Application Architecture](#4-application-architecture)
5. [Data Flow Patterns](#5-data-flow-patterns)
6. [Technology Stack](#6-technology-stack)
7. [Delivery Roadmap](#7-delivery-roadmap)
8. [Non-Functional Requirements](#8-non-functional-requirements)
9. [Security Considerations](#9-security-considerations)
10. [Appendices](#10-appendices)

---

## 1. Executive Summary

ShiftTracker is a comprehensive shift management application designed to streamline employee time tracking, shift scheduling, and workforce administration. The system serves two primary user groups: employees managing their daily check-ins and shift requests, and administrators overseeing schedules, reports, and organizational operations.

**Core Value Propositions:**
- Real-time shift tracking with geolocation verification
- Automated shift scheduling and conflict resolution
- Comprehensive reporting and analytics
- Mobile-first approach with offline capability
- Multi-language support for diverse workforces

---

## 2. System Goals and User Roles

### 2.1 System Goals

1. **Operational Efficiency**: Reduce administrative overhead in shift management by 60%
2. **Accuracy**: Eliminate manual entry errors through automated tracking
3. **Transparency**: Provide real-time visibility into workforce availability and attendance
4. **Compliance**: Maintain accurate records for labor law and audit requirements
5. **User Experience**: Deliver intuitive mobile-first interface requiring minimal training

### 2.2 User Roles

#### Employee Role
**Primary Responsibilities:**
- Clock in/out for shifts
- View assigned schedules
- Request time off or shift changes
- View shift history and earnings
- Receive shift notifications

**Key Workflows:**
1. **Check-in Flow**: Open app → Verify location → Tap check-in → Confirm shift start
2. **Shift Request Flow**: Navigate to calendar → Select dates → Choose request type (time off/shift change) → Submit for approval
3. **Schedule View Flow**: Open app → View weekly/monthly calendar → See assigned shifts with details

#### Administrator Role
**Primary Responsibilities:**
- Manage employee accounts and roles
- Create and assign shifts
- Approve/deny shift requests
- Generate workforce reports
- Configure organization settings
- Monitor real-time attendance

**Key Workflows:**
1. **Scheduling Flow**: Access scheduler → Drag-drop shifts to employees → Set recurrence → Auto-check conflicts → Publish schedule
2. **Request Approval Flow**: View pending requests → Review employee history → Approve/deny with notes → Notify employee
3. **Reporting Flow**: Select report type → Configure date range and filters → Generate → Export (PDF/CSV)

---

## 3. High-Level Architecture

### 3.1 System Topology

```
┌─────────────────────────────────────────────────────────────┐
│                     Flutter Mobile App                       │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ Presentation │  │   Domain     │  │     Data     │      │
│  │    Layer     │←→│    Layer     │←→│    Layer     │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
│         ↑                                      ↓             │
│         └──────────────────────────────────────┘             │
│                    State Management                          │
│                  (Riverpod + AsyncValue)                     │
└─────────────────────────────────────────────────────────────┘
                             ↕
                    API Communication
                  (supabase_flutter SDK)
                             ↕
┌─────────────────────────────────────────────────────────────┐
│                    Supabase Backend                          │
│  ┌──────────────────────────────────────────────────────┐   │
│  │  Auth Service          │  Postgres Database          │   │
│  │  - JWT tokens          │  - Row Level Security       │   │
│  │  - SSO support         │  - Migrations               │   │
│  └──────────────────────────────────────────────────────┘   │
│  ┌──────────────────────────────────────────────────────┐   │
│  │  Realtime Service      │  Storage Service            │   │
│  │  - Websocket updates   │  - Profile images           │   │
│  │  - Presence            │  - Report exports           │   │
│  └──────────────────────────────────────────────────────┘   │
│  ┌──────────────────────────────────────────────────────┐   │
│  │  Edge Functions        │  Postgrest API              │   │
│  │  - Complex logic       │  - Auto-generated REST      │   │
│  │  - Scheduled jobs      │  - GraphQL-like queries     │   │
│  └──────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
                             ↕
                    External Services
┌─────────────────────────────────────────────────────────────┐
│  FCM Push Notifications  │  Maps/Geocoding API             │
│  Scheduled notifications │  Location verification          │
└─────────────────────────────────────────────────────────────┘
```

### 3.2 Architecture Principles

1. **Clean Architecture**: Separation of concerns through layers (Presentation, Domain, Data)
2. **Feature-First Structure**: Organized by features rather than technical layers
3. **Dependency Rule**: Inner layers have no knowledge of outer layers
4. **Single Responsibility**: Each module has a single, well-defined purpose
5. **Testability**: All business logic is testable without UI or external dependencies

---

## 4. Application Architecture

### 4.1 Clean Architecture Layers

```
lib/
├── main.dart                          # App entry point
├── app/
│   ├── app.dart                       # Root MaterialApp widget
│   ├── router.dart                    # Go_router configuration
│   └── theme/
│       ├── app_theme.dart
│       └── theme_provider.dart
├── core/                              # Shared infrastructure
│   ├── constants/
│   │   ├── app_constants.dart
│   │   └── api_constants.dart
│   ├── errors/
│   │   ├── exceptions.dart
│   │   └── failures.dart
│   ├── network/
│   │   ├── network_info.dart
│   │   └── api_client.dart
│   ├── storage/
│   │   ├── local_storage.dart         # Hive/shared_preferences
│   │   └── secure_storage.dart        # flutter_secure_storage
│   ├── utils/
│   │   ├── date_formatter.dart
│   │   ├── validators.dart
│   │   └── logger.dart
│   └── widgets/
│       ├── loading_indicator.dart
│       ├── error_view.dart
│       └── custom_buttons.dart
├── features/                          # Feature modules
│   ├── auth/
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   │   ├── auth_remote_datasource.dart
│   │   │   │   └── auth_local_datasource.dart
│   │   │   ├── models/
│   │   │   │   └── user_model.dart
│   │   │   └── repositories/
│   │   │       └── auth_repository_impl.dart
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── user.dart
│   │   │   ├── repositories/
│   │   │   │   └── auth_repository.dart
│   │   │   └── usecases/
│   │   │       ├── login_usecase.dart
│   │   │       ├── logout_usecase.dart
│   │   │       ├── register_usecase.dart
│   │   │       └── get_current_user_usecase.dart
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── auth_provider.dart
│   │       ├── screens/
│   │       │   ├── login_screen.dart
│   │       │   ├── register_screen.dart
│   │       │   └── forgot_password_screen.dart
│   │       └── widgets/
│   │           ├── auth_form.dart
│   │           └── password_field.dart
│   ├── employee/                      # Employee-facing features
│   │   ├── check_in/
│   │   │   ├── data/
│   │   │   │   ├── datasources/
│   │   │   │   │   └── checkin_remote_datasource.dart
│   │   │   │   ├── models/
│   │   │   │   │   └── checkin_model.dart
│   │   │   │   └── repositories/
│   │   │   │       └── checkin_repository_impl.dart
│   │   │   ├── domain/
│   │   │   │   ├── entities/
│   │   │   │   │   └── checkin.dart
│   │   │   │   ├── repositories/
│   │   │   │   │   └── checkin_repository.dart
│   │   │   │   └── usecases/
│   │   │   │       ├── checkin_usecase.dart
│   │   │   │       ├── checkout_usecase.dart
│   │   │   │       └── get_active_shift_usecase.dart
│   │   │   └── presentation/
│   │   │       ├── providers/
│   │   │       │   └── checkin_provider.dart
│   │   │       ├── screens/
│   │   │       │   └── checkin_screen.dart
│   │   │       └── widgets/
│   │   │           ├── checkin_button.dart
│   │   │           └── location_widget.dart
│   │   ├── schedule/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   ├── shift_requests/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   └── profile/
│   │       ├── data/
│   │       ├── domain/
│   │       └── presentation/
│   ├── admin/                         # Admin-facing features
│   │   ├── dashboard/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   ├── employee_management/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   ├── scheduling/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   ├── request_approval/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   └── reports/
│   │       ├── data/
│   │       ├── domain/
│   │       └── presentation/
│   └── shared/                        # Shared features
│       ├── notifications/
│       │   ├── data/
│       │   ├── domain/
│       │   └── presentation/
│       └── settings/
│           ├── data/
│           ├── domain/
│           └── presentation/
└── l10n/                              # Localization
    ├── app_en.arb
    ├── app_es.arb
    └── app_fr.arb
```

### 4.2 State Management Decision: Riverpod

**Selected Solution:** Riverpod 2.x with code generation

**Justification:**

| Criteria | Provider | Riverpod | Bloc | Decision |
|----------|----------|----------|------|----------|
| Learning Curve | Easy | Moderate | Steep | Riverpod: Good docs, modern patterns |
| Type Safety | Weak | Strong | Strong | Riverpod: Compile-time safety |
| Testing | Moderate | Excellent | Excellent | Riverpod: Easy mocking, override |
| Boilerplate | Low | Low (with codegen) | High | Riverpod: Minimal with @riverpod |
| Performance | Good | Excellent | Excellent | Riverpod: Fine-grained rebuilds |
| DevTools | Basic | Advanced | Advanced | Riverpod: Inspector, logs |
| Async Support | Manual | Built-in (AsyncValue) | Manual | Riverpod: Loading/error states |
| Community | Large | Growing | Large | Riverpod: Active, maintained |

**Key Features Leveraged:**
- `AsyncValue<T>` for loading/error/data states
- `@riverpod` annotation for code generation
- Family providers for parameterized queries
- AutoDispose for automatic cleanup
- Provider overrides for testing

**Example Pattern:**
```dart
@riverpod
class CheckinNotifier extends _$CheckinNotifier {
  @override
  Future<CheckinState> build() async {
    return await _loadActiveShift();
  }

  Future<void> checkIn(Location location) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final shift = await ref.read(checkinRepositoryProvider)
        .checkIn(location);
      return CheckinState(activeShift: shift);
    });
  }
}
```

### 4.3 Navigation Architecture

**Selected Solution:** go_router 13.x

**Justification:**
- Declarative routing with type-safe routes
- Deep linking support for notifications
- Nested navigation for role-based flows
- Redirect guards for authentication
- Browser back button support (future web)

**Route Structure:**
```dart
/                           → Splash screen (check auth)
├── /login                  → Login screen
├── /register               → Registration screen
├── /employee               → Employee root
│   ├── /home              → Employee dashboard
│   ├── /checkin           → Check-in screen
│   ├── /schedule          → View schedule
│   ├── /requests          → Shift requests
│   └── /profile           → Employee profile
└── /admin                  → Admin root (guard: admin role)
    ├── /dashboard         → Admin dashboard
    ├── /employees         → Employee management
    ├── /scheduling        → Shift scheduling
    ├── /requests          → Approve requests
    └── /reports           → Generate reports
```

### 4.4 Data Layer Architecture

**Local Storage Strategy:**

1. **Hive**: Structured data caching (shifts, schedules, employees)
   - Type-safe with generated adapters
   - Fast read/write performance
   - Encryption support for sensitive data

2. **flutter_secure_storage**: Sensitive credentials
   - JWT tokens
   - Refresh tokens
   - Biometric unlock keys

3. **shared_preferences**: User preferences
   - Theme selection
   - Language preference
   - Notification settings

**Caching Strategy:**
- **Offline-First**: Load from cache immediately, sync in background
- **Cache Invalidation**: Time-based (configurable per entity type)
- **Sync Queue**: Queue write operations when offline, sync when online

---

## 5. Data Flow Patterns

### 5.1 Check-In Flow

```
[User Taps Check-In Button]
          ↓
[UI: Show Loading State]
          ↓
[Provider: CheckinNotifier.checkIn()]
          ↓
[UseCase: CheckInUsecase.call()]
  - Validate location permissions
  - Get current GPS coordinates
  - Verify within geofence (if configured)
          ↓
[Repository: CheckinRepository.checkIn()]
          ↓
[Remote DataSource: Supabase]
  INSERT into attendance_records
  - user_id
  - shift_id
  - checkin_time
  - location_lat
  - location_lng
  - device_info
          ↓
[Supabase Realtime Trigger]
  - Notify admin dashboard (new check-in)
  - Update shift status
          ↓
[Response → Repository → UseCase → Provider]
          ↓
[Local Cache: Hive]
  - Save active shift locally
  - Update schedule cache
          ↓
[UI: Show Success / Navigate to Active Shift View]
```

**Error Handling:**
- Location disabled → Prompt user to enable
- Out of geofence → Show error with distance to location
- Network error → Queue for background sync
- Already checked in → Show active shift details

### 5.2 Shift Request Flow

```
[User Submits Request Form]
          ↓
[Provider: ShiftRequestNotifier.submitRequest()]
          ↓
[UseCase: SubmitShiftRequestUsecase]
  - Validate date range
  - Check for conflicts
  - Validate request type rules
          ↓
[Repository: Create request record]
          ↓
[Supabase Transaction]
  1. INSERT into shift_requests
  2. UPDATE shift_slots (mark as pending)
  3. TRIGGER notification to admin
          ↓
[Edge Function: NotificationHandler]
  - Send FCM to admins
  - Send email notification (optional)
  - Create in-app notification
          ↓
[Response Success]
          ↓
[Cache: Update local requests list]
          ↓
[UI: Show confirmation + Navigate back]
```

### 5.3 Scheduling Flow (Admin)

```
[Admin Drags Shift to Employee]
          ↓
[Provider: SchedulingNotifier.assignShift()]
          ↓
[UseCase: AssignShiftUsecase]
  - Check employee availability
  - Validate no shift conflicts
  - Check labor law compliance (max hours)
  - Verify skill requirements match
          ↓
[Repository: SchedulingRepository]
          ↓
[Supabase RPC Function: assign_shift()]
  BEGIN TRANSACTION
    1. INSERT into scheduled_shifts
    2. UPDATE shift_slot status
    3. Check total hours for week
    4. IF conflicts THEN ROLLBACK
    5. COMMIT
  END TRANSACTION
          ↓
[Realtime Broadcast]
  - Notify affected employee
  - Update other admins' views
          ↓
[Edge Function: Generate Notifications]
  - FCM to employee
  - Create calendar event (optional)
          ↓
[Response → Update UI Calendar]
```

### 5.4 Reporting Flow

```
[Admin Selects Report Type + Parameters]
          ↓
[Provider: ReportNotifier.generateReport()]
          ↓
[UseCase: GenerateReportUsecase]
  - Validate date range
  - Build query filters
          ↓
[Repository: ReportRepository.fetchData()]
          ↓
[Supabase Edge Function: generate_report]
  - Execute complex SQL aggregations
  - Join multiple tables
  - Apply RLS policies
  - Format data for export
          ↓
[Process Data]
  - Calculate totals, averages
  - Group by periods
  - Apply formatting
          ↓
[Export Service]
  - Generate PDF (pdf package)
  - Generate CSV (csv package)
  - Upload to Supabase Storage
          ↓
[Return Download URL]
          ↓
[UI: Show preview + Download button]
```

### 5.5 Real-time Notification Flow

```
[Event Occurs in Database]
  (e.g., new shift request)
          ↓
[Supabase Database Trigger]
  CREATE TRIGGER on shift_requests
  AFTER INSERT
          ↓
[Edge Function: handle_shift_request_created]
  1. Load notification preferences
  2. Determine recipients (admins)
  3. Format notification content
  4. Call FCM API
          ↓
[Firebase Cloud Messaging]
  - Send push notification
  - Include deep link data
          ↓
[Mobile App Receives FCM]
          ↓
[FCM Handler: foreground]
  - Show in-app notification banner
  - Update notification badge
  - Refresh affected data
          ↓
[FCM Handler: background]
  - System notification shown
  - On tap → Deep link to request details
          ↓
[App Opens to Specific Screen]
  - Parse deep link
  - Navigate with go_router
  - Load request details
```

---

## 6. Technology Stack

### 6.1 Frontend Stack

| Category | Technology | Version | Purpose |
|----------|-----------|---------|---------|
| **Framework** | Flutter | 3.19+ | Cross-platform mobile development |
| **Language** | Dart | 3.3+ | Primary programming language |
| **State Management** | Riverpod | 2.5+ | Reactive state management |
| **Code Generation** | build_runner | 2.4+ | Generate Riverpod/JSON code |
| **Navigation** | go_router | 13.0+ | Declarative routing |
| **Local Database** | Hive | 2.2+ | Fast local storage |
| **Secure Storage** | flutter_secure_storage | 9.0+ | Encrypted credential storage |
| **Backend SDK** | supabase_flutter | 2.5+ | Supabase integration |
| **HTTP Client** | dio | 5.4+ | Network requests |
| **JSON Serialization** | json_serializable | 6.7+ | Model serialization |
| **Date/Time** | intl | 0.19+ | Localization & formatting |
| **Location** | geolocator | 11.0+ | GPS location access |
| **Maps** | google_maps_flutter | 2.5+ | Map visualization |
| **Push Notifications** | firebase_messaging | 14.7+ | FCM integration |
| **Image Picker** | image_picker | 1.0+ | Profile photos |
| **PDF Generation** | pdf | 3.10+ | Report exports |
| **CSV Export** | csv | 6.0+ | Data exports |
| **Testing** | flutter_test | SDK | Unit/widget testing |
| **Mocking** | mockito | 5.4+ | Test mocking |
| **Logging** | logger | 2.0+ | Debug logging |

### 6.2 Backend Stack (Supabase)

| Component | Technology | Purpose |
|-----------|-----------|---------|
| **Database** | PostgreSQL 15+ | Primary data store |
| **Authentication** | Supabase Auth | User authentication (JWT) |
| **API** | PostgREST | Auto-generated REST API |
| **Realtime** | Supabase Realtime | WebSocket updates |
| **Storage** | Supabase Storage | File uploads |
| **Edge Functions** | Deno | Serverless functions |
| **Row Level Security** | PostgreSQL RLS | Data access control |

### 6.3 Database Schema Overview

**Core Tables:**

```sql
-- Organizations (multi-tenancy support)
organizations
  - id (uuid, pk)
  - name (text)
  - settings (jsonb)
  - created_at (timestamp)

-- Users and Auth
users
  - id (uuid, pk, fk to auth.users)
  - organization_id (uuid, fk)
  - email (text)
  - full_name (text)
  - role (enum: employee, admin, manager)
  - phone (text)
  - avatar_url (text)
  - employment_type (enum: full_time, part_time, contractor)
  - hourly_rate (decimal)
  - created_at (timestamp)

-- Shift Definitions (templates)
shift_templates
  - id (uuid, pk)
  - organization_id (uuid, fk)
  - name (text)
  - start_time (time)
  - end_time (time)
  - break_duration_minutes (int)
  - required_skills (text[])
  - location_id (uuid, fk)

-- Scheduled Shifts (actual assignments)
scheduled_shifts
  - id (uuid, pk)
  - organization_id (uuid, fk)
  - shift_template_id (uuid, fk)
  - assigned_user_id (uuid, fk)
  - date (date)
  - status (enum: scheduled, completed, cancelled)
  - notes (text)

-- Attendance Records (check-ins/outs)
attendance_records
  - id (uuid, pk)
  - user_id (uuid, fk)
  - scheduled_shift_id (uuid, fk)
  - checkin_time (timestamp)
  - checkout_time (timestamp)
  - checkin_location (point)
  - checkout_location (point)
  - total_hours (decimal)
  - break_duration (int)
  - status (enum: active, completed, incomplete)

-- Shift Requests (time off, swaps)
shift_requests
  - id (uuid, pk)
  - requester_id (uuid, fk)
  - request_type (enum: time_off, shift_swap, schedule_change)
  - start_date (date)
  - end_date (date)
  - target_shift_id (uuid, fk, nullable)
  - swap_with_user_id (uuid, fk, nullable)
  - reason (text)
  - status (enum: pending, approved, denied)
  - reviewed_by (uuid, fk, nullable)
  - reviewed_at (timestamp, nullable)
  - review_notes (text, nullable)

-- Locations (for geofencing)
locations
  - id (uuid, pk)
  - organization_id (uuid, fk)
  - name (text)
  - address (text)
  - coordinates (point)
  - geofence_radius_meters (int)

-- Notifications
notifications
  - id (uuid, pk)
  - user_id (uuid, fk)
  - title (text)
  - body (text)
  - type (enum: shift_assigned, request_approved, reminder, alert)
  - data (jsonb)
  - read (boolean)
  - created_at (timestamp)
```

**RLS Policies:**
- Employees see only their own data
- Admins see all data within their organization
- Cross-organization isolation enforced at database level

---

## 7. Delivery Roadmap

### 7.1 Stage-by-Stage Breakdown

**Sprint 0: Foundation (Weeks 1-2)**

**Stage 1: Project Setup & Configuration**
- Initialize Flutter project with recommended linting rules
- Set up Supabase project and environment configuration
- Configure CI/CD pipeline (GitHub Actions)
- Set up development, staging, production environments
- Dependencies: None
- Deliverables: Runnable app skeleton, Supabase project configured

**Stage 2: Core Architecture & Navigation**
- Implement Clean Architecture folder structure
- Set up Riverpod with code generation
- Configure go_router with route guards
- Create base repository/usecase/provider patterns
- Dependencies: Stage 1
- Deliverables: Navigation working, state management ready

**Sprint 1: Authentication (Weeks 3-4)**

**Stage 3: Authentication Backend**
- Set up Supabase Auth with email/password
- Create users table with RLS policies
- Implement user roles (employee, admin)
- Create database migrations
- Dependencies: Stage 2
- Deliverables: Auth API ready, database schema

**Stage 4: Authentication UI & Logic**
- Login/Register screens
- Auth state management with Riverpod
- Secure token storage
- Splash screen with auth check
- Password reset flow
- Dependencies: Stage 3
- Deliverables: Complete auth flow, users can log in/out

**Sprint 2: Employee Core Features (Weeks 5-7)**

**Stage 5: Check-In/Out Functionality**
- GPS location service integration
- Geofence validation logic
- Check-in/out UI with location display
- Active shift tracking
- Dependencies: Stage 4
- Deliverables: Employees can clock in/out

**Stage 6: Schedule Viewing (Employee)**
- Fetch assigned shifts from Supabase
- Calendar view (weekly/monthly)
- Shift details screen
- Local caching with Hive
- Dependencies: Stage 5
- Deliverables: Employees see their schedules

**Stage 7: Shift History & Profile**
- View past shifts and hours
- Personal profile management
- Avatar upload to Supabase Storage
- Edit personal information
- Dependencies: Stage 6
- Deliverables: Complete employee profile

**Sprint 3: Shift Requests (Weeks 8-9)**

**Stage 8: Request Creation (Employee)**
- Time-off request form
- Shift swap request UI
- Request validation logic
- Submit requests to backend
- Dependencies: Stage 7
- Deliverables: Employees can submit requests

**Stage 9: Request Management (Admin)**
- View pending requests dashboard
- Approve/deny workflow
- Conflict checking
- Notification to employees
- Dependencies: Stage 8
- Deliverables: Complete request approval cycle

**Sprint 4: Admin Features - Part 1 (Weeks 10-12)**

**Stage 10: Employee Management**
- List all employees
- Create/edit employee accounts
- Assign roles
- Set hourly rates
- Deactivate employees
- Dependencies: Stage 9
- Deliverables: Admin can manage workforce

**Stage 11: Shift Template Management**
- Create shift templates
- Define time ranges and breaks
- Set location requirements
- Assign required skills
- Dependencies: Stage 10
- Deliverables: Reusable shift templates

**Stage 12: Shift Scheduling Interface**
- Drag-and-drop scheduler UI
- Assign shifts to employees
- Conflict detection
- Bulk scheduling
- Copy/paste week schedules
- Dependencies: Stage 11
- Deliverables: Admin can create schedules

**Sprint 5: Real-time & Notifications (Weeks 13-14)**

**Stage 13: Push Notifications**
- FCM setup and configuration
- Notification permissions handling
- Notification types (shift assigned, request approved, reminders)
- Deep linking from notifications
- Dependencies: Stage 12
- Deliverables: Push notifications working

**Stage 14: Real-time Updates**
- Supabase Realtime integration
- Live attendance dashboard
- Auto-refresh on data changes
- Presence indicators
- Dependencies: Stage 13
- Deliverables: Real-time data synchronization

**Sprint 6: Advanced Features (Weeks 15-16)**

**Stage 15: Reporting & Analytics**
- Report generation UI
- Attendance reports
- Hours worked summaries
- PDF/CSV export
- Date range filtering
- Dependencies: Stage 14
- Deliverables: Comprehensive reporting system

**Stage 16: Localization**
- Set up ARB files (en, es, fr)
- Translate all UI strings
- Date/time formatting per locale
- Currency formatting
- RTL support consideration
- Dependencies: Stage 15
- Deliverables: Multi-language support

**Sprint 7: Polish & Launch Prep (Week 17+)**

**Stage 17: Offline Support & Performance**
- Implement offline queue
- Background sync service
- Optimize database queries
- Image caching
- App size optimization
- Performance profiling
- Dependencies: Stage 16
- Deliverables: Production-ready app

### 7.2 Critical Path Dependencies

```
Stage 1 → Stage 2 → Stage 3 → Stage 4
                              ↓
                         Stage 5 → Stage 6 → Stage 7 → Stage 8
                                                         ↓
                                                    Stage 9
                                                         ↓
                    Stage 10 → Stage 11 → Stage 12 → Stage 13
                                                         ↓
                                                    Stage 14
                                                         ↓
                                                    Stage 15
                                                         ↓
                                                    Stage 16
                                                         ↓
                                                    Stage 17
```

### 7.3 Milestone Checkpoints

**Milestone 1 (End of Sprint 1):** Authentication Complete
- Users can register, login, logout
- Role-based access working

**Milestone 2 (End of Sprint 2):** Employee MVP
- Employees can check in/out
- Employees see their schedules
- Basic profile management

**Milestone 3 (End of Sprint 3):** Request Workflow
- Complete shift request lifecycle
- Admin approval process

**Milestone 4 (End of Sprint 4):** Admin Platform
- Full scheduling capabilities
- Employee management
- Template system

**Milestone 5 (End of Sprint 5):** Real-time System
- Push notifications active
- Live updates working

**Milestone 6 (End of Sprint 6):** Feature Complete
- Reporting system
- Multi-language support

**Milestone 7 (End of Sprint 7):** Production Ready
- Offline support
- Performance optimized
- App store ready

---

## 8. Non-Functional Requirements

### 8.1 Performance Targets

| Metric | Target | Measurement |
|--------|--------|-------------|
| **App Launch Time** | < 2 seconds | Cold start to usable UI |
| **Check-in Response** | < 1 second | Button press to confirmation |
| **Schedule Load** | < 500ms | API call to rendered calendar |
| **Offline Check-in** | < 100ms | Queue action instantly |
| **Database Query** | < 200ms | 95th percentile |
| **Image Upload** | < 3 seconds | Profile photo (< 2MB) |
| **Report Generation** | < 5 seconds | Standard monthly report |
| **Frame Rate** | 60 FPS | Smooth animations |
| **Memory Usage** | < 200MB | Typical session |
| **Battery Impact** | < 5% per hour | Active use |

### 8.2 Offline Strategy

**Offline-First Approach:**

1. **Read Operations**
   - All data cached locally in Hive
   - Display cached data immediately
   - Background sync for fresh data
   - Show staleness indicator if data > 1 hour old

2. **Write Operations**
   - Queue writes locally with timestamps
   - Show optimistic UI updates
   - Sync queue processed when online
   - Conflict resolution strategy: last-write-wins with notification

3. **Critical Operations**
   - Check-in/out: Always queue, never block
   - Shift requests: Queue with user notification
   - Schedule changes (admin): Require online, show clear error

4. **Sync Strategy**
   - Automatic sync on app foreground
   - Manual pull-to-refresh
   - Background sync every 15 minutes (when permitted)
   - Sync status indicator in UI

### 8.3 Localization Approach

**Supported Languages (Initial):**
- English (en)
- Spanish (es)
- French (fr)

**Implementation:**
- Flutter's intl package with ARB files
- Automatic locale detection
- In-app language switcher
- Date/time formatting per locale
- Number and currency formatting
- Pluralization support
- Bidirectional text support (prepared for Arabic/Hebrew)

**Content Coverage:**
- All UI strings
- Error messages
- Notification text
- Email templates (backend)
- Report headers

### 8.4 Testing Strategy

**Testing Pyramid:**

```
                    /\
                   /  \     E2E Tests (10%)
                  /    \    - Critical user journeys
                 /------\   - Patrol/integration_test
                /        \
               /          \  Integration Tests (20%)
              /            \ - Widget tests with providers
             /              \- Repository tests with mocks
            /----------------\
           /                  \ Unit Tests (70%)
          /                    \- Business logic
         /______________________\- Use cases, validators
```

**Test Coverage Target:** 80% overall

**Testing Levels:**

1. **Unit Tests**
   - All use cases
   - All validators
   - Utility functions
   - Model serialization
   - Coverage: 90%+

2. **Widget Tests**
   - All screens render
   - User interactions
   - Error states
   - Loading states
   - Form validations
   - Coverage: 70%+

3. **Integration Tests**
   - Feature flows end-to-end
   - Repository interactions
   - Provider state changes
   - Coverage: 50%+

4. **E2E Tests**
   - Login → Check-in flow
   - Request submission flow
   - Admin scheduling flow
   - Run on: iOS simulator, Android emulator

**CI/CD Testing:**
- All PRs must pass unit + widget tests
- Integration tests run on develop branch
- E2E tests run nightly
- No merge without passing tests

### 8.5 Security Requirements

**Authentication & Authorization:**
- JWT tokens with 1-hour expiry
- Refresh token rotation
- Secure storage for credentials
- Biometric authentication option
- Auto-logout after 30 minutes inactivity
- Role-based access control (RBAC)

**Data Protection:**
- Row Level Security (RLS) on all tables
- Cross-organization data isolation
- Encrypted local storage for sensitive data
- HTTPS/WSS for all network traffic
- No sensitive data in logs

**API Security:**
- Rate limiting (Supabase built-in)
- Input validation and sanitization
- SQL injection prevention (parameterized queries)
- CSRF protection
- CORS configuration

**Compliance:**
- GDPR-ready (user data export/deletion)
- Data retention policies configurable
- Audit logging for admin actions
- Geolocation data privacy

### 8.6 Deployment Strategy

**Environment Setup:**

1. **Development**
   - Local Supabase instance (Docker)
   - Flutter debug builds
   - Hot reload enabled

2. **Staging**
   - Supabase staging project
   - Flutter profile builds
   - Internal TestFlight/Internal Testing
   - Pre-production data

3. **Production**
   - Supabase production project
   - Flutter release builds
   - App Store & Google Play
   - Production monitoring

**Release Process:**

1. **Internal Testing**
   - Developer testing on simulators/emulators
   - Unit/widget/integration tests pass
   - Code review approved

2. **Alpha Release**
   - Distributed via Firebase App Distribution
   - Internal team testing
   - 20-50 testers

3. **Beta Release**
   - TestFlight (iOS) / Internal Testing (Android)
   - External beta users
   - 100-500 testers
   - 2-week beta period

4. **Production Release**
   - Phased rollout (10% → 50% → 100%)
   - Monitor crash reports
   - Rollback plan ready

**Version Strategy:**
- Semantic versioning: MAJOR.MINOR.PATCH
- Breaking changes: Major version bump
- New features: Minor version bump
- Bug fixes: Patch version bump

**Monitoring:**
- Crash reporting: Firebase Crashlytics
- Analytics: Firebase Analytics
- Performance: Firebase Performance Monitoring
- Supabase dashboard for backend metrics

### 8.7 Scalability Considerations

**Current Scale (MVP):**
- 100-1,000 employees per organization
- 10-50 concurrent admins
- 100-500 concurrent check-ins

**Growth Scale (Year 1):**
- 10,000+ employees per organization
- 100+ concurrent admins
- 1,000+ concurrent check-ins

**Database Optimization:**
- Indexed foreign keys
- Composite indexes for common queries
- Partitioning large tables by organization
- Archive old data (> 2 years)

**Backend Scaling:**
- Supabase handles horizontal scaling automatically
- Edge function cold start optimization
- Connection pooling configured
- CDN for static assets

**Mobile Optimization:**
- Pagination for large lists (20 items per page)
- Lazy loading for images
- Virtual scrolling for long lists
- Incremental data loading

---

## 9. Security Considerations

### 9.1 Authentication Flow Detail

```
[User Enters Credentials]
          ↓
[Supabase Auth API]
  - Validate email format
  - Check password hash
  - Rate limit: 5 attempts per 15 min
          ↓
[Generate JWT Token]
  - Payload: user_id, role, org_id
  - Expiry: 1 hour
  - Algorithm: HS256
          ↓
[Generate Refresh Token]
  - Expiry: 30 days
  - Stored in secure_storage
          ↓
[Client Stores Tokens]
  - Access token: Memory (provider state)
  - Refresh token: flutter_secure_storage
          ↓
[API Requests]
  - Include: Authorization: Bearer {access_token}
  - Middleware: Verify JWT signature
  - Middleware: Check expiry
          ↓
[Token Expired?]
  YES → Use refresh token → Get new access token
  NO → Process request
```

### 9.2 Row Level Security Policies

**Example: scheduled_shifts table**

```sql
-- Employees can read their own shifts
CREATE POLICY "Employees view own shifts"
ON scheduled_shifts FOR SELECT
USING (
  auth.uid() = assigned_user_id
);

-- Admins can read all shifts in their organization
CREATE POLICY "Admins view org shifts"
ON scheduled_shifts FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM users
    WHERE users.id = auth.uid()
    AND users.role IN ('admin', 'manager')
    AND users.organization_id = scheduled_shifts.organization_id
  )
);

-- Only admins can create/update/delete shifts
CREATE POLICY "Admins manage shifts"
ON scheduled_shifts FOR ALL
USING (
  EXISTS (
    SELECT 1 FROM users
    WHERE users.id = auth.uid()
    AND users.role IN ('admin', 'manager')
    AND users.organization_id = scheduled_shifts.organization_id
  )
);
```

### 9.3 Data Validation

**Backend (Supabase Functions):**
- Check constraints on database columns
- Foreign key constraints
- Trigger validations for business rules
- Input sanitization in edge functions

**Frontend (Flutter):**
- Form validators for all inputs
- Email/phone format validation
- Date range validation
- Required field checks
- Character limits
- No SQL injection vectors (using prepared statements)

---

## 10. Appendices

### 10.1 Glossary

| Term | Definition |
|------|------------|
| **Check-in** | Employee records arrival at shift location |
| **Check-out** | Employee records departure from shift |
| **Geofence** | Virtual perimeter around physical location |
| **RLS** | Row Level Security - database access control |
| **JWT** | JSON Web Token - authentication token format |
| **FCM** | Firebase Cloud Messaging - push notifications |
| **Shift Template** | Reusable shift definition |
| **Scheduled Shift** | Assigned instance of a shift template |
| **Time Off Request** | Employee request for absence |
| **Shift Swap** | Employee requests to exchange shifts |

### 10.2 API Endpoints (Supabase Auto-generated)

**Base URL:** `https://{project-ref}.supabase.co/rest/v1/`

**Authentication:**
- Header: `apikey: {anon-key}` (public key)
- Header: `Authorization: Bearer {jwt}` (user token)

**Key Endpoints:**

```
GET    /users?select=*
GET    /users?id=eq.{user_id}
POST   /users
PATCH  /users?id=eq.{user_id}

GET    /scheduled_shifts?date=gte.{start}&date=lte.{end}
GET    /scheduled_shifts?assigned_user_id=eq.{user_id}
POST   /scheduled_shifts
PATCH  /scheduled_shifts?id=eq.{shift_id}

POST   /attendance_records
PATCH  /attendance_records?id=eq.{record_id}

GET    /shift_requests?status=eq.pending
POST   /shift_requests
PATCH  /shift_requests?id=eq.{request_id}

RPC    /assign_shift (custom logic)
RPC    /generate_report (complex query)
```

### 10.3 Environment Variables

**Flutter (.env)**
```
SUPABASE_URL=https://{project-ref}.supabase.co
SUPABASE_ANON_KEY={anon-key}
GOOGLE_MAPS_API_KEY={maps-key}
ENVIRONMENT=development|staging|production
```

**Supabase (Dashboard Secrets)**
```
FCM_SERVER_KEY={fcm-key}
GOOGLE_MAPS_API_KEY={maps-key}
SMTP_HOST={email-host}
SMTP_USER={email-user}
SMTP_PASSWORD={email-pass}
```

### 10.4 Third-Party Service Accounts

**Required:**
1. **Supabase Account** - Backend infrastructure
2. **Firebase Project** - FCM push notifications
3. **Google Cloud Project** - Maps API (geolocation)
4. **Apple Developer Account** - iOS distribution
5. **Google Play Console** - Android distribution

**Optional:**
6. **Sentry** - Error tracking (alternative to Crashlytics)
7. **Mixpanel** - Advanced analytics
8. **Twilio** - SMS notifications

### 10.5 Development Setup Checklist

**Prerequisites:**
- [ ] Flutter SDK 3.19+ installed
- [ ] Dart 3.3+ installed
- [ ] Android Studio with Android SDK
- [ ] Xcode (macOS only) for iOS
- [ ] VS Code with Flutter extension
- [ ] Git configured

**Project Setup:**
- [ ] Clone repository
- [ ] Run `flutter pub get`
- [ ] Create `.env` file with credentials
- [ ] Run `flutter pub run build_runner build`
- [ ] Set up Supabase local instance (optional)
- [ ] Run `flutter run` to verify setup

**Supabase Setup:**
- [ ] Create Supabase project
- [ ] Run database migrations
- [ ] Set up RLS policies
- [ ] Configure Auth providers
- [ ] Create Storage buckets
- [ ] Deploy Edge Functions
- [ ] Configure environment variables

### 10.6 Key Design Decisions

**1. Why Flutter over React Native?**
- Better performance (compiled to native)
- Consistent UI across platforms
- Strong typing with Dart
- Growing ecosystem
- Backed by Google

**2. Why Supabase over Firebase?**
- Open-source (no vendor lock-in)
- PostgreSQL (standard SQL)
- Row Level Security built-in
- Lower cost at scale
- Self-hosting option

**3. Why Riverpod over Bloc?**
- Less boilerplate with code generation
- Better testability (easy overrides)
- AsyncValue simplifies loading/error states
- Compile-time safety
- Better DevTools

**4. Why Clean Architecture?**
- Testable business logic
- Platform-independent core
- Easy to swap implementations
- Clear separation of concerns
- Maintainable at scale

**5. Why Hive over SQLite?**
- Faster read/write for key-value
- No native dependencies
- Type-safe with adapters
- Smaller footprint
- Better Flutter integration

### 10.7 Risk Assessment & Mitigation

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| **Geolocation inaccuracy** | Medium | High | Set reasonable geofence radius (100m), allow manual override with admin approval |
| **Offline sync conflicts** | High | Medium | Last-write-wins with notification, display conflict UI for manual resolution |
| **Supabase downtime** | High | Low | Monitor status page, implement offline queue, cache critical data |
| **App store rejection** | Medium | Medium | Follow guidelines strictly, test on real devices, prepare detailed privacy policy |
| **Performance on low-end devices** | Medium | Medium | Test on budget Android devices, optimize images, lazy loading |
| **Data migration issues** | High | Low | Test migrations on staging, backup before production, rollback plan |
| **Push notification not received** | Medium | High | Implement in-app notifications, show visual indicators, polling fallback |
| **Timezone handling errors** | Low | High | Store all times in UTC, convert to local timezone in UI, thorough testing |

### 10.8 Success Metrics

**Product Metrics:**
- Daily Active Users (DAU) / Monthly Active Users (MAU) ratio > 0.5
- Average check-in time < 30 seconds
- Schedule adherence rate > 95%
- Request approval time < 24 hours
- App rating > 4.5 stars

**Technical Metrics:**
- App crash rate < 0.5%
- API error rate < 1%
- Test coverage > 80%
- Build success rate > 95%
- Average API response time < 500ms

**Business Metrics:**
- Reduced administrative time by 60%
- Payroll processing time reduced by 50%
- Schedule conflict rate < 5%
- Employee adoption rate > 90%

---

## Document Review & Sign-off

**Prepared by:** Development Team  
**Review Status:** Complete  
**Next Steps:** Begin Stage 1 (Project Setup)  

**Open Questions Resolved:**
- ✅ State management choice finalized (Riverpod)
- ✅ Navigation solution selected (go_router)
- ✅ Database schema designed
- ✅ Roadmap aligned with 17 stages
- ✅ All major architectural decisions justified

**No TODO placeholders remaining - document is implementation-ready.**

---

*End of Architecture Document*
