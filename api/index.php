<?php
declare(strict_types=1);

$appConfig = require __DIR__ . '/config/app.php';
date_default_timezone_set((string) ($appConfig['timezone'] ?? 'Asia/Jakarta'));

require_once __DIR__ . '/helpers/response.php';
require_once __DIR__ . '/config/database.php';
require_once __DIR__ . '/middleware/AuthMiddleware.php';
require_once __DIR__ . '/models/TicketRepository.php';
require_once __DIR__ . '/controllers/AuthController.php';
require_once __DIR__ . '/controllers/DashboardController.php';
require_once __DIR__ . '/controllers/TicketController.php';
require_once __DIR__ . '/controllers/TransferController.php';
require_once __DIR__ . '/controllers/NotificationController.php';
require_once __DIR__ . '/controllers/FileController.php';
require_once __DIR__ . '/routes/api.php';

setApiHeaders();

$method = strtoupper((string) ($_SERVER['REQUEST_METHOD'] ?? 'GET'));
$requestUri = (string) ($_SERVER['REQUEST_URI'] ?? '/');
$uriPath = (string) (parse_url($requestUri, PHP_URL_PATH) ?? '/');
$scriptDir = rtrim(str_replace('\\', '/', dirname((string) ($_SERVER['SCRIPT_NAME'] ?? '/index.php'))), '/');

if ($scriptDir !== '' && $scriptDir !== '/' && str_starts_with($uriPath, $scriptDir)) {
    $uriPath = substr($uriPath, strlen($scriptDir));
}

$path = trim($uriPath, '/');
if (str_starts_with($path, 'index.php/')) {
    $path = substr($path, strlen('index.php/'));
} elseif ($path === 'index.php') {
    $path = '';
}

try {
    dispatchApiRoute($method, $path, $appConfig);
} catch (Throwable $e) {
    error_log('Helpdesk '.get_class($e).' '.$e->getCode().' '.basename($e->getFile()).':'.$e->getLine());
    jsonError('Permintaan gagal. Periksa konfigurasi dan migrasi server.',500);
}
