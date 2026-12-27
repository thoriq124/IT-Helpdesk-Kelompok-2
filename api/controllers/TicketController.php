<?php
declare(strict_types=1);

final class TicketController
{
    public static function index(PDO $pdo, array $user): never
    {
        $filters = [
            'status' => $_GET['status'] ?? null,
            'priority' => $_GET['priority'] ?? null,
            'q' => $_GET['q'] ?? null,
            'scope' => $_GET['scope'] ?? 'assigned',
        ];
        $tickets = TicketRepository::listTicketsForUser($pdo, $user, $filters);
        jsonSuccess(['tickets' => $tickets]);
    }

    public static function show(PDO $pdo, array $user, int $id): never
    {
        $detail = TicketRepository::getTicketDetail($pdo, $id, $user);
        jsonSuccess(['ticket' => $detail]);
    }

    public static function store(PDO $pdo, array $user, array $appConfig): never
    {
        AuthMiddleware::requireRole($user, ['karyawan']);

        $body = $_POST ?: getJsonBody();
        $categoryId = (int) ($body['category_id'] ?? 0);
        $deviceId = isset($body['device_id']) && $body['device_id'] !== '' ? (int) $body['device_id'] : null;
        $deviceLabel = trim((string) ($body['device_label'] ?? ''));
        $title = trim((string) ($body['title'] ?? ''));
        $description = trim((string) ($body['description'] ?? ''));

        $check = $pdo->prepare('SELECT id FROM ticket_categories WHERE id=?');
        $check->execute([$categoryId]);
        if (!$check->fetchColumn()) jsonError('Kategori tidak tersedia.',422);
        if ($deviceId !== null) {
            $check=$pdo->prepare('SELECT id FROM devices WHERE id=? AND category_id=?');
            $check->execute([$deviceId,$categoryId]);
            if (!$check->fetchColumn()) jsonError('Aset tidak sesuai kategori.',422);
        }
        if (mb_strlen($title)>180 || mb_strlen($deviceLabel)>140) jsonError('Judul atau nama aset terlalu panjang.',422);
        if ($title === '' || $description === '') {
            jsonError('Judul laporan dan deskripsi permasalahan wajib diisi.', 422);
        }

        $uploaded = null;
        if (isset($_FILES['photo']) && ($_FILES['photo']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
            $uploaded = handleUploadedPhoto('photo', $appConfig);
        }

        $pdo->beginTransaction();
        try {
            $ticketNumber = TicketRepository::generateTicketNumber($pdo);
            $stmt = $pdo->prepare(
                'INSERT INTO tickets
                 (ticket_number, reporter_id, category_id, device_id, device_label, title, description, status, assignment_state, priority, is_verified)
                 VALUES (:num, :rep, :cat, :dev_id, :dev_lbl, :title, :desc, "Menunggu", "unassigned", "Sedang", 0)'
            );
            $stmt->execute([
                'num' => $ticketNumber,
                'rep' => (int) $user['id'],
                'cat' => $categoryId,
                'dev_id' => $deviceId,
                'dev_lbl' => $deviceLabel !== '' ? $deviceLabel : 'Perangkat kantor',
                'title' => $title,
                'desc' => $description,
            ]);
            $ticketId = (int) $pdo->lastInsertId();

            if ($uploaded !== null) {
                $attStmt = $pdo->prepare(
                    'INSERT INTO ticket_attachments (ticket_id, uploaded_by, attachment_type, file_path, file_name, mime_type, file_size)
                     VALUES (:tid, :uid, "issue", :path, :name, :mime, :size)'
                );
                $attStmt->execute([
                    'tid' => $ticketId,
                    'uid' => (int) $user['id'],
                    'path' => $uploaded['file_path'],
                    'name' => $uploaded['file_name'],
                    'mime' => $uploaded['mime_type'],
                    'size' => $uploaded['file_size'],
                ]);
            }

            TicketRepository::addHistory(
                $pdo,
                $ticketId,
                (int) $user['id'],
                (string) $user['name'],
                'Laporan dibuat',
                'Tiket diterima oleh sistem IT Helpdesk dan menunggu verifikasi admin.',
                'timeline'
            );

            TicketRepository::notifyAllAdmins(
                $pdo,
                "Tiket baru masuk {$ticketNumber}",
                "{$user['name']} melaporkan \"{$title}\". Perlu verifikasi dan penugasan.",
                'ticket',
                $ticketId
            );

            TicketRepository::createNotification(
                $pdo,
                (int) $user['id'],
                (string) $user['role_code'],
                "Laporan {$ticketNumber} berhasil dikirim",
                "Tiket \"{$title}\" telah masuk antrean verifikasi tim IT.",
                'ticket',
                $ticketId
            );

            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonError('Gagal menyimpan tiket. Muat ulang data dan coba lagi.', 500);
        }

        $detail = TicketRepository::getTicketDetail($pdo, $ticketId, $user);
        jsonSuccess(['ticket' => $detail], 'Laporan berhasil dikirim.', 201);
    }

    public static function uploadAttachment(PDO $pdo, array $user, int $ticketId, array $appConfig): never
    {
        // Verify access first
        $ticket = TicketRepository::getTicketDetail($pdo, $ticketId, $user);
        $type = (string) ($_POST['attachment_type'] ?? 'issue');
        if ($user['role_code']!=='karyawan' || $type!=='issue' || $ticket['status']==='Selesai')
            jsonError('Lampiran tidak dapat diubah.',403);
        

        $uploaded = handleUploadedPhoto('photo', $appConfig);

        $pdo->beginTransaction();
        try {
            $stmt = $pdo->prepare(
                'INSERT INTO ticket_attachments (ticket_id, uploaded_by, attachment_type, file_path, file_name, mime_type, file_size)
                 VALUES (:tid, :uid, :type, :path, :name, :mime, :size)'
            );
            $stmt->execute([
                'tid' => $ticketId,
                'uid' => (int) $user['id'],
                'type' => $type,
                'path' => $uploaded['file_path'],
                'name' => $uploaded['file_name'],
                'mime' => $uploaded['mime_type'],
                'size' => $uploaded['file_size'],
            ]);

            

            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonError('Gagal mengunggah lampiran foto.', 500);
        }

        $updated = TicketRepository::getTicketDetail($pdo, $ticketId, $user);
        jsonSuccess(['ticket' => $updated], 'Foto berhasil diunggah untuk ' . $ticket['ticket_number'] . '.');
    }

    public static function verify(PDO $pdo, array $user, int $ticketId): never
    {
        AuthMiddleware::requireRole($user, ['admin']);
        $body = getJsonBody();
        $priority = (string) ($body['priority'] ?? 'Sedang');
        if (!in_array($priority, ['Rendah', 'Sedang', 'Tinggi'], true)) {
            $priority = 'Sedang';
        }

        $ticket = TicketRepository::getTicketDetail($pdo, $ticketId, $user);

        $pdo->beginTransaction();
        try {
            $stmt = $pdo->prepare(
                'UPDATE tickets SET is_verified = 1, priority = :priority, verified_by = :admin_id, verified_at = NOW()
                 WHERE id = :id'
            );
            $stmt->execute([
                'priority' => $priority,
                'admin_id' => (int) $user['id'],
                'id' => $ticketId,
            ]);

            TicketRepository::addHistory(
                $pdo,
                $ticketId,
                (int) $user['id'],
                (string) $user['name'],
                'Laporan diverifikasi',
                "Diverifikasi oleh {$user['name']} (Prioritas: {$priority}). Menunggu penugasan teknisi.",
                'timeline'
            );

            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonError('Gagal memverifikasi tiket.', 500);
        }

        jsonSuccess(['ticket' => TicketRepository::getTicketDetail($pdo, $ticketId, $user)], 'Tiket ' . $ticket['ticket_number'] . ' berhasil diverifikasi.');
    }

    public static function assign(PDO $pdo, array $user, int $ticketId): never
    {
        AuthMiddleware::requireRole($user, ['admin']);
        $body = getJsonBody();
        $techId = (int) ($body['technician_id'] ?? 0);
        if ($techId <= 0) {
            jsonError('Teknisi wajib dipilih.', 422);
        }

        $techStmt = $pdo->prepare(
            "SELECT u.id, u.name FROM users u INNER JOIN roles r ON r.id = u.role_id
             WHERE u.id = :id AND r.code = 'teknisi' AND u.is_active = 1 LIMIT 1"
        );
        $techStmt->execute(['id' => $techId]);
        $tech = $techStmt->fetch();
        if (!$tech) {
            jsonError('Teknisi aktif tidak ditemukan.', 404);
        }

        $ticket = TicketRepository::getTicketDetail($pdo, $ticketId, $user);

        $pdo->beginTransaction();
        try {
            $lock = $pdo->prepare('SELECT current_technician_id, status, assignment_state FROM tickets WHERE id = ? FOR UPDATE');
            $lock->execute([$ticketId]);
            $current = $lock->fetch();
            if ($current['status'] === 'Selesai' || in_array($current['assignment_state'],['completed','reassignment_requested'],true)
                || (int) $current['current_technician_id'] === $techId) {
                $pdo->rollBack();
                jsonError('Cek status tiket, selesaikan pengajuan pengalihan, atau pilih teknisi lain.', 409);
            }
            $pdo->prepare('UPDATE ticket_assignments SET status = "transferred", ended_at = NOW()
                WHERE ticket_id = ? AND status IN ("pending","confirmed","in_progress")')
                ->execute([$ticketId]);
            $pdo->prepare(
                'UPDATE tickets
                 SET is_verified = 1, verified_by = COALESCE(verified_by, :admin_id), verified_at = COALESCE(verified_at, NOW()),
                     current_technician_id = :tech_id, assignment_state = "assigned_pending", status = "Diproses"
                 WHERE id = :id'
            )->execute([
                'admin_id' => (int) $user['id'],
                'tech_id' => $techId,
                'id' => $ticketId,
            ]);

            $pdo->prepare(
                'INSERT INTO ticket_assignments (ticket_id, technician_id, assigned_by, status, assigned_at)
                 VALUES (:tid, :tech_id, :admin_id, "pending", NOW())'
            )->execute([
                'tid' => $ticketId,
                'tech_id' => $techId,
                'admin_id' => (int) $user['id'],
            ]);

            TicketRepository::addHistory(
                $pdo,
                $ticketId,
                (int) $user['id'],
                (string) $user['name'],
                'Teknisi ditugaskan',
                "{$user['name']} menugaskan {$tech['name']}. Menunggu konfirmasi teknisi.",
                'timeline'
            );

            TicketRepository::createNotification(
                $pdo,
                $techId,
                'teknisi',
                "Penugasan baru {$ticket['ticket_number']}",
                "{$user['name']} menugaskan tiket \"{$ticket['title']}\". Segera konfirmasi.",
                'assignment',
                $ticketId
            );

            TicketRepository::createNotification(
                $pdo,
                (int) $ticket['reporter_id'],
                'karyawan',
                "Teknisi ditugaskan untuk {$ticket['ticket_number']}",
                "{$tech['name']} telah ditugaskan untuk menangani laporan Anda.",
                'status',
                $ticketId
            );

            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonError('Gagal menugaskan teknisi.', 500);
        }

        jsonSuccess(['ticket' => TicketRepository::getTicketDetail($pdo, $ticketId, $user)], 'Teknisi berhasil ditugaskan.');
    }

    public static function confirmAssignment(PDO $pdo, array $user, int $ticketId): never
    {
        AuthMiddleware::requireRole($user, ['teknisi']);
        $ticket = TicketRepository::getTicketDetail($pdo, $ticketId, $user);

        if ((int) ($ticket['technician_id'] ?? 0) !== (int) $user['id']) {
            jsonError('Penugasan ini bukan milik Anda.', 403);
        }

        $pdo->beginTransaction();
        try {
            $move=$pdo->prepare("UPDATE tickets SET assignment_state=? WHERE id=? AND current_technician_id=? AND status='Diproses' AND assignment_state=?");
            $move->execute(['confirmed',$ticketId,$user['id'],'assigned_pending']);
            if (!$move->rowCount()) {
                $pdo->rollBack();
                if (isset($uploaded['file_path'])) @unlink($appConfig['upload_dir'].'/'.basename($uploaded['file_path']));
                jsonError('Urutan tindakan tidak sesuai. Muat ulang tiket.',409);
            }

            $pdo->prepare(
                'UPDATE ticket_assignments SET status = "confirmed", confirmed_at = NOW()
                 WHERE ticket_id = :tid AND technician_id = :uid AND status = "pending"'
            )->execute(['tid' => $ticketId, 'uid' => (int) $user['id']]);

            TicketRepository::addHistory(
                $pdo,
                $ticketId,
                (int) $user['id'],
                (string) $user['name'],
                'Penugasan dikonfirmasi teknisi',
                "{$user['name']} menerima penugasan dan siap memulai penanganan.",
                'timeline'
            );

            TicketRepository::createNotification(
                $pdo,
                (int) $ticket['reporter_id'],
                'karyawan',
                "Teknisi mengonfirmasi {$ticket['ticket_number']}",
                "{$user['name']} telah menerima penugasan untuk tiket Anda.",
                'status',
                $ticketId
            );

            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonError('Gagal mengonfirmasi penugasan.', 500);
        }

        jsonSuccess(['ticket' => TicketRepository::getTicketDetail($pdo, $ticketId, $user)], 'Penugasan berhasil dikonfirmasi.');
    }

    public static function startHandling(PDO $pdo, array $user, int $ticketId): never
    {
        AuthMiddleware::requireRole($user, ['teknisi']);
        $ticket = TicketRepository::getTicketDetail($pdo, $ticketId, $user);

        if ((int) ($ticket['technician_id'] ?? 0) !== (int) $user['id']) {
            jsonError('Penugasan ini bukan milik Anda.', 403);
        }

        $pdo->beginTransaction();
        try {
            $move=$pdo->prepare("UPDATE tickets SET assignment_state=? WHERE id=? AND current_technician_id=? AND status='Diproses' AND assignment_state=?");
            $move->execute(['in_progress',$ticketId,$user['id'],'confirmed']);
            if (!$move->rowCount()) {
                $pdo->rollBack();
                if (isset($uploaded['file_path'])) @unlink($appConfig['upload_dir'].'/'.basename($uploaded['file_path']));
                jsonError('Urutan tindakan tidak sesuai. Muat ulang tiket.',409);
            }

            $pdo->prepare(
                'UPDATE ticket_assignments SET status = "in_progress", started_at = COALESCE(started_at, NOW())
                 WHERE ticket_id = :tid AND technician_id = :uid AND status IN ("pending","confirmed")'
            )->execute(['tid' => $ticketId, 'uid' => (int) $user['id']]);

            TicketRepository::addHistory(
                $pdo,
                $ticketId,
                (int) $user['id'],
                (string) $user['name'],
                'Sedang ditangani',
                "{$user['name']} mulai melakukan pemeriksaan dan perbaikan perangkat.",
                'timeline'
            );

            TicketRepository::createNotification(
                $pdo,
                (int) $ticket['reporter_id'],
                'karyawan',
                "Tiket {$ticket['ticket_number']} sedang diproses",
                "{$user['name']} mulai menangani laporan Anda.",
                'status',
                $ticketId
            );

            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonError('Gagal memulai penanganan.', 500);
        }

        jsonSuccess(['ticket' => TicketRepository::getTicketDetail($pdo, $ticketId, $user)], 'Penanganan dimulai.');
    }

    public static function addNote(PDO $pdo, array $user, int $ticketId, array $appConfig): never
    {
        AuthMiddleware::requireRole($user, ['teknisi']);
        $ticket = TicketRepository::getTicketDetail($pdo, $ticketId, $user);
        if ((int) ($ticket['technician_id'] ?? 0) !== (int) $user['id']) {
            jsonError('Anda tidak berhak menambah catatan pada tiket ini.', 403);
        }

        $body = $_POST ?: getJsonBody();
        $text = trim((string) ($body['note'] ?? ''));
        if ($ticket['status']==='Selesai' || $ticket['assignment_state']==='completed') jsonError('Penanganan sudah ditutup.',409);
        if (strlen($text) < 5) {
            jsonError('Catatan penanganan minimal 5 karakter.', 422);
        }

        $uploaded = null;
        if (isset($_FILES['photo']) && ($_FILES['photo']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
            $uploaded = handleUploadedPhoto('photo', $appConfig);
        }

        $pdo->beginTransaction();
        try {
            // Catatan awal tidak menggantikan konfirmasi atau mulai penanganan.
            if ($uploaded !== null) {
                $pdo->prepare(
                    'INSERT INTO ticket_attachments (ticket_id, uploaded_by, attachment_type, file_path, file_name, mime_type, file_size)
                     VALUES (:tid, :uid, "inspection", :path, :name, :mime, :size)'
                )->execute([
                    'tid' => $ticketId,
                    'uid' => (int) $user['id'],
                    'path' => $uploaded['file_path'],
                    'name' => $uploaded['file_name'],
                    'mime' => $uploaded['mime_type'],
                    'size' => $uploaded['file_size'],
                ]);
            }

            TicketRepository::addHistory(
                $pdo,
                $ticketId,
                (int) $user['id'],
                (string) $user['name'],
                'Catatan penanganan',
                $text,
                'handling_note',
                $uploaded['file_path'] ?? null,
                $uploaded['file_name'] ?? null,
                $uploaded['size_label'] ?? null
            );

            TicketRepository::createNotification(
                $pdo,
                (int) $ticket['reporter_id'],
                'karyawan',
                "Catatan baru pada {$ticket['ticket_number']}",
                "{$user['name']} menambahkan catatan pemeriksaan terbaru.",
                'status',
                $ticketId
            );

            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonError('Gagal menyimpan catatan penanganan.', 500);
        }

        jsonSuccess(['ticket' => TicketRepository::getTicketDetail($pdo, $ticketId, $user)], 'Catatan penanganan tersimpan.');
    }

    public static function complete(PDO $pdo, array $user, int $ticketId, array $appConfig): never
    {
        AuthMiddleware::requireRole($user, ['teknisi']);
        $ticket = TicketRepository::getTicketDetail($pdo, $ticketId, $user);
        if ((int) ($ticket['technician_id'] ?? 0) !== (int) $user['id']) {
            jsonError('Anda tidak berhak menyelesaikan tiket ini.', 403);
        }

        $body = $_POST ?: getJsonBody();
        $summary = trim((string) ($body['summary'] ?? ''));
        $actionTaken = trim((string) ($body['action_taken'] ?? ''));
        if ($summary === '' || $actionTaken === '') {
            jsonError('Ringkasan hasil dan detail tindakan perbaikan wajib diisi.', 422);
        }

        $uploaded = null;
        if (isset($_FILES['photo']) && ($_FILES['photo']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
            $uploaded = handleUploadedPhoto('photo', $appConfig);
        }

        $pdo->beginTransaction();
        try {
            $move=$pdo->prepare("UPDATE tickets SET assignment_state=? WHERE id=? AND current_technician_id=? AND status='Diproses' AND assignment_state=?");
            $move->execute(['completed',$ticketId,$user['id'],'in_progress']);
            if (!$move->rowCount()) {
                $pdo->rollBack();
                if (isset($uploaded['file_path'])) @unlink($appConfig['upload_dir'].'/'.basename($uploaded['file_path']));
                jsonError('Urutan tindakan tidak sesuai. Muat ulang tiket.',409);
            }

            $pdo->prepare(
                'UPDATE ticket_assignments SET status = "completed", ended_at = NOW()
                 WHERE ticket_id = :tid AND technician_id = :uid AND status IN ("pending","confirmed","in_progress")'
            )->execute(['tid' => $ticketId, 'uid' => (int) $user['id']]);

            if ($uploaded !== null) {
                $pdo->prepare(
                    'INSERT INTO ticket_attachments (ticket_id, uploaded_by, attachment_type, file_path, file_name, mime_type, file_size)
                     VALUES (:tid, :uid, "proof", :path, :name, :mime, :size)'
                )->execute([
                    'tid' => $ticketId,
                    'uid' => (int) $user['id'],
                    'path' => $uploaded['file_path'],
                    'name' => $uploaded['file_name'],
                    'mime' => $uploaded['mime_type'],
                    'size' => $uploaded['file_size'],
                ]);
            }

            $pdo->prepare(
                'INSERT INTO ticket_resolutions (ticket_id, technician_id, summary, action_taken, proof_photo_path, proof_photo_name, completed_at)
                 VALUES (:tid, :uid, :sum, :act, :path, :name, NOW())
                 ON DUPLICATE KEY UPDATE
                   technician_id = VALUES(technician_id),
                   summary = VALUES(summary),
                   action_taken = VALUES(action_taken),
                   proof_photo_path = COALESCE(VALUES(proof_photo_path), proof_photo_path),
                   proof_photo_name = COALESCE(VALUES(proof_photo_name), proof_photo_name),
                   completed_at = NOW()'
            )->execute([
                'tid' => $ticketId,
                'uid' => (int) $user['id'],
                'sum' => $summary,
                'act' => $actionTaken,
                'path' => $uploaded['file_path'] ?? null,
                'name' => $uploaded['file_name'] ?? null,
            ]);

            TicketRepository::addHistory(
                $pdo,
                $ticketId,
                (int) $user['id'],
                (string) $user['name'],
                'Hasil diajukan ke Admin',
                $summary,
                'timeline'
            );

            TicketRepository::createNotification(
                $pdo,
                (int) $ticket['reporter_id'],
                'karyawan',
                "Tiket {$ticket['ticket_number']} menunggu persetujuan",
                "{$user['name']} mengajukan hasil perbaikan.",
                'ticket',
                $ticketId
            );

            TicketRepository::notifyAllAdmins(
                $pdo,
                "Tiket {$ticket['ticket_number']} perlu persetujuan",
                "{$user['name']} mengajukan tiket \"{$ticket['title']}\" selesai.",
                'status',
                $ticketId
            );

            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonError('Gagal menyelesaikan tiket.', 500);
        }

        jsonSuccess(['ticket' => TicketRepository::getTicketDetail($pdo, $ticketId, $user)], 'Hasil dikirim ke Admin.');
    }
}
