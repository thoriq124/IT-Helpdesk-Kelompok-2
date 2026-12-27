<?php
declare(strict_types=1);

final class AuthController
{
    public static function login(PDO $pdo, array $appConfig): never
    {
        $body = getJsonBody();
        $email = strtolower(trim((string) ($body['email'] ?? '')));
        $password = (string) ($body['password'] ?? '');
        $deviceName = trim((string) ($body['device_name'] ?? 'Android Device'));

        if ($email === '' || $password === '') {
            jsonError('Email dan kata sandi wajib diisi.', 422);
        }

        $stmt = $pdo->prepare(
            'SELECT u.*, r.code AS role_code, r.name AS role_name, d.name AS department_name
             FROM users u
             INNER JOIN roles r ON r.id = u.role_id
             INNER JOIN departments d ON d.id = u.department_id
             WHERE LOWER(u.email) = :email AND u.is_active = 1
             LIMIT 1'
        );
        $stmt->execute(['email' => $email]);
        $user = $stmt->fetch();

        if (!$user || !password_verify($password, (string) $user['password_hash'])) {
            jsonError('Email atau kata sandi tidak sesuai.', 401);
        }

        $plainToken = bin2hex(random_bytes(32));
        $tokenHash = hash('sha256', $plainToken);
        $ttlDays = (int) ($appConfig['token_ttl_days'] ?? 7);
        $expiresAt = date('Y-m-d H:i:s', strtotime("+{$ttlDays} days"));

        $ins = $pdo->prepare(
            'INSERT INTO auth_tokens (user_id, token_hash, device_name, expires_at)
             VALUES (:user_id, :token_hash, :device_name, :expires_at)'
        );
        $ins->execute([
            'user_id' => (int) $user['id'],
            'token_hash' => $tokenHash,
            'device_name' => substr($deviceName, 0, 120),
            'expires_at' => $expiresAt,
        ]);

        jsonSuccess([
            'token' => $plainToken,
            'expires_at' => $expiresAt,
            'user' => TicketRepository::formatUser($user),
        ], 'Login berhasil.');
    }

    public static function logout(PDO $pdo, array $user): never
    {
        $stmt = $pdo->prepare('UPDATE auth_tokens SET revoked_at = NOW() WHERE id = :id');
        $stmt->execute(['id' => (int) $user['token_id']]);
        jsonSuccess(null, 'Logout berhasil.');
    }

    public static function me(array $user): never
    {
        jsonSuccess(['user' => TicketRepository::formatUser($user)]);
    }

    public static function updateProfile(PDO $pdo, array $user): never
    {
        $body = getJsonBody();
        $name = trim((string) ($body['name'] ?? $user['name']));
        $phone = trim((string) ($body['phone'] ?? ($user['phone'] ?? '')));
        $specialization = isset($body['specialization']) ? trim((string) $body['specialization']) : $user['specialization'];
        $departmentName = trim((string) ($body['department'] ?? ''));

        if ($name === '') {
            jsonError('Nama lengkap wajib diisi.', 422);
        }

        $deptId = (int) $user['department_id'];
        if ($departmentName !== '' && strcasecmp($departmentName, (string) $user['department_name']) !== 0) {
            $dStmt = $pdo->prepare('SELECT id FROM departments WHERE LOWER(name) = LOWER(:name) LIMIT 1');
            $dStmt->execute(['name' => $departmentName]);
            $foundDept = $dStmt->fetchColumn();
            if ($foundDept) {
                $deptId = (int) $foundDept;
            }
        }

        $stmt = $pdo->prepare(
            'UPDATE users SET name = :name, phone = :phone, specialization = :spec, department_id = :dept_id
             WHERE id = :id'
        );
        $stmt->execute([
            'name' => $name,
            'phone' => $phone,
            'spec' => $user['role_code'] === 'teknisi' ? $specialization : null,
            'dept_id' => $deptId,
            'id' => (int) $user['id'],
        ]);

        $fresh = self::fetchUserById($pdo, (int) $user['id']);
        jsonSuccess(['user' => TicketRepository::formatUser($fresh)], 'Profil berhasil diperbarui.');
    }

    public static function uploadAvatar(PDO $pdo, array $user, array $appConfig): never
    {
        $uploaded = handleUploadedPhoto('photo', $appConfig);

        $oldPath = $user['avatar_path'] ?? null;
        $stmt = $pdo->prepare('UPDATE users SET avatar_path = :path WHERE id = :id');
        $stmt->execute([
            'path' => $uploaded['file_path'],
            'id' => (int) $user['id'],
        ]);

        if ($oldPath) {
            $oldFull = $appConfig['upload_dir'] . DIRECTORY_SEPARATOR . basename((string) $oldPath);
            if (is_file($oldFull)) {
                @unlink($oldFull);
            }
        }

        $fresh = self::fetchUserById($pdo, (int) $user['id']);
        jsonSuccess([
            'user' => TicketRepository::formatUser($fresh),
            'photo' => [
                'url' => buildProtectedFileUrl($uploaded['file_path']),
                'name' => $uploaded['file_name'],
                'size' => $uploaded['size_label'],
            ],
        ], 'Foto profil berhasil diperbarui.');
    }

    public static function deleteAvatar(PDO $pdo, array $user, array $appConfig): never
    {
        $oldPath = $user['avatar_path'] ?? null;
        $stmt = $pdo->prepare('UPDATE users SET avatar_path = NULL WHERE id = :id');
        $stmt->execute(['id' => (int) $user['id']]);

        if ($oldPath) {
            $oldFull = $appConfig['upload_dir'] . DIRECTORY_SEPARATOR . basename((string) $oldPath);
            if (is_file($oldFull)) {
                @unlink($oldFull);
            }
        }

        $fresh = self::fetchUserById($pdo, (int) $user['id']);
        jsonSuccess(['user' => TicketRepository::formatUser($fresh)], 'Foto profil berhasil dihapus.');
    }

    public static function updatePassword(PDO $pdo, array $user): never
    {
        $body = getJsonBody();
        $oldPass = (string) ($body['current_password'] ?? '');
        $newPass = (string) ($body['new_password'] ?? '');

        if ($oldPass === '' || strlen($newPass) < 6) {
            jsonError('Kata sandi saat ini wajib diisi dan kata sandi baru minimal 6 karakter.', 422);
        }

        $stmt = $pdo->prepare('SELECT password_hash FROM users WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => (int) $user['id']]);
        $hash = (string) $stmt->fetchColumn();

        if (!password_verify($oldPass, $hash)) {
            jsonError('Kata sandi saat ini tidak sesuai.', 422);
        }

        $newHash = password_hash($newPass, PASSWORD_BCRYPT);
        $upd = $pdo->prepare('UPDATE users SET password_hash = :hash WHERE id = :id');
        $upd->execute(['hash' => $newHash, 'id' => (int) $user['id']]);

        jsonSuccess(null, 'Kata sandi berhasil diperbarui.');
    }

    private static function fetchUserById(PDO $pdo, int $id): array
    {
        $stmt = $pdo->prepare(
            'SELECT u.*, r.code AS role_code, r.name AS role_name, d.name AS department_name
             FROM users u
             INNER JOIN roles r ON r.id = u.role_id
             INNER JOIN departments d ON d.id = u.department_id
             WHERE u.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        return $stmt->fetch() ?: [];
    }
}
