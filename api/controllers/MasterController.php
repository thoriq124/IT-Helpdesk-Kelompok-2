<?php
declare(strict_types=1);

final class MasterController
{
    public static function query(PDO $db, string $sql, array $args=[]): PDOStatement
    {
        $s=$db->prepare($sql);
        $s->execute($args);
        return $s;
    }

    public static function register(PDO $db): never
    {
        $b=getJsonBody();
        $name=trim((string)($b['name']??''));
        $mail=strtolower(trim((string)($b['email']??'')));
        $pass=$b['password']??null;
        $dept=(int)($b['department_id']??0);
        if (isset($b['role']) || isset($b['role_id'])) jsonError('Pendaftaran hanya untuk Karyawan.',403);
        if (mb_strlen($name)<2 || mb_strlen($name)>120 || strlen($mail)>150 || !filter_var($mail,FILTER_VALIDATE_EMAIL))
            jsonError('Periksa nama dan email.',422);
        if (!is_string($pass) || mb_strlen(trim($pass))<8 || strlen($pass)>72 || str_contains($pass,chr(0)) || $pass!==($b['confirmation']??null))
            jsonError('Kata sandi minimal 8 karakter, maksimal 72 byte dan harus sama.',422);
        if (!self::query($db,'SELECT id FROM departments WHERE id=?',[$dept])->fetchColumn())
            jsonError('Divisi tidak ditemukan.',422);
        $role=$db->query("SELECT id FROM roles WHERE code='karyawan'")->fetchColumn();
        if (!$role) jsonError('Role Karyawan belum tersedia.',503);
        try {
            self::query($db,'INSERT INTO users(role_id,department_id,employee_id,name,email,password_hash) VALUES(?,?,?,?,?,?)',
                [$role,$dept,'KRY-'.bin2hex(random_bytes(8)),$name,$mail,password_hash($pass,PASSWORD_DEFAULT)]);
        } catch (PDOException $e) {
            if (in_array((int)($e->errorInfo[1]??0),[1062,19],true)) jsonError('Email sudah terdaftar.',409);
            throw $e;
        }
        jsonSuccess(null,'Akun Karyawan dibuat.',201);
    }

    public static function manage(PDO $db,array $config,string $method,string $kind,int $id): never
    {
        if ($kind==='') {
            if ($method!=='GET') jsonError('Metode tidak tersedia.',405);
            $devices=$db->query('SELECT d.id,d.name,d.category_id,d.asset_code,d.location,d.asset_photo,c.name category FROM devices d JOIN ticket_categories c ON c.id=d.category_id ORDER BY d.name')->fetchAll();
            foreach ($devices as &$d) $d['asset_photo']=buildProtectedFileUrl($d['asset_photo']);
            unset($d);
            jsonSuccess(['devices'=>$devices,
                'categories'=>$db->query('SELECT id,name FROM ticket_categories ORDER BY name')->fetchAll(),
                'departments'=>$db->query('SELECT id,code,name FROM departments ORDER BY name')->fetchAll()]);
        }
        if (!in_array($kind,['categories','devices'],true) || $method!=='POST') jsonError('Aksi tidak tersedia.',405);
        $asset=$kind==='devices';
        $table=$asset?'devices':'ticket_categories';
        $b=$_POST ?: getJsonBody();
        $delete=($b['action']??'')==='delete';
        $name=trim((string)($b['name']??''));
        $code=strtoupper(trim((string)($b['asset_code']??'')));
        $location=trim((string)($b['location']??''));
        $cat=(int)($b['category_id']??0);
        if (!$delete && ($name==='' || mb_strlen($name)>($asset?120:100))) jsonError('Periksa nama data.',422);
        if (!$delete && $asset && ($code==='' || mb_strlen($code)>40 || mb_strlen($location)>120 || !$cat))
            jsonError('Periksa kode, lokasi dan kategori aset.',422);
        $new=null;
        $old=null;
        $db->beginTransaction();
        try {
            if ($id) {
                $row=self::query($db,"SELECT * FROM $table WHERE id=? FOR UPDATE",[$id])->fetch();
                if (!$row) throw new DomainException('Data tidak ditemukan. Muat ulang daftar.');
                $old=$row['asset_photo']??null;
            }
            if ($delete) {
                if (!$id) throw new DomainException('Pilih data yang akan dihapus.');
                $field=$asset?'device_id':'category_id';
                if (self::query($db,"SELECT id FROM tickets WHERE $field=? LIMIT 1",[$id])->fetchColumn() ||
                    (!$asset && self::query($db,'SELECT id FROM devices WHERE category_id=? LIMIT 1',[$id])->fetchColumn()))
                    throw new DomainException('Data masih digunakan. Riwayat tiket dipertahankan.');
                self::query($db,"DELETE FROM $table WHERE id=?",[$id]);
            } elseif (!$asset) {
                if (self::query($db,'SELECT id FROM ticket_categories WHERE name=? AND id<>? FOR UPDATE',[$name,$id])->fetchColumn())
                    throw new DomainException('Nama kategori sudah digunakan.');
                if ($id) self::query($db,'UPDATE ticket_categories SET name=? WHERE id=?',[$name,$id]);
                else self::query($db,'INSERT INTO ticket_categories(name,slug) VALUES(?,?)',[$name,'kat-'.bin2hex(random_bytes(10))]);
            } else {
                if (!self::query($db,'SELECT id FROM ticket_categories WHERE id=?',[$cat])->fetchColumn())
                    throw new DomainException('Pilih kategori yang masih tersedia.');
                if (isset($_FILES['photo'])) $new=handleUploadedPhoto('photo',$config)['file_path'];
                $params=[$name,$code,$location,$cat,$new??$old];
                if ($id) self::query($db,'UPDATE devices SET name=?,asset_code=?,location=?,category_id=?,asset_photo=? WHERE id=?',[...$params,$id]);
                else self::query($db,'INSERT INTO devices(name,asset_code,location,category_id,asset_photo) VALUES(?,?,?,?,?)',$params);
            }
            $result=$id ?: (int)$db->lastInsertId();
            $db->commit();
        } catch (Throwable $e) {
            if ($db->inTransaction()) $db->rollBack();
            if ($new) @unlink($config['upload_dir'].'/'.basename($new));
            if ($e instanceof DomainException) jsonError($e->getMessage(),409);
            if ($e instanceof PDOException && $e->getCode()==='23000') jsonError('Kode sudah digunakan atau data masih terhubung.',409);
            throw $e;
        }
        if ($old && ($delete || $new)) @unlink($config['upload_dir'].'/'.basename($old));
        jsonSuccess(['id'=>$result],$delete?'Data dihapus.':'Data disimpan.');
    }

    public static function approve(PDO $db,array $user,int $id): never
    {
        AuthMiddleware::requireRole($user,['admin']);
        $db->beginTransaction();
        try {
            $s=self::query($db,"UPDATE tickets SET status='Selesai' WHERE id=? AND status='Diproses' AND assignment_state='completed' AND EXISTS(SELECT 1 FROM ticket_resolutions WHERE ticket_id=?)",[$id,$id]);
            if (!$s->rowCount()) {
                $db->rollBack();
                jsonError('Hasil belum diajukan atau tiket sudah selesai.',409);
            }
            $t=self::query($db,'SELECT reporter_id,ticket_number FROM tickets WHERE id=?',[$id])->fetch();
            TicketRepository::addHistory($db,$id,(int)$user['id'],$user['name'],'Tiket selesai','Admin menyetujui hasil perbaikan.','timeline');
            TicketRepository::createNotification($db,(int)$t['reporter_id'],'karyawan','Tiket '.$t['ticket_number'].' selesai','Hasil perbaikan disetujui Admin.','ticket',$id);
            $db->commit();
        } catch(Throwable $e) {
            if ($db->inTransaction()) $db->rollBack();
            throw $e;
        }
        jsonSuccess(null,'Tiket selesai.');
    }
}
