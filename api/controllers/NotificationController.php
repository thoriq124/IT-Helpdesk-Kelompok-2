<?php
declare(strict_types=1);

final class NotificationController
{
    public static function index(PDO $pdo, array $user): never
    {
        $stmt = $pdo->prepare(
            'SELECT * FROM notifications WHERE user_id = :uid ORDER BY created_at DESC, id DESC LIMIT 100'
        );
        $stmt->execute(['uid' => (int) $user['id']]);
        $items = array_map(static function (array $n): array {
            return [
                'id' => (int) $n['id'],
                'title' => (string) $n['title'],
                'body' => (string) $n['body'],
                'type' => (string) $n['type'],
                'ticket_id' => $n['ticket_id'] !== null ? (int) $n['ticket_id'] : null,
                'transfer_id' => $n['transfer_id'] !== null ? (int) $n['transfer_id'] : null,
                'is_read' => (bool) $n['is_read'],
                'timestamp' => formatWibDate((string) $n['created_at']),
            ];
        }, $stmt->fetchAll());

        jsonSuccess(['notifications' => $items]);
    }

    public static function markRead(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('UPDATE notifications SET is_read = 1 WHERE id = :id AND user_id = :uid');
        $stmt->execute(['id' => $id, 'uid' => (int) $user['id']]);
        jsonSuccess(null, 'Notifikasi ditandai dibaca.');
    }

    public static function markAllRead(PDO $pdo, array $user): never
    {
        $stmt = $pdo->prepare('UPDATE notifications SET is_read = 1 WHERE user_id = :uid');
        $stmt->execute(['uid' => (int) $user['id']]);
        jsonSuccess(null, 'Semua notifikasi ditandai dibaca.');
    }

    public static function getSettings(PDO $pdo, array $user): never
    {
        $stmt = $pdo->prepare('SELECT * FROM notification_settings WHERE user_id = :uid LIMIT 1');
        $stmt->execute(['uid' => (int) $user['id']]);
        $row = $stmt->fetch();

        if (!$row) {
            $pdo->prepare('INSERT IGNORE INTO notification_settings (user_id) VALUES (:uid)')
                ->execute(['uid' => (int) $user['id']]);
            $stmt->execute(['uid' => (int) $user['id']]);
            $row = $stmt->fetch();
        }

        jsonSuccess([
            'push_enabled' => (bool) ($row['push_enabled'] ?? true),
            'status_updates' => (bool) ($row['status_updates'] ?? true),
            'assignment_alerts' => (bool) ($row['assignment_alerts'] ?? true),
            'reassignment_alerts' => (bool) ($row['reassignment_alerts'] ?? true),
            'sound_enabled' => (bool) ($row['sound_enabled'] ?? true),
        ]);
    }

    public static function updateSettings(PDO $pdo, array $user): never
    {
        $body = getJsonBody();
        $stmt = $pdo->prepare(
            'INSERT INTO notification_settings (user_id, push_enabled, status_updates, assignment_alerts, reassignment_alerts, sound_enabled)
             VALUES (:uid, :push, :status, :assign, :reassign, :sound)
             ON DUPLICATE KEY UPDATE
               push_enabled = VALUES(push_enabled),
               status_updates = VALUES(status_updates),
               assignment_alerts = VALUES(assignment_alerts),
               reassignment_alerts = VALUES(reassignment_alerts),
               sound_enabled = VALUES(sound_enabled)'
        );
        $stmt->execute([
            'uid' => (int) $user['id'],
            'push' => !empty($body['push_enabled']) ? 1 : 0,
            'status' => !empty($body['status_updates']) ? 1 : 0,
            'assign' => !empty($body['assignment_alerts']) ? 1 : 0,
            'reassign' => !empty($body['reassignment_alerts']) ? 1 : 0,
            'sound' => !empty($body['sound_enabled']) ? 1 : 0,
        ]);

        jsonSuccess(null, 'Pengaturan notifikasi berhasil disimpan.');
    }
}
