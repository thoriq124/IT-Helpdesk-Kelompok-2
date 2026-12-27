-- MariaDB 10.11 / jalankan pada database Helpdesk yang sudah ada
ALTER TABLE devices ADD COLUMN IF NOT EXISTS asset_photo VARCHAR(255) NULL;
-- Penugasan lama yang sudah diberikan admin mengikuti status baru.
UPDATE tickets SET status='Diproses'
WHERE status='Menunggu' AND current_technician_id IS NOT NULL AND assignment_state IN ('assigned_pending','confirmed','in_progress','reassignment_requested');
