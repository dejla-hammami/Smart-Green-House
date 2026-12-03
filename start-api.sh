#!/bin/sh
# ============================================================
#  Démarrage de l'API Smart Greenhouse
#   1. migrations Doctrine (best effort : on ne bloque pas si la
#      base est momentanément indisponible)
#   2. serveur PHP intégré sur $PORT (8000 par défaut)
#
#  Variables d'environnement attendues en production :
#    APP_ENV=prod  APP_DEBUG=0  APP_SECRET  DATABASE_URL
#    JWT_SECRET_KEY / JWT_PUBLIC_KEY / JWT_PASSPHRASE
#    CORS_*
# ============================================================
set -u

PORT="${PORT:-8000}"

echo "[start-api] Démarrage de l'API (env=${APP_ENV:-non-defini})"

echo "[start-api] Application des migrations (best effort)..."
if php bin/console doctrine:migrations:migrate --no-interaction 2>&1; then
    echo "[start-api] Migrations appliquées."
else
    echo "[start-api] AVERTISSEMENT : migrations non appliquées (base indisponible ?) — on continue."
fi

echo "[start-api] Serveur sur 0.0.0.0:${PORT}"
exec php -d memory_limit=256M -S 0.0.0.0:"${PORT}" -t public
