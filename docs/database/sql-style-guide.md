# Руководство по стилю SQL

## Общие принципы

Этот документ определяет стандарты написания SQL-кода для проекта ShiftTracker. Следование этим правилам обеспечивает согласованность и читаемость кода.

## Соглашения об именовании

### Таблицы
- **Формат**: `snake_case`, множественное число
- **Примеры**: `users`, `scheduled_shifts`, `shift_checkins`

### Колонки
- **Формат**: `snake_case`
- **Примеры**: `created_at`, `full_name`, `organization_id`

### Первичные ключи
- **Имя**: Всегда `id`
- **Тип**: `UUID PRIMARY KEY DEFAULT gen_random_uuid()`

### Внешние ключи
- **Формат**: `{entity}_id`
- **Примеры**: `user_id`, `organization_id`, `store_id`

### Индексы
- **Формат**: `idx_{table}_{columns}`
- **Примеры**: `idx_users_organization_id`, `idx_shifts_user_date`

### Ограничения
- **Формат**: `{table}_{column}_{type}`
- **Примеры**: `users_email_check`, `shifts_no_overlap`

### Типы перечислений (ENUM)
- **Формат**: `snake_case`, единственное число
- **Примеры**: `user_role`, `shift_status`, `request_type`

### Функции и триггеры
- **Функции**: `snake_case` с глаголом
- **Триггеры**: `{action}_{table}_{event}`
- **Примеры**: `update_updated_at_column()`, `update_users_updated_at`

## Форматирование кода

### Ключевые слова SQL
- **Регистр**: ЗАГЛАВНЫЕ БУКВЫ
- **Примеры**: `SELECT`, `CREATE TABLE`, `WHERE`, `AND`

```sql
-- ✅ Правильно
SELECT id, name FROM users WHERE is_active = TRUE;

-- ❌ Неправильно
select id, name from users where is_active = true;
```

### Отступы
- **Стандарт**: 2 пробела (не табы)
- **Вложенность**: Каждый уровень добавляет 2 пробела

```sql
-- ✅ Правильно
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  full_name TEXT NOT NULL,
  
  CONSTRAINT users_email_check CHECK (email ~* '^[A-Za-z0-9._%+-]+@')
);

-- ❌ Неправильно (табы, неравномерные отступы)
CREATE TABLE users (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	  email TEXT UNIQUE NOT NULL,
	full_name TEXT NOT NULL
);
```

### Разрывы строк
- **Каждая колонка на новой строке** в определениях таблиц
- **Ограничения (CONSTRAINT)** на отдельных строках
- **Пустая строка** между логическими блоками

```sql
-- ✅ Правильно
CREATE TABLE scheduled_shifts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id),
  user_id UUID NOT NULL REFERENCES users(id),
  shift_date DATE NOT NULL,
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  status shift_status NOT NULL DEFAULT 'scheduled',
  
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  
  CONSTRAINT shifts_time_check CHECK (end_time > start_time)
);
```

### Запятые
- **Положение**: В начале строки для колонок (leading comma)
- **Исключение**: В конце строки для простых списков

```sql
-- ✅ Правильно (для сложных запросов)
SELECT
  u.id
  , u.full_name
  , u.email
  , s.name AS store_name
FROM users u
LEFT JOIN stores s ON u.store_id = s.id;

-- ✅ Также правильно (для простых списков)
CREATE TABLE example (
  id UUID,
  name TEXT,
  created_at TIMESTAMPTZ
);
```

## Комментарии

### Разделители секций
```sql
-- =====================================================
-- ENUMERATION TYPES
-- =====================================================
```

### Комментарии к таблицам
```sql
-- Organizations (multi-tenant root)
CREATE TABLE organizations (
  ...
);
```

### Комментарии к колонкам
```sql
CREATE TABLE users (
  id UUID PRIMARY KEY,
  email TEXT UNIQUE NOT NULL,  -- Email address (unique globally)
  role user_role NOT NULL DEFAULT 'employee',  -- Access role
  ...
);
```

### Inline-комментарии
- Используйте `--` для однострочных комментариев
- Используйте `/* */` для многострочных комментариев

```sql
-- Это однострочный комментарий

/*
Это многострочный комментарий
для более подробных пояснений
*/
```

## Типы данных

### UUID
```sql
id UUID PRIMARY KEY DEFAULT gen_random_uuid()
```

### Текст
```sql
name TEXT NOT NULL              -- Неограниченный текст
code TEXT                       -- Опциональное текстовое поле
email TEXT UNIQUE NOT NULL      -- Уникальный текст
```

### Числа
```sql
hourly_rate DECIMAL(10, 2)      -- Деньги: DECIMAL с точностью
age INT                         -- Целые числа: INT
radius_meters INT NOT NULL      -- Целые числа с NOT NULL
total_hours DECIMAL(5, 2)       -- Часы с десятичными долями
```

### Даты и время
```sql
shift_date DATE NOT NULL              -- Только дата
start_time TIME NOT NULL              -- Только время
created_at TIMESTAMPTZ NOT NULL       -- Дата и время с timezone
updated_at TIMESTAMPTZ DEFAULT NOW()  -- С значением по умолчанию
```

### Boolean
```sql
is_active BOOLEAN NOT NULL DEFAULT TRUE
is_deleted BOOLEAN DEFAULT FALSE
```

### JSONB
```sql
settings JSONB NOT NULL DEFAULT '{}'::jsonb
data JSONB
```

### Enum
```sql
role user_role NOT NULL DEFAULT 'employee'
status shift_status NOT NULL
```

## Ограничения

### CHECK constraints
```sql
CONSTRAINT users_email_check CHECK (email ~* '^[A-Za-z0-9._%+-]+@'),
CONSTRAINT users_hourly_rate_check CHECK (hourly_rate >= 0),
CONSTRAINT shifts_time_check CHECK (end_time > start_time)
```

### UNIQUE constraints
```sql
email TEXT UNIQUE NOT NULL,  -- Inline unique
CONSTRAINT shifts_no_overlap UNIQUE (user_id, shift_date, start_time)  -- Named unique
```

### Foreign key constraints
```sql
-- Inline
organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,

-- Named (для сложных случаев)
ALTER TABLE stores ADD CONSTRAINT stores_manager_id_fkey 
  FOREIGN KEY (manager_id) REFERENCES users(id) ON DELETE SET NULL;
```

## Индексы

### Простые индексы
```sql
CREATE INDEX idx_users_organization_id ON users(organization_id);
CREATE INDEX idx_users_email ON users(email);
```

### Составные индексы
```sql
CREATE INDEX idx_shifts_user_date ON scheduled_shifts(user_id, shift_date DESC);
CREATE INDEX idx_shifts_org_status ON scheduled_shifts(organization_id, status, shift_date);
```

### Частичные индексы
```sql
CREATE INDEX idx_notifications_user_unread 
  ON notifications(user_id, created_at DESC) 
  WHERE read_at IS NULL;
```

### Пространственные индексы (GIST)
```sql
CREATE INDEX idx_stores_coordinates 
  ON stores USING GIST(ll_to_earth(latitude, longitude));
```

## Миграции

### Именование файлов
- **Формат**: `YYYYMMDDHHMMSS_description.sql`
- **Примеры**: 
  - `20251028141137_init_schema.sql`
  - `20251028141302_seed_initial_data.sql`
  - `20251029120000_add_reports_table.sql`

### Структура миграции
```sql
-- Заголовок с описанием
-- =====================================================
-- MIGRATION: Add reports table
-- =====================================================
-- Purpose: Add functionality for generating shift reports
-- Date: 2024-10-29

-- Создание таблицы
CREATE TABLE reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id),
  report_type TEXT NOT NULL,
  generated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  data JSONB NOT NULL
);

-- Создание индексов
CREATE INDEX idx_reports_organization ON reports(organization_id);
CREATE INDEX idx_reports_generated ON reports(generated_at DESC);

-- Включение RLS
ALTER TABLE reports ENABLE ROW LEVEL SECURITY;

-- Создание политик RLS
CREATE POLICY "Admins can view reports"
  ON reports FOR SELECT
  USING (organization_id = auth.user_organization_id() AND auth.user_role() = 'admin');
```

### Откат миграции
Для критических миграций создавайте файл отката:
- `20251029120000_add_reports_table.sql`
- `20251029120000_rollback_add_reports_table.sql`

```sql
-- Откат миграции
DROP TABLE IF EXISTS reports CASCADE;
```

## Триггеры и функции

### Функции
```sql
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
```

### Триггеры
```sql
CREATE TRIGGER update_users_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

## Row Level Security (RLS)

### Включение RLS
```sql
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
```

### Политики
```sql
-- Политика для чтения
CREATE POLICY "Users can view their organization"
  ON users FOR SELECT
  USING (organization_id = auth.user_organization_id());

-- Политика для обновления
CREATE POLICY "Users can update their own profile"
  ON users FOR UPDATE
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

-- Политика для всех операций
CREATE POLICY "Admins can manage all users"
  ON users FOR ALL
  USING (organization_id = auth.user_organization_id() AND auth.user_role() = 'admin')
  WITH CHECK (organization_id = auth.user_organization_id() AND auth.user_role() = 'admin');
```

## Начальные данные (Seeding)

### Идемпотентность
Всегда используйте `ON CONFLICT` для возможности повторного выполнения:

```sql
INSERT INTO organizations (id, name, slug)
VALUES (
  '00000000-0000-0000-0000-000000000001'::UUID,
  'Demo Organization',
  'demo-org'
)
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  slug = EXCLUDED.slug,
  updated_at = NOW();
```

### Фиксированные UUID
Для seed-данных используйте предсказуемые UUID:
```sql
'00000000-0000-0000-0000-000000000001'::UUID  -- Organization
'00000000-0000-0000-0000-000000000011'::UUID  -- Store 1
'00000000-0000-0000-0000-000000000012'::UUID  -- Store 2
'00000000-0000-0000-0000-000000000021'::UUID  -- Template 1
```

## Инструменты для линтинга (опционально)

### sqlfluff
Python-based SQL linter с поддержкой PostgreSQL:

```bash
# Установка
pip install sqlfluff

# Проверка файла
sqlfluff lint supabase/migrations/20251028141137_init_schema.sql

# Автоисправление
sqlfluff fix supabase/migrations/20251028141137_init_schema.sql
```

### pg_format
PostgreSQL beautifier:

```bash
# Установка (macOS)
brew install pgformatter

# Форматирование файла
pg_format -i supabase/migrations/20251028141137_init_schema.sql
```

### VS Code расширения
- **PostgreSQL** (by Chris Kolkman)
- **SQLTools** - SQL database manager
- **SQL Formatter** - Format SQL queries

## Проверка перед коммитом

### Чек-лист
- [ ] Все ключевые слова SQL в ЗАГЛАВНЫХ БУКВАХ
- [ ] Отступы составляют 2 пробела (не табы)
- [ ] Все таблицы имеют `created_at` и `updated_at`
- [ ] Внешние ключи имеют правильные `ON DELETE` действия
- [ ] RLS включен на всех таблицах
- [ ] Индексы созданы для часто используемых колонок
- [ ] Seed-данные идемпотентны (ON CONFLICT)
- [ ] Комментарии добавлены для сложной логики
- [ ] Миграция протестирована локально (`supabase db reset`)

## Примеры

### Полный пример таблицы
```sql
-- Stores (physical work locations)
CREATE TABLE stores (
  -- Primary key
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- Foreign keys
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  manager_id UUID REFERENCES users(id) ON DELETE SET NULL,
  
  -- Basic information
  name TEXT NOT NULL,
  code TEXT,
  
  -- Address fields
  address TEXT NOT NULL,
  city TEXT NOT NULL,
  state TEXT,
  postal_code TEXT,
  country TEXT NOT NULL DEFAULT 'US',
  
  -- Geolocation
  latitude DECIMAL(10, 8) NOT NULL,
  longitude DECIMAL(11, 8) NOT NULL,
  geofence_radius_meters INT NOT NULL DEFAULT 100,
  
  -- Settings
  timezone TEXT NOT NULL DEFAULT 'UTC',
  phone TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  settings JSONB NOT NULL DEFAULT '{}'::jsonb,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  
  -- Constraints
  CONSTRAINT stores_name_check CHECK (LENGTH(name) >= 2),
  CONSTRAINT stores_latitude_check CHECK (latitude BETWEEN -90 AND 90),
  CONSTRAINT stores_longitude_check CHECK (longitude BETWEEN -180 AND 180),
  CONSTRAINT stores_geofence_check CHECK (geofence_radius_meters BETWEEN 10 AND 1000)
);

-- Indexes
CREATE INDEX idx_stores_organization_id ON stores(organization_id);
CREATE INDEX idx_stores_org_active ON stores(organization_id, is_active);
CREATE INDEX idx_stores_manager_id ON stores(manager_id);
CREATE INDEX idx_stores_coordinates ON stores USING GIST(ll_to_earth(latitude, longitude));

-- Trigger
CREATE TRIGGER update_stores_updated_at
  BEFORE UPDATE ON stores
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- RLS
ALTER TABLE stores ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view stores in their organization"
  ON stores FOR SELECT
  USING (organization_id = auth.user_organization_id());
```

## Полезные ссылки

- [PostgreSQL Style Guide](https://www.postgresql.org/docs/current/sql-syntax.html)
- [SQL Style Guide by Simon Holywell](https://www.sqlstyle.guide/)
- [Modern SQL Style Guide](https://www.sql-style-guide.com/)
- [Supabase Database Documentation](https://supabase.com/docs/guides/database)

---

**Версия:** 1.0  
**Последнее обновление:** 2024
