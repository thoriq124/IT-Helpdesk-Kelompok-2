<?php
declare(strict_types=1);

final class TransferController
{
    public static function index(PDO $pdo, array $user): never
    {
        AuthMiddleware::requireRole($user, ['admin', 'teknisi']);
        $where = [];
        $params = [];

        if ($user['role_code'] === 'teknisi') {
            $where[] = 'tr.from_technician_id = :uid';
            $params['uid'] = (int) $user['id'];
        }
        if (!empty($_GET['status']) && $_GET['status'] !== 'Semua') {
            $where[] = 'tr.status = :status';
            $params['status'] = (string) $_GET['status'];
        }
        if (!empty($_GET['q'])) {
            $where[] = '(t.ticket_number LIKE :q1 OR t.title LIKE :q2 OR ft.name LIKE :q3)';
            $like = '%' . trim((string) $_GET['q']) . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
        }

        $sql = 'SELECT tr.*, t.ticket_number, t.title AS ticket_title, c.name AS category_name,
                       ft.name AS from_tech_name, ft.specialization AS from_tech_spec,
                       tt.name AS to_tech_name
                FROM ticket_transfers tr
                INNER JOIN tickets t ON t.id = tr.ticket_id
                INNER JOIN ticket_categories c ON c.id = t.category_id
                INNER JOIN users ft ON ft.id = tr.from_technician_id
                LEFT JOIN users tt ON tt.id = tr.to_technician_id';

        if ($where) {
            $sql .= ' WHERE ' . implode(' AND ', $where);
        }
        $sql .= ' ORDER BY tr.requested_at DESC, tr.id DESC';

        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);

        $transfers = array_map(static function (array $tr): array {
            return [
                'id' => (int) $tr['id'],
                'ticket_id' => (int) $tr['ticket_id'],
                'ticket_number' => (string) $tr['ticket_number'],
                'ticket_title' => (string) $tr['ticket_title'],
                'category' => (string) $tr['category_name'],
                'from_technician_id' => (int) $tr['from_technician_id'],
                'from_technician_name' => (string) $tr['from_tech_name'],
                'from_technician_spec' => (string) ($tr['from_tech_spec'] ?? ''),
                'to_technician_id' => $tr['to_technician_id'] !== null ? (int) $tr['to_technician_id'] : null,
                'to_technician_name' => $tr['to_tech_name'],
                'reason' => (string) $tr['reason'],
                'status' => (string) $tr['status'],
                'admin_note' => $tr['admin_note'],
                'short_date' => formatShortDate((string) $tr['requested_at']),
                'requested_at' => formatWibDate((string) $tr['requested_at']),
                'decided_at' => $tr['decided_at'] ? formatWibDate((string) $tr['decided_at']) : null,
            ];
        }, $stmt->fetchAll());

        jsonSuccess(['transfers' => $transfers]);
    }

    public static function requestTransfer(PDO $pdo, array $user, int $ticketId): never
    {
        AuthMiddleware::requireRole($user, ['teknisi']);
        $ticket = TicketRepository::getTicketDetail($pdo, $ticketId, $user);

        if ((int) ($ticket['technician_id'] ?? 0) !== (int) $user['id']) {
            jsonError('Anda tidak berhak mengajukan pengalihan untuk tiket ini.', 403);
        }

        $body = getJsonBody();
        $reason = trim((string) ($body['reason'] ?? ''));
        if (strlen($reason) < 8) {
            jsonError('Alasan pengalihan wajib diisi minimal 8 karakter.', 422);
        }

        $pdo->beginTransaction();
        try {
            $change = $pdo->prepare('UPDATE tickets SET assignment_state = "reassignment_requested"
                WHERE id = ? AND current_technician_id = ? AND assignment_state IN ("assigned_pending","confirmed","in_progress")');
            $change->execute([$ticketId, $user['id']]);
            if (!$change->rowCount()) {
                $pdo->rollBack();
                jsonError('Penugasan berubah atau pengalihan sudah diajukan.', 409);
            }
            $stmt = $pdo->prepare(
                'INSERT INTO ticket_transfers (ticket_id, from_technician_id, reason, status, requested_at)
                 VALUES (:tid, :uid, :reason, "Menunggu", NOW())'
            );
            $stmt->execute([
                'tid' => $ticketId,
                'uid' => (int) $user['id'],
                'reason' => $reason,
            ]);
            $transferId = (int) $pdo->lastInsertId();

            TicketRepository::addHistory($pdo, $ticketId, (int)$user['id'], $user['name'],
                'Pengalihan diajukan', $reason);

            TicketRepository::notifyAllAdmins(
                $pdo,
                "Permintaan pengalihan {$ticket['ticket_number']}",
                "{$user['name']} mengajukan pengalihan tugas: \"{$reason}\"",
                'reassignment',
                $ticketId,
                $transferId
            );

            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonError('Gagal mengajukan pengalihan tugas.', 500);
        }

        jsonSuccess(['transfer_id' => $transferId], 'Pengajuan pengalihan berhasil dikirim ke Admin.', 201);
    }

    public static function decide(PDO $pdo, array $user, int $transferId): never
    {
        AuthMiddleware::requireRole($user, ['admin']);
        $body = getJsonBody();
        $decision = (string) ($body['decision'] ?? '');
        $adminNote = trim((string) ($body['admin_note'] ?? ''));
        $replacementTechId = isset($body['replacement_technician_id']) ? (int) $body['replacement_technician_id'] : 0;

        if (!in_array($decision, ['Disetujui', 'Ditolak'], true)) {
            jsonError('Keputusan harus Disetujui atau Ditolak.', 422);
        }

        $stmt = $pdo->prepare(
            'SELECT tr.*, t.ticket_number, t.title AS ticket_title, t.status AS ticket_status
             FROM ticket_transfers tr
             INNER JOIN tickets t ON t.id = tr.ticket_id
             WHERE tr.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $transferId]);
        $req = $stmt->fetch();
        if (!$req) {
            jsonError('Permintaan pengalihan tidak ditemukan.', 404);
        }

        $replacement = null;
        if ($decision === 'Disetujui') {
            if ($replacementTechId <= 0 || $replacementTechId === (int)$req['from_technician_id']) {
                jsonError('Teknisi pengganti wajib dipilih untuk menyetujui pengalihan.', 422);
            }
            $tStmt = $pdo->prepare(
                "SELECT u.id, u.name FROM users u INNER JOIN roles r ON r.id = u.role_id
                 WHERE u.id = :id AND r.code = 'teknisi' AND u.is_active = 1 LIMIT 1"
            );
            $tStmt->execute(['id' => $replacementTechId]);
            $replacement = $tStmt->fetch();
            if (!$replacement) {
                jsonError('Teknisi pengganti tidak ditemukan.', 404);
            }
        }

        $pdo->beginTransaction();
        try {
            $lock = $pdo->prepare('SELECT ta.status FROM tickets t
                JOIN ticket_assignments ta ON ta.ticket_id=t.id AND ta.technician_id=t.current_technician_id
                WHERE t.id=? AND t.current_technician_id=? AND t.assignment_state="reassignment_requested"
                AND ta.status IN ("pending","confirmed","in_progress") ORDER BY ta.id DESC LIMIT 1 FOR UPDATE');
            $lock->execute([$req['ticket_id'], $req['from_technician_id']]);
            $previous = $lock->fetchColumn();
            if (!$previous || $req['status'] !== 'Menunggu') {
                $pdo->rollBack();
                jsonError('Pengajuan ini sudah diproses atau penugasan berubah.', 409);
            }
            $finalNote = $adminNote !== ''
                ? $adminNote
                : ($decision === 'Disetujui'
                    ? 'Pengalihan disetujui oleh admin.'
                    : 'Pengalihan ditolak, mohon lanjutkan penanganan.');

            $pdo->prepare(
                'UPDATE ticket_transfers
                 SET status = :status, admin_note = :note, reviewed_by = :admin_id,
                     to_technician_id = :to_tech, decided_at = NOW()
                 WHERE id = :id'
            )->execute([
                'status' => $decision,
                'note' => $finalNote,
                'admin_id' => (int) $user['id'],
                'to_tech' => $replacement ? (int) $replacement['id'] : null,
                'id' => $transferId,
            ]);

            $ticketId = (int) $req['ticket_id'];
            $fromTechId = (int) $req['from_technician_id'];

            if ($decision === 'Disetujui' && $replacement) {
                $pdo->prepare(
                    'UPDATE ticket_assignments SET status = "transferred", ended_at = NOW()
                     WHERE ticket_id = :tid AND technician_id = :uid AND status IN ("pending","confirmed","in_progress")'
                )->execute(['tid' => $ticketId, 'uid' => $fromTechId]);

                $pdo->prepare(
                    'UPDATE tickets SET current_technician_id = :new_tech, assignment_state = "assigned_pending"
                     WHERE id = :id'
                )->execute(['new_tech' => (int) $replacement['id'], 'id' => $ticketId]);

                $pdo->prepare(
                    'INSERT INTO ticket_assignments (ticket_id, technician_id, assigned_by, status, assigned_at)
                     VALUES (:tid, :tech_id, :admin_id, "pending", NOW())'
                )->execute([
                    'tid' => $ticketId,
                    'tech_id' => (int) $replacement['id'],
                    'admin_id' => (int) $user['id'],
                ]);

                TicketRepository::addHistory(
                    $pdo,
                    $ticketId,
                    (int) $user['id'],
                    (string) $user['name'],
                    "Penugasan dialihkan ke {$replacement['name']}",
                    "Pengalihan disetujui oleh {$user['name']}. Catatan: {$finalNote}",
                    'timeline'
                );

                TicketRepository::createNotification(
                    $pdo,
                    (int) $replacement['id'],
                    'teknisi',
                    "Penugasan baru (pengalihan) {$req['ticket_number']}",
                    "Anda ditunjuk sebagai teknisi pengganti untuk \"{$req['ticket_title']}\".",
                    'assignment',
                    $ticketId,
                    $transferId
                );

                TicketRepository::createNotification(
                    $pdo,
                    $fromTechId,
                    'teknisi',
                    "Pengalihan {$req['ticket_number']} disetujui",
                    "Penugasan dialihkan ke {$replacement['name']}.",
                    'reassignment',
                    $ticketId,
                    $transferId
                );
            } else {
                $restoreState = $previous === 'pending' ? 'assigned_pending' : $previous;
                TicketRepository::addHistory($pdo, $ticketId, (int)$user['id'], $user['name'],
                    'Pengalihan ditolak', $finalNote);
                $pdo->prepare('UPDATE tickets SET assignment_state = :st WHERE id = :id')
                    ->execute(['st' => $restoreState, 'id' => $ticketId]);

                TicketRepository::createNotification(
                    $pdo,
                    $fromTechId,
                    'teknisi',
                    "Pengalihan {$req['ticket_number']} ditolak",
                    "Catatan Admin: {$finalNote}",
                    'reassignment',
                    $ticketId,
                    $transferId
                );
            }

            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonError('Gagal memproses keputusan pengalihan.', 500);
        }

        jsonSuccess(null, 'Keputusan pengalihan berhasil disimpan.');
    }
}
