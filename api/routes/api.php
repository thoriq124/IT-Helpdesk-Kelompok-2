<?php
declare(strict_types=1);

function dispatchApiRoute(string $method, string $path, array $appConfig): never
{
    // Health check endpoint (does not require auth)
    if ($method === 'GET' && ($path === 'health' || $path === '')) {
        $dbOk = false;
        $dbError = null;
        try {
            $pdo = Database::connection();
            $pdo->query('SELECT asset_photo FROM devices LIMIT 0');
            $dbOk = true;
        } catch (Throwable $e) {
            $dbError = 'Koneksi gagal';
        }

        jsonSuccess([
            'app' => $appConfig['app_name'],
            'version' => '1.2.0',
            'server_time' => date('Y-m-d H:i:s'),
            'database' => $dbOk ? 'connected' : 'error',
            'database_error' => $dbError,
        ], $dbOk ? 'Server & database aktif.' : 'Server aktif tetapi database belum terhubung.', $dbOk ? 200 : 503);
    }

    try {
        $pdo = Database::connection();
    } catch (Throwable $e) {
        jsonError('Database tidak terhubung. Hubungi Admin.', 503);
    }

    // Protected file streaming: GET /files/{filename}
    if ($method === 'GET' && preg_match('#^files/([^/]+)$#', $path, $m)) {
        FileController::serve($pdo, $appConfig, rawurldecode($m[1]));
    }

    require_once __DIR__.'/../controllers/MasterController.php';
    if ($method==='GET' && $path==='auth/departments')
        jsonSuccess($pdo->query('SELECT id,name FROM departments ORDER BY name')->fetchAll());
    if ($method==='POST' && $path==='auth/register') MasterController::register($pdo);
    // Public auth login
    if ($method === 'POST' && $path === 'auth/login') {
        AuthController::login($pdo, $appConfig);
    }

    // All routes below require Bearer token
    $user = AuthMiddleware::requireAuth($pdo);
    if (preg_match('#^master(?:/(devices|categories)(?:/([1-9][0-9]*))?)?$#D',$path,$parts)) {
        AuthMiddleware::requireRole($user,['admin']);
        MasterController::manage($pdo,$appConfig,$method,$parts[1]??'',(int)($parts[2]??0));
    }
    if ($method==='POST' && preg_match('#^tickets/([0-9]+)/approve$#D',$path,$parts))
        MasterController::approve($pdo,$user,(int)$parts[1]);

    if ($method === 'POST' && $path === 'auth/logout') {
        AuthController::logout($pdo, $user);
    }
    if ($method === 'GET' && $path === 'auth/me') {
        AuthController::me($user);
    }
    if (($method === 'PUT' || $method === 'POST') && $path === 'profile') {
        AuthController::updateProfile($pdo, $user);
    }
    if ($method === 'POST' && $path === 'profile/avatar') {
        AuthController::uploadAvatar($pdo, $user, $appConfig);
    }
    if ($method === 'DELETE' && $path === 'profile/avatar') {
        AuthController::deleteAvatar($pdo, $user, $appConfig);
    }
    if (($method === 'PUT' || $method === 'POST') && $path === 'profile/password') {
        AuthController::updatePassword($pdo, $user);
    }

    // Dashboard & metadata
    if ($method === 'GET' && $path === 'dashboard') {
        DashboardController::index($pdo, $user);
    }
    if ($method === 'GET' && $path === 'meta/options') {
        DashboardController::metaOptions($pdo,$user);
    }

    // Tickets
    if ($method === 'GET' && $path === 'tickets') {
        TicketController::index($pdo, $user);
    }
    if ($method === 'POST' && $path === 'tickets') {
        TicketController::store($pdo, $user, $appConfig);
    }
    if ($method === 'GET' && preg_match('#^tickets/(\d+)$#', $path, $m)) {
        TicketController::show($pdo, $user, (int) $m[1]);
    }
    if ($method === 'POST' && preg_match('#^tickets/(\d+)/attachments$#', $path, $m)) {
        TicketController::uploadAttachment($pdo, $user, (int) $m[1], $appConfig);
    }
    if ($method === 'POST' && preg_match('#^tickets/(\d+)/verify$#', $path, $m)) {
        TicketController::verify($pdo, $user, (int) $m[1]);
    }
    if ($method === 'POST' && preg_match('#^tickets/(\d+)/assign$#', $path, $m)) {
        TicketController::assign($pdo, $user, (int) $m[1]);
    }
    if ($method === 'POST' && preg_match('#^tickets/(\d+)/confirm$#', $path, $m)) {
        TicketController::confirmAssignment($pdo, $user, (int) $m[1]);
    }
    if ($method === 'POST' && preg_match('#^tickets/(\d+)/start$#', $path, $m)) {
        TicketController::startHandling($pdo, $user, (int) $m[1]);
    }
    if ($method === 'POST' && preg_match('#^tickets/(\d+)/notes$#', $path, $m)) {
        TicketController::addNote($pdo, $user, (int) $m[1], $appConfig);
    }
    if ($method === 'POST' && preg_match('#^tickets/(\d+)/complete$#', $path, $m)) {
        TicketController::complete($pdo, $user, (int) $m[1], $appConfig);
    }
    if ($method === 'POST' && preg_match('#^tickets/(\d+)/transfer$#', $path, $m)) {
        TransferController::requestTransfer($pdo, $user, (int) $m[1]);
    }

    // Transfers
    if ($method === 'GET' && $path === 'transfers') {
        TransferController::index($pdo, $user);
    }
    if ($method === 'POST' && preg_match('#^transfers/(\d+)/decide$#', $path, $m)) {
        TransferController::decide($pdo, $user, (int) $m[1]);
    }

    // Notifications
    if ($method === 'GET' && $path === 'notifications') {
        NotificationController::index($pdo, $user);
    }
    if ($method === 'POST' && preg_match('#^notifications/(\d+)/read$#', $path, $m)) {
        NotificationController::markRead($pdo, $user, (int) $m[1]);
    }
    if ($method === 'POST' && $path === 'notifications/read-all') {
        NotificationController::markAllRead($pdo, $user);
    }
    if ($method === 'GET' && $path === 'notification-settings') {
        NotificationController::getSettings($pdo, $user);
    }
    if (($method === 'PUT' || $method === 'POST') && $path === 'notification-settings') {
        NotificationController::updateSettings($pdo, $user);
    }

    jsonError("Endpoint tidak ditemukan: {$method} /{$path}", 404);
}
