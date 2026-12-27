<?php
declare(strict_types=1);

final class FileController
{
    public static function serve(PDO $pdo, array $appConfig, string $filename): never
    {
        // Require valid authenticated session (via Authorization Bearer or ?token=)
        $user=AuthMiddleware::requireAuth($pdo);

        $safeName = basename($filename);
        if (!preg_match('/^[A-Za-z0-9._\-]+$/', $safeName)) {
            jsonError('Nama file tidak valid.', 400);
        }

        $fullPath = rtrim((string) $appConfig['upload_dir'], '/\\') . DIRECTORY_SEPARATOR . $safeName;
        if (!is_file($fullPath)) {
            jsonError('File gambar tidak ditemukan.', 404);
        }

        if ($user['role_code']!=='admin') {
            $avatar=$pdo->prepare('SELECT id FROM users WHERE id=? AND avatar_path=?');
            $avatar->execute([$user['id'],$safeName]);
            if (!$avatar->fetchColumn()) {
                $lookup=$pdo->prepare('SELECT ticket_id FROM ticket_attachments WHERE file_path=?
                    UNION SELECT id FROM tickets WHERE device_photo_path=?
                    UNION SELECT ticket_id FROM ticket_resolutions WHERE proof_photo_path=?
                    UNION SELECT ticket_id FROM ticket_histories WHERE attachment_path=? LIMIT 1');
                $lookup->execute(array_fill(0,4,$safeName));
                $ticketId=$lookup->fetchColumn();
                if (!$ticketId) jsonError('Tidak dapat membuka foto.',403);
                TicketRepository::getTicketDetail($pdo,(int)$ticketId,$user);
            }
        }
        $finfo = finfo_open(FILEINFO_MIME_TYPE);
        $mime = $finfo ? (string) finfo_file($finfo, $fullPath) : 'application/octet-stream';
        if ($finfo) {
            finfo_close($finfo);
        }

        header('Content-Type: ' . $mime);
        header('Content-Length: ' . (string) filesize($fullPath));
        header('Cache-Control: private, max-age=3600');
        readfile($fullPath);
        exit;
    }
}
