<?php
declare(strict_types=1);

function setApiHeaders(): void
{
    header('Access-Control-Allow-Origin: *');
    header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
    header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With');
    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
        http_response_code(204);
        exit;
    }
}

function jsonSuccess(mixed $data = null, string $message = 'OK', int $status = 200): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode([
        'success' => true,
        'message' => $message,
        'data' => $data,
    ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function jsonError(string $message, int $status = 400, mixed $errors = null): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    $payload = [
        'success' => false,
        'message' => $message,
    ];
    if ($errors !== null) {
        $payload['errors'] = $errors;
    }
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

/**
 * @return array<string, mixed>
 */
function getJsonBody(): array
{
    $raw = file_get_contents('php://input');
    if ($raw === false || trim($raw) === '') {
        return $_POST ?: [];
    }
    $decoded = json_decode($raw, true);
    return is_array($decoded) ? $decoded : ($_POST ?: []);
}

function formatBytesLabel(int $bytes): string
{
    if ($bytes >= 1024 * 1024) {
        return str_replace('.', ',', number_format($bytes / (1024 * 1024), 1)) . ' MB';
    }
    return max(1, (int) round($bytes / 1024)) . ' KB';
}

function formatWibDate(?string $datetime): string
{
    if (!$datetime) {
        return '-';
    }
    $ts = strtotime($datetime);
    if ($ts === false) {
        return $datetime;
    }
    $months = [
        1 => 'Jan', 2 => 'Feb', 3 => 'Mar', 4 => 'Apr', 5 => 'Mei', 6 => 'Jun',
        7 => 'Jul', 8 => 'Agu', 9 => 'Sep', 10 => 'Okt', 11 => 'Nov', 12 => 'Des',
    ];
    $d = (int) date('j', $ts);
    $m = $months[(int) date('n', $ts)] ?? date('M', $ts);
    $y = date('Y', $ts);
    $t = date('H.i', $ts);
    return "{$d} {$m} {$y} · {$t} WIB";
}

function formatShortDate(?string $datetime): string
{
    if (!$datetime) {
        return '-';
    }
    $ts = strtotime($datetime);
    if ($ts === false) {
        return $datetime;
    }
    $months = [
        1 => 'Jan', 2 => 'Feb', 3 => 'Mar', 4 => 'Apr', 5 => 'Mei', 6 => 'Jun',
        7 => 'Jul', 8 => 'Agu', 9 => 'Sep', 10 => 'Okt', 11 => 'Nov', 12 => 'Des',
    ];
    $d = (int) date('j', $ts);
    $m = $months[(int) date('n', $ts)] ?? date('M', $ts);
    $y = date('Y', $ts);
    return "{$d} {$m} {$y}";
}

/**
 * Validasi dan simpan file foto ke direktori terlindungi storage/uploads.
 * @return array{file_path: string, file_name: string, mime_type: string, file_size: int, size_label: string}
 */
function handleUploadedPhoto(string $fieldName, array $appConfig): array
{
    if (!isset($_FILES[$fieldName]) || !is_array($_FILES[$fieldName])) {
        jsonError('File foto tidak ditemukan dalam permintaan.', 422);
    }

    $file = $_FILES[$fieldName];
    if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
        jsonError('Gagal mengunggah file foto. Kode error: ' . ($file['error'] ?? -1), 422);
    }

    $size = (int) ($file['size'] ?? 0);
    if ($size <= 0 || $size > $appConfig['max_upload_bytes']) {
        jsonError('Ukuran foto harus antara 1 byte hingga maksimal 5 MB.', 422);
    }

    $tmpPath = (string) $file['tmp_name'];
    $finfo = finfo_open(FILEINFO_MIME_TYPE);
    $mime = $finfo ? (string) finfo_file($finfo, $tmpPath) : '';
    if ($finfo) {
        finfo_close($finfo);
    }

    $allowed = $appConfig['allowed_mimes'];
    if (!isset($allowed[$mime])) {
        jsonError('Format foto tidak didukung. Hanya JPG dan PNG yang diperbolehkan.', 422);
    }

    $ext = $allowed[$mime];
    $uploadDir = (string) $appConfig['upload_dir'];
    if (!is_dir($uploadDir)) {
        mkdir($uploadDir, 0755, true);
    }

    $uniqueName = sprintf('img_%s_%s.%s', date('YmdHis'), bin2hex(random_bytes(8)), $ext);
    $destination = $uploadDir . DIRECTORY_SEPARATOR . $uniqueName;

    $moved = is_uploaded_file($tmpPath)
        ? move_uploaded_file($tmpPath, $destination)
        : rename($tmpPath, $destination);

    if (!$moved) {
        jsonError('Gagal menyimpan file foto ke server.', 500);
    }

    $origName = basename((string) ($file['name'] ?? $uniqueName));

    return [
        'file_path' => $uniqueName,
        'file_name' => $origName,
        'mime_type' => $mime,
        'file_size' => $size,
        'size_label' => formatBytesLabel($size),
    ];
}

function buildProtectedFileUrl(?string $filePath): ?string
{
    if (!$filePath) {
        return null;
    }
    return 'files/' . rawurlencode(basename($filePath));
}
