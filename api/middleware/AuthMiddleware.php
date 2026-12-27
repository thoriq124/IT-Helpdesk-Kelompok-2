<?php
declare(strict_types=1);

final class AuthMiddleware
{
    public static function extractToken(): ?string
    {
        $authHeader = $_SERVER['HTTP_AUTHORIZATION']
            ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION']
            ?? '';

        if ($authHeader === '' && function_exists('apache_request_headers')) {
            $headers = apache_request_headers();
            if (is_array($headers)) {
                foreach ($headers as $k => $v) {
                    if (strtolower((string) $k) === 'authorization') {
                        $authHeader = (string) $v;
                        break;
                    }
                }
            }
        }

        if (preg_match('/Bearer\s+([A-Za-z0-9\-_]+)/i', $authHeader, $matches)) {
            return $matches[1];
        }

        // Support query token specifically for protected image GET streaming
        if (isset($_GET['token']) && is_string($_GET['token']) && $_GET['token'] !== '') {
            return $_GET['token'];
        }

        return null;
    }

    /**
     * @return array<string, mixed>
     */
    public static function requireAuth(PDO $pdo): array
    {
        $plainToken = self::extractToken();
        if (!$plainToken) {
            jsonError('Sesi tidak ditemukan. Silakan login kembali.', 401);
        }

        $tokenHash = hash('sha256', $plainToken);

        $stmt = $pdo->prepare(
            'SELECT u.id, u.employee_id, u.name, u.email, u.phone, u.specialization, u.avatar_path,
                    r.code AS role_code, r.name AS role_name,
                    d.id AS department_id, d.name AS department_name,
                    t.id AS token_id, t.expires_at
             FROM auth_tokens t
             INNER JOIN users u ON u.id = t.user_id
             INNER JOIN roles r ON r.id = u.role_id
             INNER JOIN departments d ON d.id = u.department_id
             WHERE t.token_hash = :token_hash
               AND t.revoked_at IS NULL
               AND t.expires_at > NOW()
               AND u.is_active = 1
             LIMIT 1'
        );
        $stmt->execute(['token_hash' => $tokenHash]);
        $user = $stmt->fetch();

        if (!$user) {
            jsonError('Sesi telah berakhir atau tidak valid. Silakan login kembali.', 401);
        }

        return $user;
    }

    /**
     * @param array<string, mixed> $user
     * @param string[] $allowedRoles
     */
    public static function requireRole(array $user, array $allowedRoles): void
    {
        $role = (string) ($user['role_code'] ?? '');
        if (!in_array($role, $allowedRoles, true)) {
            jsonError('Anda tidak memiliki hak akses untuk tindakan ini.', 403);
        }
    }
}
