# Руководство по настройке базы данных Supabase

## Оглавление

1. [Введение](#введение)
2. [Предварительные требования](#предварительные-требования)
3. [Локальная разработка](#локальная-разработка)
4. [Настройка удалённого проекта](#настройка-удалённого-проекта)
5. [Миграции базы данных](#миграции-базы-данных)
6. [Начальные данные (Seeding)](#начальные-данные-seeding)
7. [Переменные окружения](#переменные-окружения)
8. [Типичные команды](#типичные-команды)
9. [Устранение неполадок](#устранение-неполадок)
10. [Структура проекта](#структура-проекта)

---

## Введение

Этот документ описывает настройку и управление базой данных Supabase для проекта ShiftTracker. База данных использует PostgreSQL 15+ с расширениями PostGIS для геолокации и полной поддержкой Row Level Security (RLS).

### Основные возможности

- 📊 **Полная схема базы данных** с таблицами, индексами и ограничениями
- 🔒 **Row Level Security (RLS)** на всех таблицах для безопасности данных
- 📍 **Поддержка геозон** с использованием PostGIS для проверки местоположения
- 🔄 **Миграции с версионированием** для воспроизводимого развёртывания
- 🌱 **Скрипты начальных данных** для быстрого старта разработки
- ⚡ **Оптимизированные индексы** для высокой производительности

---

## Предварительные требования

### Необходимое программное обеспечение

1. **Docker Desktop** (для локальной разработки)
   - Скачать: https://www.docker.com/products/docker-desktop
   - Минимальная версия: 20.10+

2. **Supabase CLI**
   - Установка на macOS/Linux:
     ```bash
     brew install supabase/tap/supabase
     ```
   - Установка на Windows:
     ```bash
     scoop bucket add supabase https://github.com/supabase/scoop-bucket.git
     scoop install supabase
     ```
   - Альтернативный способ (все платформы):
     ```bash
     npm install -g supabase
     ```

3. **Git**
   - Для управления версиями и клонирования репозитория

### Проверка установки

Убедитесь, что все инструменты установлены корректно:

```bash
# Проверка Docker
docker --version
# Ожидаемый вывод: Docker version 20.10+

# Проверка Supabase CLI
supabase --version
# Ожидаемый вывод: supabase version 1.0+

# Проверка Git
git --version
# Ожидаемый вывод: git version 2.0+
```

---

## Локальная разработка

### Шаг 1: Клонирование репозитория

```bash
git clone <repository-url>
cd shifttracker
```

### Шаг 2: Запуск локального Supabase

Команда `supabase start` запускает локальные контейнеры Docker с полным стеком Supabase:

```bash
supabase start
```

**Что происходит:**
- Запускается PostgreSQL 15 с расширениями
- Запускается PostgREST API сервер
- Запускается GoTrue (аутентификация)
- Запускается Storage API
- Запускается Realtime сервер
- Применяются все существующие миграции

**Первый запуск может занять несколько минут** для загрузки Docker образов.

### Шаг 3: Получение учётных данных

После успешного запуска Supabase CLI выведет учётные данные:

```
Started supabase local development setup.

         API URL: http://localhost:54321
          DB URL: postgresql://postgres:postgres@localhost:54322/postgres
      Studio URL: http://localhost:54323
    Inbucket URL: http://localhost:54324
        anon key: eyJh...
service_role key: eyJh...
```

**Сохраните эти данные** - они понадобятся для настройки приложения.

### Шаг 4: Доступ к Supabase Studio

Откройте веб-браузер и перейдите по адресу:

```
http://localhost:54323
```

Supabase Studio предоставляет графический интерфейс для:
- Просмотра таблиц и данных
- Выполнения SQL-запросов
- Управления аутентификацией
- Просмотра логов
- Настройки Storage

### Шаг 5: Создание файла конфигурации

Скопируйте файл с примером конфигурации:

```bash
cp .env.example .env
```

Отредактируйте файл `.env` и заполните значения из вывода `supabase start`:

```env
SUPABASE_URL=http://localhost:54321
SUPABASE_ANON_KEY=<your-anon-key-from-supabase-start>
SUPABASE_SERVICE_ROLE_KEY=<your-service-role-key>
DATABASE_URL=postgresql://postgres:postgres@localhost:54322/postgres
```

---

## Настройка удалённого проекта

### Создание проекта на Supabase.com

1. Перейдите на https://supabase.com
2. Войдите или создайте аккаунт
3. Нажмите "New Project"
4. Заполните форму:
   - **Name**: ShiftTracker
   - **Database Password**: (создайте надёжный пароль)
   - **Region**: выберите ближайший регион (например, Europe-Frankfurt)
   - **Pricing Plan**: выберите подходящий план
5. Нажмите "Create new project"

**Проект будет создан в течение 2-3 минут.**

### Связывание локального проекта с удалённым

```bash
# Войдите в Supabase CLI
supabase login

# Свяжите проект
supabase link --project-ref <project-id>
```

Где `<project-id>` - это идентификатор из URL вашего проекта:
```
https://app.supabase.com/project/<project-id>
```

### Применение миграций к удалённому проекту

```bash
# Проверьте статус миграций
supabase db diff --linked

# Примените миграции
supabase db push
```

---

## Миграции базы данных

### Структура миграций

Все миграции находятся в директории `supabase/migrations/`:

```
supabase/migrations/
├── 20251028141137_init_schema.sql      # Основная схема БД
└── 20251028141302_seed_initial_data.sql # Начальные данные
```

### Создание новой миграции

```bash
# Создайте новую пустую миграцию
supabase migration new <migration_name>

# Пример:
supabase migration new add_reports_table
```

Это создаст новый файл:
```
supabase/migrations/20251028150000_add_reports_table.sql
```

### Применение миграций

**Локально:**
```bash
# Применить все неприменённые миграции
supabase db reset

# Или только новые миграции
supabase migration up
```

**На удалённом проекте:**
```bash
supabase db push
```

### Откат миграций

```bash
# Откатить последнюю миграцию
supabase migration down

# Полный сброс (ВНИМАНИЕ: удаляет все данные!)
supabase db reset
```

### Проверка состояния миграций

```bash
# Список применённых миграций
supabase migration list

# Различия между локальной и удалённой БД
supabase db diff
```

---

## Начальные данные (Seeding)

### Автоматическое наполнение при запуске

Миграция `seed_initial_data.sql` автоматически применяется при `supabase start` и создаёт:

- ✅ Демо-организацию "Demo Organization"
- ✅ 2 примера магазинов (Москва и Санкт-Петербург)
- ✅ 5 шаблонов смен (утренняя, дневная, вечерняя, ночная, сокращённая)

### Идемпотентность

Все операции INSERT используют `ON CONFLICT DO UPDATE`, поэтому скрипт можно запускать многократно без ошибок.

### Ручное выполнение seed-скрипта

Если нужно повторно загрузить данные:

```bash
# Выполнить конкретную миграцию
supabase db reset

# Или выполнить SQL напрямую
psql $DATABASE_URL -f supabase/migrations/20251028141302_seed_initial_data.sql
```

### Очистка тестовых данных

Используйте функцию `clean_seed_data()`:

```sql
-- Через Supabase Studio или psql
SELECT clean_seed_data();
```

Это удалит все данные, созданные seed-скриптом.

### Создание пользователей

**Важно:** Пользователи не создаются в seed-скрипте, так как они требуют интеграции с Supabase Auth.

Создавайте пользователей через:

1. **Supabase Studio:**
   - Authentication → Users → Add User

2. **Supabase CLI:**
   ```bash
   supabase auth signup --email admin@demo.org --password yourpassword
   ```

3. **API приложения:**
   ```dart
   await supabase.auth.signUp(
     email: 'admin@demo.org',
     password: 'yourpassword',
   );
   ```

После создания пользователя добавьте запись в таблицу `users`:

```sql
INSERT INTO users (id, organization_id, email, full_name, role)
VALUES (
  '<auth-user-id>',
  '00000000-0000-0000-0000-000000000001',
  'admin@demo.org',
  'Администратор',
  'admin'
);
```

---

## Переменные окружения

### Обязательные переменные

| Переменная | Описание | Пример |
|-----------|----------|--------|
| `SUPABASE_URL` | URL проекта Supabase | `http://localhost:54321` |
| `SUPABASE_ANON_KEY` | Публичный анонимный ключ | `eyJhbGc...` |
| `DATABASE_URL` | URL подключения к БД | `postgresql://postgres:...` |

### Переменные для продакшена

| Переменная | Описание | Где найти |
|-----------|----------|----------|
| `SUPABASE_URL` | URL продакшен проекта | Project Settings → API |
| `SUPABASE_ANON_KEY` | Публичный ключ | Project Settings → API |
| `SUPABASE_SERVICE_ROLE_KEY` | Сервисный ключ (только сервер!) | Project Settings → API |
| `JWT_SECRET` | Секрет для JWT токенов | Project Settings → API |

### Дополнительные настройки

Полный список переменных см. в файле `.env.example` с подробными комментариями на русском языке.

**Категории переменных:**
- 🔐 Аутентификация и безопасность
- 📍 Настройки геозоны
- 📅 Параметры смен и графиков
- 📧 Email и уведомления
- 🔔 Push-уведомления (Firebase)
- 📁 Файловое хранилище
- 📊 Аудит и логирование

---

## Типичные команды

### Ежедневная работа

```bash
# Запустить локальную БД
supabase start

# Остановить локальную БД
supabase stop

# Перезапустить с полным сбросом
supabase db reset

# Посмотреть статус сервисов
supabase status

# Открыть Studio в браузере
supabase studio
```

### Работа с данными

```bash
# Подключиться к БД через psql
supabase db psql

# Выполнить SQL файл
psql $DATABASE_URL -f path/to/script.sql

# Сделать дамп базы данных
supabase db dump -f backup.sql

# Восстановить из дампа
psql $DATABASE_URL < backup.sql
```

### Разработка и тестирование

```bash
# Создать новую миграцию
supabase migration new my_feature

# Применить изменения локально
supabase db reset

# Сгенерировать типы TypeScript/Dart
supabase gen types typescript --local > lib/database.types.ts
```

### Развёртывание

```bash
# Проверить различия перед deploy
supabase db diff --linked

# Применить миграции на продакшен
supabase db push --linked

# Откатить изменения (если что-то пошло не так)
supabase migration down
```

---

## Устранение неполадок

### Проблема: Docker не запускается

**Симптомы:**
```
Error: Cannot connect to the Docker daemon
```

**Решение:**
1. Убедитесь, что Docker Desktop запущен
2. Проверьте статус: `docker ps`
3. Перезапустите Docker Desktop

### Проблема: Порты уже заняты

**Симптомы:**
```
Error: Port 54321 is already in use
```

**Решение:**
```bash
# Остановите все контейнеры Supabase
supabase stop

# Или освободите порт вручную
sudo lsof -ti:54321 | xargs kill -9
```

### Проблема: Миграции не применяются

**Симптомы:**
```
Error: migration failed
```

**Решение:**
```bash
# Проверьте логи
supabase status
docker logs supabase_db_shifttracker

# Полный сброс БД
supabase db reset
```

### Проблема: Ошибка RLS при запросах

**Симптомы:**
```
Error: new row violates row-level security policy
```

**Решение:**
- Убедитесь, что пользователь аутентифицирован
- Проверьте, что `auth.uid()` возвращает корректный ID
- Временно отключите RLS для отладки:
  ```sql
  ALTER TABLE table_name DISABLE ROW LEVEL SECURITY;
  ```

### Проблема: Геолокационные функции не работают

**Симптомы:**
```
ERROR: function ll_to_earth does not exist
```

**Решение:**
Убедитесь, что расширения установлены:
```sql
CREATE EXTENSION IF NOT EXISTS cube;
CREATE EXTENSION IF NOT EXISTS earthdistance;
```

### Получение помощи

1. **Логи локальной БД:**
   ```bash
   docker logs supabase_db_shifttracker
   ```

2. **Логи удалённого проекта:**
   - Откройте Supabase Dashboard
   - Перейдите в Logs → PostgreSQL

3. **Документация Supabase:**
   - https://supabase.com/docs

4. **Сообщество:**
   - Discord: https://discord.supabase.com
   - GitHub Issues: https://github.com/supabase/supabase/issues

---

## Структура проекта

### Схема базы данных

```
📊 База данных ShiftTracker
│
├── 🏢 organizations (организации)
│   └── Multi-tenant корневая таблица
│
├── 🏪 stores (магазины)
│   └── Физические локации с геозонами
│
├── 👥 users (пользователи)
│   └── Сотрудники, менеджеры, администраторы
│
├── 📋 shift_templates (шаблоны смен)
│   └── Переиспользуемые определения смен
│
├── 📅 scheduled_shifts (запланированные смены)
│   └── Назначенные смены сотрудникам
│
├── ✅ shift_checkins (отметки о приходе/уходе)
│   └── Фактическое время работы
│
├── 📝 shift_requests (запросы на изменения)
│   └── Отпуска, обмены сменами, изменения графика
│
├── 🔔 notifications (уведомления)
│   └── Внутренние уведомления приложения
│
├── 📱 device_tokens (токены устройств)
│   └── FCM токены для push-уведомлений
│
└── 📜 audit_logs (логи аудита)
    └── История действий для compliance
```

### Ключевые отношения

```
organizations (1) ──> (N) stores
organizations (1) ──> (N) users
stores (1) ──> (N) users (home store)
stores (1) ──> (N) scheduled_shifts
users (1) ──> (N) scheduled_shifts
scheduled_shifts (1) ──> (1) shift_checkins
users (1) ──> (N) shift_requests
users (1) ──> (N) notifications
```

### Типы перечислений (ENUM)

- `user_role`: employee, manager, admin
- `employment_type`: full_time, part_time, contractor, temporary
- `shift_status`: scheduled, in_progress, completed, cancelled, no_show, missed
- `checkin_status`: checked_in, checked_out, incomplete
- `request_type`: time_off, shift_swap, schedule_change, shift_coverage
- `request_status`: pending, approved, denied, cancelled, withdrawn
- `notification_type`: shift_assigned, shift_updated, shift_cancelled, и др.
- `device_platform`: ios, android, web

### Расширения PostgreSQL

- `uuid-ossp`: Генерация UUID
- `cube`: Многомерные кубы (для earthdistance)
- `earthdistance`: Расчёты геолокации

---

## Следующие шаги

После успешной настройки базы данных:

1. ✅ **Настройте аутентификацию** в приложении
2. ✅ **Создайте тестовых пользователей** через Supabase Studio
3. ✅ **Протестируйте RLS политики** с разными ролями
4. ✅ **Настройте геозоны** для ваших реальных магазинов
5. ✅ **Интегрируйте push-уведомления** через Firebase
6. ✅ **Настройте автоматические бэкапы** для продакшена

---

## Полезные ссылки

- 📚 [Основная документация проекта](../README.md)
- 📋 [Спецификация схемы БД](./schema-spec.md)
- 🗺️ [ERD диаграмма](./schema-erd.md)
- 🏗️ [Архитектура приложения](../architecture.md)
- 🌐 [Официальная документация Supabase](https://supabase.com/docs)
- 🐘 [Документация PostgreSQL](https://www.postgresql.org/docs/)

---

**Версия документа:** 1.0  
**Последнее обновление:** 2024  
**Статус:** ✅ Готово к использованию
