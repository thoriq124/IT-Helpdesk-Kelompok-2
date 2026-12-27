<?php
declare(strict_types=1);

return [
    'app_name' => 'IT Helpdesk REST API',
    'app_version' => '1.2.0',
    'timezone' => 'Asia/Jakarta',
    'token_ttl_days' => 7,
    'upload_dir' => dirname(__DIR__) . DIRECTORY_SEPARATOR . 'storage' . DIRECTORY_SEPARATOR . 'uploads',
    'max_upload_bytes' => 5 * 1024 * 1024, // 5 MB
    'allowed_mimes' => [
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
    ],
];
