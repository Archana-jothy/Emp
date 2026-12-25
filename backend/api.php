<?php
/**
 * Employee Management System — Single-File PHP Backend (PostgreSQL via PDO)
 *
 * Endpoints (all handled in this single file):
 *   POST   /api.php?action=login    -> Manager login (returns Bearer token + manager profile)
 *   GET    /api.php?action=me       -> Get current logged-in manager (requires Bearer token)
 *   POST   /api.php?action=logout   -> Revoke current session token
 *   GET    /api.php?action=health   -> Check API + PostgreSQL connection + detected Emp table columns
 *   GET    /api.php                 -> List all employees (requires Bearer token)
 *   GET    /api.php?id={id}         -> Get a single employee by ID (requires Bearer token)
 *   POST   /api.php                 -> Create a new employee (requires Bearer token)
 *   PUT    /api.php?id={id}         -> Update an existing employee (requires Bearer token)
 *   PATCH  /api.php?id={id}         -> Toggle active status / partial update (requires Bearer token)
 *   DELETE /api.php?id={id}         -> Delete an employee (requires Bearer token)
 *
 * Quick Start:
 *   1. Update DB credentials below (or set DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASS env vars).
 *   2. Run: php -S 0.0.0.0:8000 -t backend
 *      (Use 0.0.0.0 so both Chrome via localhost:8000 and Android Emulator via 10.0.2.2:8000 can connect.)
 *   3. If your existing PostgreSQL `Emp` table uses different column names,
 *      this API auto-detects common column names using information_schema.columns.
 *      You can also pin exact column names in $COLUMN_MAP below.
 */

declare(strict_types=1);

// ---------------------------------------------------------------------------
// 1. CORS & Response Headers
// ---------------------------------------------------------------------------
header('Content-Type: application/json; charset=UTF-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// ---------------------------------------------------------------------------
// 2. Database Configuration (reads env vars first, falls back to local defaults)
// ---------------------------------------------------------------------------
$DB_CONFIG = [
    'host'     => getenv('DB_HOST') ?: '127.0.0.1',
    'port'     => getenv('DB_PORT') ?: '5433',
    'dbname'   => getenv('DB_NAME') ?: 'postgres',
    'user'     => getenv('DB_USER') ?: 'postgres',
    'password' => getenv('DB_PASS') !== false ? getenv('DB_PASS') : 'postgres', // <-- Update with your PostgreSQL password
    'schema'   => getenv('DB_SCHEMA') ?: 'public',
    'table'    => getenv('DB_TABLE') ?: 'Emp',
];

/**
 * Optional manual override for column names if your Emp table uses custom names.
 * Leave as null to let the API auto-detect from PostgreSQL information_schema.
 */
$COLUMN_OVERRIDES = [
    'id'           => null, // e.g. 'emp_id' or 'id'
    'name'         => null, // e.g. 'emp_name' or 'name'
    'email'        => null, // e.g. 'email'
    'department'   => null, // e.g. 'department' or 'dept'
    'designation'  => null, // e.g. 'designation' or 'role' or 'position'
    'salary'       => null, // e.g. 'salary'
    'joining_date' => null, // e.g. 'joining_date' or 'hire_date' or 'date_of_joining'
    'is_active'    => null, // e.g. 'is_active' or 'active' or 'status'
];

// ---------------------------------------------------------------------------
// 3. Helper Functions
// ---------------------------------------------------------------------------
function jsonResponse(array $payload, int $status = 200): never
{
    http_response_code($status);
    echo json_encode($payload, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE);
    exit;
}

function readJsonBody(): array
{
    $raw = file_get_contents('php://input');
    if ($raw === false || trim($raw) === '') {
        return [];
    }
    $decoded = json_decode($raw, true);
    if (!is_array($decoded)) {
        jsonResponse([
            'success' => false,
            'message' => 'Invalid JSON request body.',
        ], 400);
    }
    return $decoded;
}

function quoteIdent(string $identifier): string
{
    return '"' . str_replace('"', '""', $identifier) . '"';
}

function connectDb(array $cfg): PDO
{
    $dsn = sprintf(
        'pgsql:host=%s;port=%s;dbname=%s',
        $cfg['host'],
        $cfg['port'],
        $cfg['dbname']
    );

    return new PDO($dsn, $cfg['user'], $cfg['password'], [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES   => false,
    ]);
}

/**
 * Resolves the exact PostgreSQL table name (handles quoted mixed-case "Emp" vs lowercase emp).
 *
 * @return array{table: string, columns: array<string, string>}
 */
function inspectEmpTable(PDO $pdo, array $cfg): array
{
    $stmt = $pdo->prepare(
        'SELECT table_name
         FROM information_schema.tables
         WHERE table_schema = :schema
           AND lower(table_name) = lower(:table)
         ORDER BY CASE WHEN table_name = :exact_table THEN 0 ELSE 1 END
         LIMIT 1'
    );
    $stmt->execute([
        ':schema'      => $cfg['schema'],
        ':table'       => $cfg['table'],
        ':exact_table' => $cfg['table'],
    ]);

    $tableName = $stmt->fetchColumn();
    if (!$tableName) {
        jsonResponse([
            'success' => false,
            'message' => sprintf(
                'Table "%s.%s" was not found in database "%s". Run backend/setup_emp.sql or update DB_TABLE / DB_NAME in backend/api.php.',
                $cfg['schema'],
                $cfg['table'],
                $cfg['dbname']
            ),
        ], 500);
    }

    $colStmt = $pdo->prepare(
        'SELECT column_name, data_type
         FROM information_schema.columns
         WHERE table_schema = :schema
           AND table_name = :table
         ORDER BY ordinal_position'
    );
    $colStmt->execute([
        ':schema' => $cfg['schema'],
        ':table'  => $tableName,
    ]);

    $columns = [];
    foreach ($colStmt->fetchAll() as $row) {
        $columns[(string) $row['column_name']] = strtolower((string) $row['data_type']);
    }

    return [
        'table'   => (string) $tableName,
        'columns' => $columns,
    ];
}

/**
 * Maps canonical API fields to the actual columns present in the user's PostgreSQL table.
 *
 * @param array<string, string>      $actualColumns map of column_name => data_type
 * @param array<string, string|null> $overrides
 * @return array<string, string|null>
 */
function resolveColumnMap(array $actualColumns, array $overrides): array
{
    $lowerToActual = [];
    foreach (array_keys($actualColumns) as $col) {
        $lowerToActual[strtolower($col)] = $col;
    }

    $candidates = [
        'id'           => ['id', 'emp_id', 'empid', 'employee_id', 'emp_no', 'empno'],
        'name'         => ['name', 'emp_name', 'empname', 'full_name', 'fullname', 'employee_name', 'ename'],
        'email'        => ['email', 'emp_email', 'email_id', 'mail'],
        'department'   => ['department', 'dept', 'dept_name', 'emp_dept', 'team'],
        'designation'  => ['designation', 'role', 'position', 'job_title', 'title', 'job'],
        'salary'       => ['salary', 'sal', 'pay', 'ctc'],
        'joining_date' => ['joining_date', 'join_date', 'hire_date', 'hiredate', 'date_of_joining', 'doj', 'start_date', 'created_at'],
        'is_active'    => ['is_active', 'active', 'status', 'emp_status', 'employment_status'],
    ];

    $resolved = [];
    foreach ($candidates as $logical => $names) {
        if (!empty($overrides[$logical])) {
            $overrideLower = strtolower((string) $overrides[$logical]);
            $resolved[$logical] = $lowerToActual[$overrideLower] ?? $overrides[$logical];
            continue;
        }

        $resolved[$logical] = null;
        foreach ($names as $candidate) {
            if (isset($lowerToActual[$candidate])) {
                $resolved[$logical] = $lowerToActual[$candidate];
                break;
            }
        }
    }

    return $resolved;
}

/**
 * Normalizes different active/status representations (bool, 1/0, 'Active'/'Inactive', etc.).
 */
function normalizeIsActive(mixed $value): bool
{
    if (is_bool($value)) {
        return $value;
    }
    if (is_int($value) || is_float($value)) {
        return (int) $value === 1;
    }
    if ($value === null) {
        return false;
    }

    $str = strtolower(trim((string) $value));
    return in_array($str, ['t', 'true', '1', 'yes', 'y', 'active', 'enabled', 'current'], true);
}

/**
 * Formats an active value to match the actual PostgreSQL column data type.
 */
function formatActiveForColumn(bool $isActive, ?string $dataType): mixed
{
    if ($dataType === null) {
        return $isActive;
    }
    if (str_contains($dataType, 'bool')) {
        return $isActive ? 'true' : 'false';
    }
    if (str_contains($dataType, 'int') || str_contains($dataType, 'numeric')) {
        return $isActive ? 1 : 0;
    }
    return $isActive ? 'Active' : 'Inactive';
}

/**
 * Computes exact tenure & the interview business rule:
 * "Employees who are active AND have completed more than 5 years with the organization should be highlighted in green."
 *
 * Uses strict > 5 years: today must be strictly after (joining_date + 5 years).
 *
 * @return array{years_completed: int, months_completed: int, years_decimal: float, over_five_years: bool}
 */
function calculateTenure(?string $joiningDate): array
{
    if (!$joiningDate) {
        return [
            'years_completed'  => 0,
            'months_completed' => 0,
            'years_decimal'    => 0.0,
            'over_five_years'  => false,
        ];
    }

    try {
        $join = new DateTimeImmutable(substr($joiningDate, 0, 10));
        $today = new DateTimeImmutable('today');

        if ($join > $today) {
            return [
                'years_completed'  => 0,
                'months_completed' => 0,
                'years_decimal'    => 0.0,
                'over_five_years'  => false,
            ];
        }

        $diff = $join->diff($today);
        $fiveYearsDate = $join->modify('+5 years');
        $overFiveYears = $today > $fiveYearsDate;

        return [
            'years_completed'  => $diff->y,
            'months_completed' => $diff->m,
            'years_decimal'    => round($diff->days / 365.2425, 2),
            'over_five_years'  => $overFiveYears,
        ];
    } catch (Throwable) {
        return [
            'years_completed'  => 0,
            'months_completed' => 0,
            'years_decimal'    => 0.0,
            'over_five_years'  => false,
        ];
    }
}

/**
 * Maps a raw PostgreSQL row to a consistent JSON shape consumed by Flutter GetX.
 *
 * @param array<string, mixed>       $row
 * @param array<string, string|null> $map
 */
function transformEmployeeRow(array $row, array $map): array
{
    $id          = $map['id'] ? ($row[$map['id']] ?? null) : null;
    $name        = $map['name'] ? (string) ($row[$map['name']] ?? '') : '';
    $email       = $map['email'] ? (string) ($row[$map['email']] ?? '') : '';
    $department  = $map['department'] ? (string) ($row[$map['department']] ?? '') : '';
    $designation = $map['designation'] ? (string) ($row[$map['designation']] ?? '') : '';
    $salaryRaw   = $map['salary'] ? ($row[$map['salary']] ?? null) : null;
    $joiningRaw  = $map['joining_date'] ? ($row[$map['joining_date']] ?? null) : null;
    $activeRaw   = $map['is_active'] ? ($row[$map['is_active']] ?? false) : true;

    $joiningDate = $joiningRaw ? substr((string) $joiningRaw, 0, 10) : null;
    $isActive    = normalizeIsActive($activeRaw);
    $tenure      = calculateTenure($joiningDate);
    $highlighted = $isActive && $tenure['over_five_years'];

    return [
        'id'               => is_numeric($id) ? (int) $id : $id,
        'name'             => $name,
        'email'            => $email,
        'department'       => $department !== '' ? $department : 'General',
        'designation'      => $designation !== '' ? $designation : 'Employee',
        'salary'           => $salaryRaw !== null ? (float) $salaryRaw : null,
        'joining_date'     => $joiningDate,
        'is_active'        => $isActive,
        'status'           => $isActive ? 'Active' : 'Inactive',
        'years_completed'  => $tenure['years_completed'],
        'months_completed' => $tenure['months_completed'],
        'years_decimal'    => $tenure['years_decimal'],
        'over_five_years'  => $tenure['over_five_years'],
        'is_highlighted'   => $highlighted,
        'raw'              => $row,
    ];
}

/**
 * Validates required payload fields for create/update requests.
 */
function sanitizeEmployeeInput(array $input, bool $isPartial = false): array
{
    $clean = [];

    if (!$isPartial || array_key_exists('name', $input)) {
        $name = trim((string) ($input['name'] ?? ''));
        if ($name === '') {
            jsonResponse(['success' => false, 'message' => 'Employee name is required.'], 422);
        }
        $clean['name'] = $name;
    }

    if (array_key_exists('email', $input)) {
        $email = trim((string) ($input['email'] ?? ''));
        if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            jsonResponse(['success' => false, 'message' => 'Invalid email format.'], 422);
        }
        $clean['email'] = $email !== '' ? $email : null;
    }

    if (array_key_exists('department', $input)) {
        $clean['department'] = trim((string) ($input['department'] ?? '')) ?: null;
    }

    if (array_key_exists('designation', $input)) {
        $clean['designation'] = trim((string) ($input['designation'] ?? '')) ?: null;
    }

    if (array_key_exists('salary', $input)) {
        if ($input['salary'] === '' || $input['salary'] === null) {
            $clean['salary'] = null;
        } elseif (!is_numeric($input['salary']) || (float) $input['salary'] < 0) {
            jsonResponse(['success' => false, 'message' => 'Salary must be a positive number.'], 422);
        } else {
            $clean['salary'] = (float) $input['salary'];
        }
    }

    if (!$isPartial || array_key_exists('joining_date', $input)) {
        $dateStr = trim((string) ($input['joining_date'] ?? ''));
        if ($dateStr === '') {
            jsonResponse(['success' => false, 'message' => 'Joining date (YYYY-MM-DD) is required.'], 422);
        }
        $dt = DateTimeImmutable::createFromFormat('Y-m-d', substr($dateStr, 0, 10));
        if (!$dt || $dt->format('Y-m-d') !== substr($dateStr, 0, 10)) {
            jsonResponse(['success' => false, 'message' => 'Joining date must be in YYYY-MM-DD format.'], 422);
        }
        $clean['joining_date'] = $dt->format('Y-m-d');
    }

    if (array_key_exists('is_active', $input)) {
        $clean['is_active'] = normalizeIsActive($input['is_active']);
    } elseif (array_key_exists('status', $input)) {
        $clean['is_active'] = normalizeIsActive($input['status']);
    } elseif (!$isPartial) {
        $clean['is_active'] = true;
    }

    return $clean;
}

// ---------------------------------------------------------------------------
// 3b. Manager Authentication Helpers (PostgreSQL-backed sessions)
// ---------------------------------------------------------------------------
function ensureAuthTables(PDO $pdo, string $schema): void
{
    $managersTable = quoteIdent($schema) . '.' . quoteIdent('managers');
    $sessionsTable = quoteIdent($schema) . '.' . quoteIdent('manager_sessions');

    $pdo->exec(
        "CREATE TABLE IF NOT EXISTS {$managersTable} (
            id            SERIAL PRIMARY KEY,
            name          VARCHAR(120) NOT NULL,
            email         VARCHAR(160) UNIQUE NOT NULL,
            password_hash VARCHAR(255) NOT NULL,
            role          VARCHAR(60)  NOT NULL DEFAULT 'Manager',
            created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
        )"
    );

    $pdo->exec(
        "CREATE TABLE IF NOT EXISTS {$sessionsTable} (
            id          SERIAL PRIMARY KEY,
            manager_id  INTEGER      NOT NULL REFERENCES {$managersTable}(id) ON DELETE CASCADE,
            token_hash  CHAR(64)     UNIQUE NOT NULL,
            expires_at  TIMESTAMP    NOT NULL,
            created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
        )"
    );

    // Seed one demo manager account only if the managers table is empty.
    $count = (int) $pdo->query("SELECT COUNT(*) FROM {$managersTable}")->fetchColumn();
    if ($count === 0) {
        $stmt = $pdo->prepare(
            "INSERT INTO {$managersTable} (name, email, password_hash, role)
             VALUES (:name, :email, :hash, :role)"
        );
        $stmt->execute([
            ':name'  => 'Arjun Manager',
            ':email' => 'manager@company.com',
            ':hash'  => password_hash('password123', PASSWORD_DEFAULT),
            ':role'  => 'HR Manager',
        ]);
    }
}

function getBearerToken(): ?string
{
    $header = $_SERVER['HTTP_AUTHORIZATION']
        ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION']
        ?? '';

    if ($header === '' && function_exists('getallheaders')) {
        foreach (getallheaders() as $key => $value) {
            if (strtolower((string) $key) === 'authorization') {
                $header = (string) $value;
                break;
            }
        }
    }

    if (preg_match('/Bearer\s+(.+)/i', trim($header), $matches)) {
        $token = trim($matches[1]);
        return $token !== '' ? $token : null;
    }

    return null;
}

function requireManagerAuth(PDO $pdo, string $schema): array
{
    $token = getBearerToken();
    if ($token === null) {
        jsonResponse([
            'success' => false,
            'message' => 'Authentication required. Please sign in as a manager.',
        ], 401);
    }

    $managersTable = quoteIdent($schema) . '.' . quoteIdent('managers');
    $sessionsTable = quoteIdent($schema) . '.' . quoteIdent('manager_sessions');
    $tokenHash = hash('sha256', $token);

    $stmt = $pdo->prepare(
        "SELECT m.id, m.name, m.email, m.role
         FROM {$sessionsTable} s
         INNER JOIN {$managersTable} m ON m.id = s.manager_id
         WHERE s.token_hash = :hash
           AND s.expires_at > NOW()
         LIMIT 1"
    );
    $stmt->execute([':hash' => $tokenHash]);
    $manager = $stmt->fetch();

    if (!$manager) {
        jsonResponse([
            'success' => false,
            'message' => 'Invalid or expired session. Please sign in again.',
        ], 401);
    }

    return [
        'id'    => (int) $manager['id'],
        'name'  => (string) $manager['name'],
        'email' => (string) $manager['email'],
        'role'  => (string) $manager['role'],
    ];
}

// ---------------------------------------------------------------------------
// 4. Main Request Router
// ---------------------------------------------------------------------------
try {
    if (!extension_loaded('pdo_pgsql')) {
        jsonResponse([
            'success' => false,
            'message' => 'PHP extension "pdo_pgsql" is not enabled. Enable extension=pdo_pgsql and extension=pgsql in php.ini.',
        ], 500);
    }

    $pdo   = connectDb($DB_CONFIG);
    ensureAuthTables($pdo, $DB_CONFIG['schema']);
    $meta  = inspectEmpTable($pdo, $DB_CONFIG);
    $table = quoteIdent($DB_CONFIG['schema']) . '.' . quoteIdent($meta['table']);
    $cols  = $meta['columns'];
    $map   = resolveColumnMap($cols, $COLUMN_OVERRIDES);

    $method = $_SERVER['REQUEST_METHOD'];
    $action = isset($_GET['action']) ? strtolower(trim((string) $_GET['action'])) : '';
    $idParam = $_GET['id'] ?? null;

    // Health & schema inspection endpoint (public)
    if ($method === 'GET' && $action === 'health') {
        jsonResponse([
            'success'       => true,
            'message'       => 'Connected to PostgreSQL successfully.',
            'database'      => $DB_CONFIG['dbname'],
            'schema'        => $DB_CONFIG['schema'],
            'table'         => $meta['table'],
            'columns'       => $cols,
            'column_map'    => $map,
            'auth_enabled'  => true,
            'server_time'   => (new DateTimeImmutable())->format(DATE_ATOM),
        ]);
    }

    // POST /api.php?action=login — Authenticate manager & issue session token
    if ($method === 'POST' && $action === 'login') {
        $body = readJsonBody();
        $email = strtolower(trim((string) ($body['email'] ?? '')));
        $password = (string) ($body['password'] ?? '');

        if ($email === '' || $password === '') {
            jsonResponse([
                'success' => false,
                'message' => 'Email and password are required.',
            ], 422);
        }

        $managersTable = quoteIdent($DB_CONFIG['schema']) . '.' . quoteIdent('managers');
        $sessionsTable = quoteIdent($DB_CONFIG['schema']) . '.' . quoteIdent('manager_sessions');

        $stmt = $pdo->prepare(
            "SELECT id, name, email, password_hash, role
             FROM {$managersTable}
             WHERE lower(email) = :email
             LIMIT 1"
        );
        $stmt->execute([':email' => $email]);
        $manager = $stmt->fetch();

        if (!$manager || !password_verify($password, (string) $manager['password_hash'])) {
            jsonResponse([
                'success' => false,
                'message' => 'Invalid email or password.',
            ], 401);
        }

        // Remove expired sessions for hygiene
        $pdo->exec("DELETE FROM {$sessionsTable} WHERE expires_at <= NOW()");

        $token = bin2hex(random_bytes(32));
        $tokenHash = hash('sha256', $token);
        $expiresAt = (new DateTimeImmutable('+24 hours'))->format('Y-m-d H:i:s');

        $insert = $pdo->prepare(
            "INSERT INTO {$sessionsTable} (manager_id, token_hash, expires_at)
             VALUES (:manager_id, :hash, :expires_at)"
        );
        $insert->execute([
            ':manager_id' => (int) $manager['id'],
            ':hash'       => $tokenHash,
            ':expires_at' => $expiresAt,
        ]);

        jsonResponse([
            'success'    => true,
            'message'    => 'Signed in successfully.',
            'token'      => $token,
            'expires_at' => $expiresAt,
            'manager'    => [
                'id'    => (int) $manager['id'],
                'name'  => (string) $manager['name'],
                'email' => (string) $manager['email'],
                'role'  => (string) $manager['role'],
            ],
        ]);
    }

    // GET /api.php?action=me — Return current authenticated manager
    if ($method === 'GET' && $action === 'me') {
        $manager = requireManagerAuth($pdo, $DB_CONFIG['schema']);
        jsonResponse([
            'success' => true,
            'manager' => $manager,
        ]);
    }

    // POST /api.php?action=logout — Revoke current session token
    if ($method === 'POST' && $action === 'logout') {
        $token = getBearerToken();
        if ($token !== null) {
            $sessionsTable = quoteIdent($DB_CONFIG['schema']) . '.' . quoteIdent('manager_sessions');
            $stmt = $pdo->prepare("DELETE FROM {$sessionsTable} WHERE token_hash = :hash");
            $stmt->execute([':hash' => hash('sha256', $token)]);
        }
        jsonResponse([
            'success' => true,
            'message' => 'Signed out successfully.',
        ]);
    }

    // Protect all employee CRUD endpoints behind Manager authentication
    requireManagerAuth($pdo, $DB_CONFIG['schema']);

    // GET: Single employee OR all employees
    if ($method === 'GET') {
        if ($idParam !== null && $idParam !== '') {
            if ($map['id'] === null) {
                jsonResponse(['success' => false, 'message' => 'No ID column detected in Emp table.'], 500);
            }
            $stmt = $pdo->prepare("SELECT * FROM {$table} WHERE " . quoteIdent($map['id']) . ' = :id LIMIT 1');
            $stmt->execute([':id' => $idParam]);
            $row = $stmt->fetch();
            if (!$row) {
                jsonResponse(['success' => false, 'message' => 'Employee not found.'], 404);
            }
            jsonResponse([
                'success' => true,
                'data'    => transformEmployeeRow($row, $map),
            ]);
        }

        $orderCol = $map['id'] ? quoteIdent($map['id']) . ' ASC' : '1';
        $stmt = $pdo->query("SELECT * FROM {$table} ORDER BY {$orderCol}");
        $rows = $stmt->fetchAll();

        $allEmployees = array_map(
            fn(array $row): array => transformEmployeeRow($row, $map),
            $rows
        );

        // Compute summary KPIs across ALL employees in DB
        $totalCount        = count($allEmployees);
        $activeCount       = 0;
        $inactiveCount     = 0;
        $highlightedCount  = 0;

        foreach ($allEmployees as $emp) {
            if ($emp['is_active']) {
                $activeCount++;
            } else {
                $inactiveCount++;
            }
            if ($emp['is_highlighted']) {
                $highlightedCount++;
            }
        }

        // Optional server-side filtering & search
        $search = isset($_GET['search']) ? strtolower(trim((string) $_GET['search'])) : '';
        $filter = isset($_GET['filter']) ? strtolower(trim((string) $_GET['filter'])) : 'all';

        $filtered = array_values(array_filter($allEmployees, function (array $emp) use ($search, $filter): bool {
            if ($filter === 'active' && !$emp['is_active']) {
                return false;
            }
            if ($filter === 'inactive' && $emp['is_active']) {
                return false;
            }
            if ($filter === 'senior_active' && !$emp['is_highlighted']) {
                return false;
            }
            if ($search !== '') {
                $haystack = strtolower(implode(' ', [
                    $emp['name'],
                    $emp['email'],
                    $emp['department'],
                    $emp['designation'],
                ]));
                if (!str_contains($haystack, $search)) {
                    return false;
                }
            }
            return true;
        }));

        jsonResponse([
            'success' => true,
            'table'   => $meta['table'],
            'summary' => [
                'total'         => $totalCount,
                'active'        => $activeCount,
                'inactive'      => $inactiveCount,
                'senior_active' => $highlightedCount,
            ],
            'data' => $filtered,
        ]);
    }

    // POST: Create a new employee
    if ($method === 'POST') {
        $input = sanitizeEmployeeInput(readJsonBody(), false);

        $insertCols = [];
        $placeholders = [];
        $params = [];

        foreach ($input as $logical => $value) {
            $colName = $map[$logical] ?? null;
            if ($colName === null) {
                continue;
            }
            if ($logical === 'is_active') {
                $value = formatActiveForColumn((bool) $value, $cols[$colName] ?? null);
            }
            $placeholder = ':' . $logical;
            $insertCols[] = quoteIdent($colName);
            $placeholders[] = $placeholder;
            $params[$placeholder] = $value;
        }

        if (empty($insertCols)) {
            jsonResponse([
                'success' => false,
                'message' => 'None of the submitted fields match columns in the Emp table.',
                'column_map' => $map,
            ], 400);
        }

        $sql = sprintf(
            'INSERT INTO %s (%s) VALUES (%s) RETURNING *',
            $table,
            implode(', ', $insertCols),
            implode(', ', $placeholders)
        );
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $created = $stmt->fetch();

        jsonResponse([
            'success' => true,
            'message' => 'Employee added successfully.',
            'data'    => $created ? transformEmployeeRow($created, $map) : null,
        ], 201);
    }

    // PUT / PATCH: Update existing employee
    if ($method === 'PUT' || $method === 'PATCH') {
        if ($map['id'] === null) {
            jsonResponse(['success' => false, 'message' => 'No ID column detected in Emp table.'], 500);
        }

        $body = readJsonBody();
        $id = $idParam ?? ($body['id'] ?? null);
        if ($id === null || $id === '') {
            jsonResponse(['success' => false, 'message' => 'Employee ID is required for update.'], 400);
        }

        $input = sanitizeEmployeeInput($body, $method === 'PATCH');

        $setParts = [];
        $params = [':target_id' => $id];

        foreach ($input as $logical => $value) {
            $colName = $map[$logical] ?? null;
            if ($colName === null) {
                continue;
            }
            if ($logical === 'is_active') {
                $value = formatActiveForColumn((bool) $value, $cols[$colName] ?? null);
            }
            $placeholder = ':u_' . $logical;
            $setParts[] = quoteIdent($colName) . ' = ' . $placeholder;
            $params[$placeholder] = $value;
        }

        if (empty($setParts)) {
            jsonResponse(['success' => false, 'message' => 'No updatable columns provided.'], 400);
        }

        $sql = sprintf(
            'UPDATE %s SET %s WHERE %s = :target_id RETURNING *',
            $table,
            implode(', ', $setParts),
            quoteIdent($map['id'])
        );
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $updated = $stmt->fetch();

        if (!$updated) {
            jsonResponse(['success' => false, 'message' => 'Employee not found.'], 404);
        }

        jsonResponse([
            'success' => true,
            'message' => 'Employee updated successfully.',
            'data'    => transformEmployeeRow($updated, $map),
        ]);
    }

    // DELETE: Remove employee
    if ($method === 'DELETE') {
        if ($map['id'] === null) {
            jsonResponse(['success' => false, 'message' => 'No ID column detected in Emp table.'], 500);
        }

        $id = $idParam;
        if ($id === null || $id === '') {
            $body = readJsonBody();
            $id = $body['id'] ?? null;
        }
        if ($id === null || $id === '') {
            jsonResponse(['success' => false, 'message' => 'Employee ID is required for delete.'], 400);
        }

        $stmt = $pdo->prepare("DELETE FROM {$table} WHERE " . quoteIdent($map['id']) . ' = :id');
        $stmt->execute([':id' => $id]);

        if ($stmt->rowCount() === 0) {
            jsonResponse(['success' => false, 'message' => 'Employee not found.'], 404);
        }

        jsonResponse([
            'success' => true,
            'message' => 'Employee deleted successfully.',
        ]);
    }

    jsonResponse(['success' => false, 'message' => 'Method not allowed.'], 405);
} catch (PDOException $e) {
    jsonResponse([
        'success' => false,
        'message' => 'Database error: ' . $e->getMessage(),
    ], 500);
} catch (Throwable $e) {
    jsonResponse([
        'success' => false,
        'message' => 'Server error: ' . $e->getMessage(),
    ], 500);
}
