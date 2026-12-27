<?php
declare(strict_types=1);

/**
 * Konfigurasi koneksi PDO MySQL/MariaDB untuk XAMPP.
 * Sesuaikan nilai di bawah ini apabila kredensial MySQL XAMPP Anda berbeda.
 */
final class Database
{
    private static ?PDO $instance = null;

    public static function connection(): PDO
    {
        if (self::$instance !== null) {
            return self::$instance;
        }

        $host = getenv('DB_HOST') ?: '127.0.0.1';
        $port = getenv('DB_PORT') ?: '3307';
        $dbName = getenv('DB_NAME') ?: 'db_it_helpdesk';
        $username = getenv('DB_USER') ?: 'root';
        $password = getenv('DB_PASS') !== false ? (string) getenv('DB_PASS') : '';

        $dsn = sprintf('mysql:host=%s;port=%s;dbname=%s;charset=utf8mb4', $host, $port, $dbName);

        self::$instance = new PDO($dsn, $username, $password, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]);

        return self::$instance;
    }
}
