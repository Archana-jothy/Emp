
## Tech Stack

- **Backend:** Single-file plain PHP REST API ([backend/api.php](backend/api.php)) using **PDO PostgreSQL** (`pdo_pgsql`)
- **Database:** PostgreSQL (`postgres` database on `localhost:5432`, table `"Emp"`)
- **Frontend:** Flutter (**Android Emulator + Chrome Web**) using **GetX** state management

## Project Structure

```text
d:\Emp\
├── backend\
│   ├── api.php          # Single-file PHP CRUD API + auto column mapping + tenure/highlight calculation
│   └── setup_emp.sql    # Optional reference SQL to inspect or create/seed the "Emp" table
├── frontend\
│   ├── pubspec.yaml     # Dependencies: get, http, intl
│   └── lib\
│       ├── main.dart
│       ├── app\
│       │   ├── routes\app_routes.dart
│       │   └── theme\app_theme.dart
│       ├── config\api_config.dart
│       ├── data\
│       │   ├── models\employee_model.dart
│       │   └── services\employee_api_service.dart
│       └── modules\employees\
│           ├── employee_binding.dart
│           ├── employee_controller.dart
│           ├── employee_form_dialog.dart
│           └── employee_list_view.dart
└── README.md
```

## Highlighting Rule

An employee card is highlighted in **green** if and only if:

1. The employee is **Active** (`is_active = true`, or status equivalent such as `1` / `'Active'`)
2. The employee has completed **strictly more than 5 years** since their `joining_date` (`today > joining_date + 5 years`)

This rule is calculated on the PHP server (`is_highlighted`, `years_completed`, `months_completed`, `over_five_years`) and also mirrored in the Flutter `Employee` model for immediate visual consistency.

---

## 1. PostgreSQL Setup (`Emp` Table)

By default, [backend/api.php](backend/api.php) connects to:

- Host: `127.0.0.1` (`DB_HOST`)
- Port: `5433` (`DB_PORT`) — PostgreSQL 19 (`postgresql-x64-19`)
- Database: `postgres` (`DB_NAME`)
- User: `postgres` (`DB_USER`)
- Password: `postgres` (`DB_PASS` — **update this or set the `DB_PASS` environment variable**)
- Schema / Table: `public."Emp"` (`DB_SCHEMA` / `DB_TABLE`)

### Existing `Emp` Table Auto-Detection

`backend/api.php` queries PostgreSQL `information_schema.columns` automatically, so it supports common naming variations:

| Logical Field | Auto-Detected Column Names |
| --- | --- |
| `id` | `id`, `emp_id`, `empid`, `employee_id`, `emp_no`, `empno` |
| `name` | `name`, `emp_name`, `empname`, `full_name`, `fullname`, `employee_name`, `ename` |
| `email` | `email`, `emp_email`, `email_id`, `mail` |
| `department` | `department`, `dept`, `dept_name`, `emp_dept`, `team` |
| `designation` | `designation`, `role`, `position`, `job_title`, `title`, `job` |
| `salary` | `salary`, `sal`, `pay`, `ctc` |
| `joining_date` | `joining_date`, `join_date`, `hire_date`, `hiredate`, `date_of_joining`, `doj`, `start_date`, `created_at` |
| `is_active` | `is_active`, `active`, `status`, `emp_status`, `employment_status` |

If your table uses different column names, set them in `$COLUMN_OVERRIDES` near the top of [backend/api.php](backend/api.php).

### Optional: Create / Seed Sample Data

If you want test data covering all 4 states (including a 5-year exact-boundary case):

```powershell
& "C:\Program Files\PostgreSQL\19\bin\psql.exe" -h 127.0.0.1 -p 5433 -U postgres -d postgres -f d:\Emp\backend\setup_emp.sql
```

---

## 2. Backend Setup (Single-File PHP API)

> **Note:** On this machine, PostgreSQL 19 (`C:\Program Files\PostgreSQL\19\bin\psql.exe`) and Flutter (`C:\src\flutter\bin\flutter.bat`) are installed, but **PHP was not found in `PATH`**.

### Installing PHP on Windows

1. Install PHP (e.g., `winget install PHP.PHP.8.3` or download the Thread-Safe zip from `https://windows.php.net/download/`).
2. Edit `php.ini` and enable both PostgreSQL extensions:
   ```ini
   extension_dir = "ext"
   extension=pdo_pgsql
   extension=pgsql
   ```
3. Verify:
   ```powershell
   php -m | Select-String pgsql
   ```

### Start the PHP Server

Bind to `0.0.0.0` so both Chrome (`localhost:8000`) and Android Emulator (`10.0.2.2:8000`) can reach it:

```powershell
cd d:\Emp
$env:DB_PASS = "YOUR_POSTGRES_PASSWORD"
php -S 0.0.0.0:8000 -t backend
```

### Verify Connection & Auto-Detected Columns

Open in browser or run:

```powershell
curl "http://localhost:8000/api.php?action=health"
```

### Manager Login (Demo Account)

The backend auto-creates `managers` and `manager_sessions` tables in PostgreSQL (passwords hashed with `password_hash()` and sessions stored as SHA-256 token hashes):

- **Email:** `manager@company.com`
- **Password:** `password123`

All employee endpoints require `Authorization: Bearer <token>`.

### API Endpoints

| Method | Endpoint | Description |
| --- | --- | --- |
| `POST` | `/api.php?action=login` | Manager login; returns Bearer token + manager profile |
| `GET` | `/api.php?action=me` | Returns authenticated manager profile (Bearer token) |
| `POST` | `/api.php?action=logout` | Revokes current session token |
| `GET` | `/api.php?action=health` | Checks DB connection & prints detected `Emp` columns (public) |
| `GET` | `/api.php` | Returns all employees + KPI summary (Bearer token) |
| `GET` | `/api.php?id=1` | Returns one employee (Bearer token) |
| `POST` | `/api.php` | Adds a new employee (Bearer token) |
| `PUT` | `/api.php?id=1` | Updates an employee (Bearer token) |
| `PATCH` | `/api.php?id=1` | Partially updates (e.g. toggles `is_active`, Bearer token) |
| `DELETE` | `/api.php?id=1` | Deletes an employee (Bearer token) |

---

## 3. Frontend Setup (Flutter + GetX)

```powershell
cd d:\Emp\frontend
flutter pub get
```

### Run on Chrome (Web)

```powershell
flutter run -d chrome
```

Connects automatically to `http://localhost:8000/api.php`.

### Run on Android Emulator

```powershell
flutter run -d emulator-5554
```

Connects automatically to `http://10.0.2.2:8000/api.php`.

### Override API URL (Optional — e.g. Physical Phone)

```powershell
flutter run --dart-define=API_URL=http://192.168.1.10:8000/api.php
```

You can also tap the **Settings (gear) icon** inside the app bar to change the API URL live without rebuilding.
