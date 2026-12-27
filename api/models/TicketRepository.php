<?php
declare(strict_types=1);

final class TicketRepository
{
    public static function formatUser(array $row): array
    {
        $name = (string) $row['name'];
        $parts = preg_split('/\s+/', trim($name)) ?: [];
        $initials = '';
        foreach (array_slice($parts, 0, 2) as $p) {
            $initials .= strtoupper(substr($p, 0, 1));
        }

        return [
            'id' => (int) $row['id'],
            'employee_id' => (string) $row['employee_id'],
            'name' => $name,
            'email' => (string) $row['email'],
            'role' => (string) $row['role_code'],
            'role_name' => (string) ($row['role_name'] ?? $row['role_code']),
            'department_id' => isset($row['department_id']) ? (int) $row['department_id'] : null,
            'department' => (string) ($row['department_name'] ?? ''),
            'phone' => (string) ($row['phone'] ?? ''),
            'specialization' => $row['specialization'] !== null ? (string) $row['specialization'] : null,
            'avatar_url' => buildProtectedFileUrl($row['avatar_path'] ?? null),
            'initials' => $initials !== '' ? $initials : 'IT',
        ];
    }

    public static function generateTicketNumber(PDO $pdo): string
    {
        $stmt = $pdo->query("SELECT ticket_number FROM tickets ORDER BY id DESC LIMIT 1 FOR UPDATE");
        $last = $stmt->fetchColumn();
        $nextNum = 246;
        if (is_string($last) && preg_match('/(\d+)$/', $last, $m)) {
            $nextNum = max($nextNum, ((int) $m[1]) + 1);
        }
        return sprintf('#HD-%04d', $nextNum);
    }

    public static function addHistory(
        PDO $pdo,
        int $ticketId,
        ?int $actorId,
        string $actorName,
        string $title,
        string $description,
        string $noteType = 'timeline',
        ?string $attachmentPath = null,
        ?string $attachmentName = null,
        ?string $attachmentSize = null
    ): void {
        $stmt = $pdo->prepare(
            'INSERT INTO ticket_histories
             (ticket_id, actor_id, actor_name, title, description, note_type, attachment_path, attachment_name, attachment_size)
             VALUES (:ticket_id, :actor_id, :actor_name, :title, :description, :note_type, :attachment_path, :attachment_name, :attachment_size)'
        );
        $stmt->execute([
            'ticket_id' => $ticketId,
            'actor_id' => $actorId,
            'actor_name' => $actorName,
            'title' => $title,
            'description' => $description,
            'note_type' => $noteType,
            'attachment_path' => $attachmentPath,
            'attachment_name' => $attachmentName,
            'attachment_size' => $attachmentSize,
        ]);
    }

    public static function createNotification(
        PDO $pdo,
        int $userId,
        string $roleCode,
        string $title,
        string $body,
        string $type = 'ticket',
        ?int $ticketId = null,
        ?int $transferId = null
    ): void {
        $stmt = $pdo->prepare(
            'INSERT INTO notifications (user_id, role_code, title, body, type, ticket_id, transfer_id, is_read)
             VALUES (:user_id, :role_code, :title, :body, :type, :ticket_id, :transfer_id, 0)'
        );
        $stmt->execute([
            'user_id' => $userId,
            'role_code' => $roleCode,
            'title' => $title,
            'body' => $body,
            'type' => $type,
            'ticket_id' => $ticketId,
            'transfer_id' => $transferId,
        ]);
    }

    public static function notifyAllAdmins(
        PDO $pdo,
        string $title,
        string $body,
        string $type = 'ticket',
        ?int $ticketId = null,
        ?int $transferId = null
    ): void {
        $stmt = $pdo->query(
            "SELECT u.id FROM users u INNER JOIN roles r ON r.id = u.role_id WHERE r.code = 'admin' AND u.is_active = 1"
        );
        foreach ($stmt->fetchAll() as $admin) {
            self::createNotification($pdo, (int) $admin['id'], 'admin', $title, $body, $type, $ticketId, $transferId);
        }
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    public static function listTicketsForUser(PDO $pdo, array $user, array $filters = []): array
    {
        $where = [];
        $params = [];

        $role = (string) $user['role_code'];
        $userId = (int) $user['id'];

        $history = $role === 'teknisi' && ($filters['scope'] ?? '') === 'history';
        if ($role === 'karyawan') {
            $where[] = 't.reporter_id = :uid';
            $params['uid'] = $userId;
        } elseif ($role === 'teknisi') {
            if ($history) {
                $where[] = 'ta.technician_id = :uid AND (ta.status = "transferred" OR (ta.status = "completed" AND t.status = "Selesai"))';
                $params['uid'] = $userId;
            } else {
                $where[] = 't.current_technician_id = :uid';
                $params['uid'] = $userId;
            }
        }

        if (!empty($filters['status']) && $filters['status'] !== 'Semua') {
            if ($history) {
                $where[] = 'ta.status = :ended';
                $params['ended'] = ['Selesai' => 'completed', 'Dialihkan' => 'transferred'][$filters['status']] ?? '';
            } elseif ($filters['status'] === 'Tugas Baru') {
                $where[] = 't.assignment_state = "assigned_pending"';
            } elseif ($filters['status'] === 'Sedang diproses' || ($role === 'teknisi' && $filters['status'] === 'Diproses')) {
                $where[] = 't.status <> "Selesai" AND t.assignment_state IN ("confirmed","in_progress","reassignment_requested","completed")';
            } else {
                $where[] = 't.status = :status';
                $params['status'] = $filters['status'];
            }
        }

        if (!empty($filters['priority']) && $filters['priority'] !== 'Semua') {
            $where[] = 't.priority = :priority';
            $params['priority'] = $filters['priority'];
        }

        if (!empty($filters['q'])) {
            $where[] = '(t.ticket_number LIKE :q1 OR t.title LIKE :q2 OR rep.name LIKE :q3 OR COALESCE(tech.name, "") LIKE :q4)';
            $like = '%' . trim((string) $filters['q']) . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
        }

        // Keep the result of this technician's assignment even if another technician closes the ticket.
        $extra = $history ? 'ta.status AS history_state, ta.ended_at AS history_date,' : '';
        $sql = 'SELECT t.*, ' . $extra . '
                       c.name AS category_name, c.icon_key AS category_icon,
                       rep.name AS reporter_name, dep.name AS reporter_division,
                       tech.name AS technician_name, tech.specialization AS technician_spec,
                       (SELECT a.file_path FROM ticket_attachments a WHERE a.ticket_id = t.id AND a.attachment_type = "issue" ORDER BY a.id DESC LIMIT 1) AS issue_photo_path,
                       (SELECT a.file_name FROM ticket_attachments a WHERE a.ticket_id = t.id AND a.attachment_type = "issue" ORDER BY a.id DESC LIMIT 1) AS issue_photo_name,
                       (SELECT a.file_size FROM ticket_attachments a WHERE a.ticket_id = t.id AND a.attachment_type = "issue" ORDER BY a.id DESC LIMIT 1) AS issue_photo_size
                FROM tickets t
                INNER JOIN ticket_categories c ON c.id = t.category_id
                INNER JOIN users rep ON rep.id = t.reporter_id
                INNER JOIN departments dep ON dep.id = rep.department_id
                LEFT JOIN users tech ON tech.id = t.current_technician_id';

        if ($history) {
            $sql .= ' INNER JOIN ticket_assignments ta ON ta.ticket_id = t.id';
        }
        if ($where) {
            $sql .= ' WHERE ' . implode(' AND ', $where);
        }
        $sql .= $history ? ' ORDER BY ta.ended_at DESC, ta.id DESC' : ' ORDER BY t.created_at DESC, t.id DESC';

        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll();

        return array_map([self::class, 'formatTicketSummary'], $rows);
    }

    public static function formatTicketSummary(array $row): array
    {
        $division = preg_replace('/^Divisi\s+/i', '', (string) ($row['reporter_division'] ?? '')) ?? '';
        return [
            'id' => (int) $row['id'],
            'ticket_number' => (string) $row['ticket_number'],
            'title' => (string) $row['title'],
            'category_id' => (int) $row['category_id'],
            'category' => (string) $row['category_name'],
            'category_icon' => (string) ($row['category_icon'] ?? 'laptop'),
            'device_id' => $row['device_id'] !== null ? (int) $row['device_id'] : null,
            'device' => (string) $row['device_label'],
            'description' => (string) $row['description'],
            'status' => (string) $row['status'],
            'assignment_state' => (string) $row['assignment_state'],
            'priority' => (string) $row['priority'],
            'is_verified' => (bool) $row['is_verified'],
            'reporter_id' => (int) $row['reporter_id'],
            'reporter_name' => (string) $row['reporter_name'],
            'reporter_division' => $division,
            'technician_id' => $row['current_technician_id'] !== null ? (int) $row['current_technician_id'] : null,
            'technician_name' => $row['technician_name'] !== null ? (string) $row['technician_name'] : null,
            'technician_spec' => $row['technician_spec'] !== null ? (string) $row['technician_spec'] : null,
            'photo_url' => buildProtectedFileUrl($row['issue_photo_path'] ?? null),
            'photo_name' => $row['issue_photo_name'] ?? null,
            'photo_size' => isset($row['issue_photo_size']) ? formatBytesLabel((int) $row['issue_photo_size']) : null,
            'device_photo_url' => buildProtectedFileUrl($row['device_photo_path'] ?? null),
            'created_at' => formatWibDate((string) $row['created_at']),
            'history_status' => isset($row['history_state'])
                ? ($row['history_state'] === 'transferred' ? 'Dialihkan' : 'Selesai') : null,
            'short_date' => formatShortDate((string) ($row['history_date'] ?? $row['created_at'])),
            'raw_created_at' => (string) $row['created_at'],
        ];
    }

    public static function getTicketDetail(PDO $pdo, int $ticketId, array $user): array
    {
        $stmt = $pdo->prepare(
            'SELECT t.*,
                    c.name AS category_name, c.icon_key AS category_icon,
                    rep.name AS reporter_name, dep.name AS reporter_division,
                    tech.name AS technician_name, tech.specialization AS technician_spec,
                    (SELECT a.file_path FROM ticket_attachments a WHERE a.ticket_id = t.id AND a.attachment_type = "issue" ORDER BY a.id DESC LIMIT 1) AS issue_photo_path,
                    (SELECT a.file_name FROM ticket_attachments a WHERE a.ticket_id = t.id AND a.attachment_type = "issue" ORDER BY a.id DESC LIMIT 1) AS issue_photo_name,
                    (SELECT a.file_size FROM ticket_attachments a WHERE a.ticket_id = t.id AND a.attachment_type = "issue" ORDER BY a.id DESC LIMIT 1) AS issue_photo_size
             FROM tickets t
             INNER JOIN ticket_categories c ON c.id = t.category_id
             INNER JOIN users rep ON rep.id = t.reporter_id
             INNER JOIN departments dep ON dep.id = rep.department_id
             LEFT JOIN users tech ON tech.id = t.current_technician_id
             WHERE t.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $ticketId]);
        $row = $stmt->fetch();

        if (!$row) {
            jsonError('Tiket tidak ditemukan.', 404);
        }

        // Enforce role-based access control
        $role = (string) $user['role_code'];
        $uid = (int) $user['id'];
        if ($role === 'karyawan' && (int) $row['reporter_id'] !== $uid) {
            jsonError('Anda tidak memiliki izin mengakses tiket milik pengguna lain.', 403);
        }
        if ($role === 'teknisi' && (int) ($row['current_technician_id'] ?? 0) !== $uid) {
            $chk = $pdo->prepare('SELECT 1 FROM ticket_assignments WHERE ticket_id = :tid AND technician_id = :uid LIMIT 1');
            $chk->execute(['tid' => $ticketId, 'uid' => $uid]);
            if (!$chk->fetchColumn()) {
                jsonError('Tiket ini tidak ditugaskan kepada Anda.', 403);
            }
        }

        $base = self::formatTicketSummary($row);

        // Histories & handling notes
        $hStmt = $pdo->prepare('SELECT * FROM ticket_histories WHERE ticket_id = :tid ORDER BY created_at ASC, id ASC');
        $hStmt->execute(['tid' => $ticketId]);
        $timeline = [];
        $notes = [];
        foreach ($hStmt->fetchAll() as $h) {
            $item = [
                'id' => (int) $h['id'],
                'title' => (string) $h['title'],
                'description' => (string) $h['description'],
                'actor' => (string) $h['actor_name'],
                'timestamp' => formatWibDate((string) $h['created_at']),
                'photo_url' => buildProtectedFileUrl($h['attachment_path'] ?? null),
                'photo_name' => $h['attachment_name'] ?? null,
                'photo_size' => $h['attachment_size'] ?? null,
            ];
            if ($h['note_type'] === 'handling_note') {
                $notes[] = $item;
            } else {
                $timeline[] = $item;
            }
        }

        // Attachments
        $aStmt = $pdo->prepare('SELECT * FROM ticket_attachments WHERE ticket_id = :tid ORDER BY id DESC');
        $aStmt->execute(['tid' => $ticketId]);
        $attachments = array_map(static function (array $a): array {
            return [
                'id' => (int) $a['id'],
                'type' => (string) $a['attachment_type'],
                'url' => buildProtectedFileUrl((string) $a['file_path']),
                'name' => (string) $a['file_name'],
                'size' => formatBytesLabel((int) $a['file_size']),
                'created_at' => formatWibDate((string) $a['created_at']),
            ];
        }, $aStmt->fetchAll());

        // Resolution
        $rStmt = $pdo->prepare(
            'SELECT r.*, u.name AS technician_name
             FROM ticket_resolutions r
             INNER JOIN users u ON u.id = r.technician_id
             WHERE r.ticket_id = :tid LIMIT 1'
        );
        $rStmt->execute(['tid' => $ticketId]);
        $resRow = $rStmt->fetch();
        $resolution = $resRow ? [
            'summary' => (string) $resRow['summary'],
            'action_taken' => (string) $resRow['action_taken'],
            'technician_name' => (string) $resRow['technician_name'],
            'completed_at' => formatWibDate((string) $resRow['completed_at']),
            'proof_photo_url' => buildProtectedFileUrl($resRow['proof_photo_path'] ?? null),
            'proof_photo_name' => $resRow['proof_photo_name'] ?? null,
        ] : null;

        // Latest transfer request
        $tStmt = $pdo->prepare(
            'SELECT tr.*, ft.name AS from_tech_name, tt.name AS to_tech_name
             FROM ticket_transfers tr
             INNER JOIN users ft ON ft.id = tr.from_technician_id
             LEFT JOIN users tt ON tt.id = tr.to_technician_id
             WHERE tr.ticket_id = :tid ORDER BY tr.id DESC LIMIT 1'
        );
        $tStmt->execute(['tid' => $ticketId]);
        $trRow = $tStmt->fetch();
        $transfer = $trRow ? [
            'id' => (int) $trRow['id'],
            'status' => (string) $trRow['status'],
            'reason' => (string) $trRow['reason'],
            'admin_note' => $trRow['admin_note'],
            'from_technician_name' => (string) $trRow['from_tech_name'],
            'to_technician_name' => $trRow['to_tech_name'],
            'requested_at' => formatWibDate((string) $trRow['requested_at']),
        ] : null;

        $base['timeline'] = $timeline;
        $base['notes'] = array_reverse($notes);
        $base['attachments'] = $attachments;
        $base['resolution'] = $resolution;
        $base['transfer'] = $transfer;

        return $base;
    }
}
