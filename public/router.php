<?php

/**
 * Router script for PHP's built-in web server (`php -S`).
 *
 * Serves existing files from the public directory when present.
 * Otherwise forwards to index.php.
 */

declare(strict_types=1);

$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);
$path = is_string($path) ? $path : '/';

$publicDir = __DIR__;
$requested = realpath($publicDir . $path);

if (
    $path !== '/'
    && $requested !== false
    && str_starts_with($requested, $publicDir . DIRECTORY_SEPARATOR)
    && is_file($requested)
) {
    return false;
}

// Forward to the front controller. Do NOT let Symfony Runtime execute this
// router file as the app script; index.php will boot the application.
$_SERVER['SCRIPT_FILENAME'] = $publicDir . '/index.php';
$_SERVER['SCRIPT_NAME'] = '/index.php';

require $publicDir . '/index.php';
