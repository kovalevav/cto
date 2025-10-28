# ShiftTracker

Система управления сменами сотрудников с отслеживанием времени, геолокацией и управлением графиком работы.

## 🚀 Возможности

- 📅 **Управление графиком смен** - Создание и назначение смен сотрудникам
- ✅ **Отметки о приходе/уходе** - Автоматическое отслеживание рабочего времени
- 📍 **Геолокация** - Проверка местоположения при отметках через геозоны
- 🔔 **Уведомления** - Push-уведомления о назначенных сменах и изменениях
- 📊 **Отчёты** - Аналитика посещаемости и отработанного времени
- 👥 **Управление персоналом** - Multi-tenant архитектура для нескольких организаций
- 🔒 **Безопасность** - Row Level Security (RLS) на всех таблицах

## 📋 Содержание

- [Быстрый старт](#быстрый-старт)
- [Документация](#документация)
- [Структура проекта](#структура-проекта)
- [Технологии](#технологии)
- [Разработка](#разработка)
- [Развёртывание](#развёртывание)

## 🏁 Быстрый старт

### Предварительные требования

- Docker Desktop
- Supabase CLI
- Git

### Установка

1. **Клонируйте репозиторий:**
   ```bash
   git clone <repository-url>
   cd shifttracker
   ```

2. **Настройте переменные окружения:**
   ```bash
   cp .env.example .env
   ```

3. **Запустите локальный Supabase:**
   ```bash
   supabase start
   ```

4. **Скопируйте учётные данные:**
   После запуска Supabase CLI выведет учётные данные. Скопируйте их в файл `.env`:
   ```env
   SUPABASE_URL=http://localhost:54321
   SUPABASE_ANON_KEY=<your-anon-key>
   DATABASE_URL=postgresql://postgres:postgres@localhost:54322/postgres
   ```

5. **Откройте Supabase Studio:**
   ```
   http://localhost:54323
   ```

### База данных готова! 🎉

Схема базы данных, индексы, триггеры и начальные данные уже применены автоматически.

## 📚 Документация

### База данных

- **[Руководство по настройке БД](docs/database/setup.md)** - Полное руководство на русском языке
- **[Спецификация схемы](docs/database/schema-spec.md)** - Детальное описание всех таблиц
- **[ERD диаграмма](docs/database/schema-erd.md)** - Визуализация отношений между таблицами
- **[Общая документация БД](docs/database/README.md)** - Обзор архитектуры базы данных

### Архитектура

- **[Архитектура приложения](docs/architecture.md)** - Общая архитектура системы

## 📁 Структура проекта

```
shifttracker/
├── docs/                           # Документация
│   ├── architecture.md            # Архитектура системы
│   └── database/                  # Документация БД
│       ├── README.md              # Обзор
│       ├── setup.md               # Руководство по настройке (RU)
│       ├── schema-spec.md         # Спецификация схемы
│       └── schema-erd.md          # ERD диаграмма
│
├── supabase/                       # Конфигурация Supabase
│   ├── config.toml                # Настройки проекта
│   └── migrations/                # SQL миграции
│       ├── 20251028141137_init_schema.sql
│       └── 20251028141302_seed_initial_data.sql
│
├── .env.example                    # Пример конфигурации (с комментариями RU)
├── .gitignore                      # Игнорируемые файлы
└── README.md                       # Этот файл
```

## 🛠 Технологии

### Backend (Supabase)

- **PostgreSQL 15+** - Реляционная база данных
- **PostgREST** - Автоматический REST API
- **Supabase Auth** - JWT-аутентификация
- **Supabase Storage** - Хранилище файлов
- **Supabase Realtime** - WebSocket обновления в реальном времени

### Расширения PostgreSQL

- **uuid-ossp** - Генерация UUID
- **cube** & **earthdistance** - Геолокационные расчёты для геозон
- **RLS (Row Level Security)** - Безопасность на уровне строк

### База данных

Схема включает:
- 🏢 **Organizations** - Организации (multi-tenant)
- 🏪 **Stores** - Магазины с геозонами
- 👥 **Users** - Пользователи (сотрудники, менеджеры, администраторы)
- 📋 **Shift Templates** - Шаблоны смен
- 📅 **Scheduled Shifts** - Запланированные смены
- ✅ **Shift Check-ins** - Отметки о приходе/уходе
- 📝 **Shift Requests** - Запросы на изменения (отпуск, обмен смен)
- 🔔 **Notifications** - Уведомления
- 📱 **Device Tokens** - Токены для push-уведомлений
- 📜 **Audit Logs** - Логи аудита

## 💻 Разработка

### Типичные команды

```bash
# Запустить локальную БД
supabase start

# Остановить локальную БД
supabase stop

# Открыть Supabase Studio
supabase studio

# Подключиться к БД через psql
supabase db psql

# Создать новую миграцию
supabase migration new <migration_name>

# Применить миграции
supabase db reset

# Посмотреть статус
supabase status
```

### Работа с миграциями

1. **Создайте новую миграцию:**
   ```bash
   supabase migration new add_new_feature
   ```

2. **Напишите SQL в созданном файле:**
   ```sql
   -- supabase/migrations/[timestamp]_add_new_feature.sql
   CREATE TABLE my_table (...);
   ```

3. **Примените миграцию локально:**
   ```bash
   supabase db reset
   ```

4. **Протестируйте изменения через Supabase Studio:**
   ```
   http://localhost:54323
   ```

### Начальные данные

После запуска `supabase start` автоматически создаются:
- ✅ Демо-организация
- ✅ 2 примера магазинов (Москва, Санкт-Петербург)
- ✅ 5 шаблонов смен (утренняя, дневная, вечерняя, ночная, сокращённая)

Для очистки тестовых данных:
```sql
SELECT clean_seed_data();
```

## 🚀 Развёртывание

### Supabase Cloud

1. **Создайте проект на https://supabase.com**

2. **Свяжите локальный проект:**
   ```bash
   supabase login
   supabase link --project-ref <your-project-id>
   ```

3. **Примените миграции:**
   ```bash
   supabase db push
   ```

4. **Обновите переменные окружения:**
   Скопируйте учётные данные из Supabase Dashboard → Settings → API

### Переменные окружения для продакшена

```env
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=<your-production-anon-key>
SUPABASE_SERVICE_ROLE_KEY=<your-service-role-key>
JWT_SECRET=<your-jwt-secret>
```

## 📖 Полезные ссылки

- [Документация Supabase](https://supabase.com/docs)
- [PostgreSQL Документация](https://www.postgresql.org/docs/)
- [Supabase CLI Справка](https://supabase.com/docs/reference/cli)
- [PostGIS Документация](https://postgis.net/documentation/)

## 🤝 Вклад в проект

1. Создайте feature branch (`git checkout -b feature/amazing-feature`)
2. Закоммитьте изменения (`git commit -m 'Add amazing feature'`)
3. Запушьте в branch (`git push origin feature/amazing-feature`)
4. Откройте Pull Request

## 📄 Лицензия

См. файл [LICENSE](LICENSE) для деталей.

---

**Версия:** 1.0  
**Статус:** ✅ Готово к разработке  
**База данных:** ✅ Настроена и готова к использованию
