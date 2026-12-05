<?php

/**
 * Routeur pour le serveur web intégré de PHP (`php -S`).
 *
 * Sans ce fichier, `php -S -t public` renvoie 404 sur toutes les URLs
 * Symfony (/api, /auth/login...). Les fichiers statiques présents dans
 * public/ sont servis directement, tout le reste est confié à index.php.
 *
 * La vérification realpath() empêche de servir un fichier hors de public/
 * (par exemple ../../.env) via une URL contenant "..".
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

require $publicDir . '/index.php';
