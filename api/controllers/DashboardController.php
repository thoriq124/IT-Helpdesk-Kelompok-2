<?php
declare(strict_types=1);

final class DashboardController
{
    public static function index(PDO $pdo, array $user): never
    {
        $role = (string) $user['role_code'];
        $uid = (int) $user['id'];

        $tickets = TicketRepository::listTicketsForUser($pdo, $user, []);

        if ($role === 'teknisi') {
            $counts = [
                'total' => count($tickets),
                'tugas_baru' => count(array_filter($tickets, fn($t) => $t['assignment_state'] === 'assigned_pending')),
                'diproses' => count(array_filter($tickets, fn($t) => $t['status'] !== 'Selesai' && in_array($t['assignment_state'], ['confirmed', 'in_progress', 'reassignment_requested','completed'], true))),
                'selesai' => count(array_filter($tickets, fn($t) => $t['status'] === 'Selesai')),
            ];
        } else {
            $counts = [
                'total' => count($tickets),
                'menunggu' => count(array_filter($tickets, fn($t) => $t['status'] === 'Menunggu')),
                'diproses' => count(array_filter($tickets, fn($t) => $t['status'] === 'Diproses')),
                'selesai' => count(array_filter($tickets, fn($t) => $t['status'] === 'Selesai')),
            ];
        }

        $nStmt = $pdo->prepare('SELECT COUNT(*) FROM notifications WHERE user_id = :uid AND is_read = 0');
        $nStmt->execute(['uid' => $uid]);
        $unreadNotifications = (int) $nStmt->fetchColumn();

        $pendingTransfers = [];
        if ($role === 'admin') {
            foreach (['devices','ticket_categories','departments'] as $table)
                $counts[$table]=(int)$pdo->query("SELECT COUNT(*) FROM $table")->fetchColumn();
            $tStmt = $pdo->query(
                'SELECT tr.*, t.ticket_number, t.title AS ticket_title, c.name AS category_name,
                        ft.name AS from_tech_name, ft.specialization AS from_tech_spec
                 FROM ticket_transfers tr
                 INNER JOIN tickets t ON t.id = tr.ticket_id
                 INNER JOIN ticket_categories c ON c.id = t.category_id
                 INNER JOIN users ft ON ft.id = tr.from_technician_id
                 WHERE tr.status = "Menunggu"
                 ORDER BY tr.requested_at DESC'
            );
            foreach ($tStmt->fetchAll() as $tr) {
                $pendingTransfers[] = [
                    'id' => (int) $tr['id'],
                    'ticket_id' => (int) $tr['ticket_id'],
                    'ticket_number' => (string) $tr['ticket_number'],
                    'ticket_title' => (string) $tr['ticket_title'],
                    'category' => (string) $tr['category_name'],
                    'from_technician_id' => (int) $tr['from_technician_id'],
                    'from_technician_name' => (string) $tr['from_tech_name'],
                    'from_technician_spec' => (string) ($tr['from_tech_spec'] ?? ''),
                    'reason' => (string) $tr['reason'],
                    'status' => (string) $tr['status'],
                    'short_date' => formatShortDate((string) $tr['requested_at']),
                    'requested_at' => formatWibDate((string) $tr['requested_at']),
                ];
            }
        }

        jsonSuccess([
            'user' => TicketRepository::formatUser($user),
            'counts' => $counts,
            'unread_notifications' => $unreadNotifications,
            'tickets' => $tickets,
            'pending_transfers' => $pendingTransfers,
        ]);
    }

    public static function metaOptions(PDO $pdo, array $user): never
    {
        $categories = $pdo->query('SELECT id, name, slug, icon_key FROM ticket_categories ORDER BY id ASC')->fetchAll();
        $devices = $pdo->query('SELECT id, category_id, asset_code, name, location FROM devices ORDER BY id ASC')->fetchAll();

        if ($user['role_code']!=='admin') jsonSuccess(['categories'=>$categories,'devices'=>$devices,'technicians'=>[]]);
        $techStmt = $pdo->query(
            "SELECT u.id, u.name, u.specialization, u.email,
                    (SELECT COUNT(*) FROM tickets t WHERE t.current_technician_id = u.id AND t.status <> 'Selesai') AS active_tasks
             FROM users u
             INNER JOIN roles r ON r.id = u.role_id
             WHERE r.code = 'teknisi' AND u.is_active = 1
             ORDER BY active_tasks ASC, u.name ASC"
        );
        $technicians = array_map(static function (array $t): array {
            return [
                'id' => (int) $t['id'],
                'name' => (string) $t['name'],
                'specialization' => (string) ($t['specialization'] ?? 'IT Support'),
                'email' => (string) $t['email'],
                'active_tasks' => (int) $t['active_tasks'],
            ];
        }, $techStmt->fetchAll());

        jsonSuccess([
            'categories' => $categories,
            'devices' => $devices,
            'technicians' => $technicians,
        ]);
    }
}
