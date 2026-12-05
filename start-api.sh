#!/bin/sh
# ============================================================
#  Démarrage de l'API Smart Greenhouse
#   1. reconstruction du cache Symfony
#   2. attente de PostgreSQL puis migrations Doctrine
#   3. serveur PHP intégré sur $PORT (8000 par défaut), avec
#      public/router.php pour router les URLs Symfony
#
#  Variables d'environnement attendues en production :
#    APP_ENV=prod  APP_DEBUG=0  APP_SECRET  DATABASE_URL
#    JWT_SECRET_KEY / JWT_PUBLIC_KEY / JWT_PASSPHRASE
#    CORS_ALLOW_ORIGIN  DEFAULT_URI
# ============================================================
set -u

PORT="${PORT:-8000}"

echo "[start-api] Démarrage de l'API (env=${APP_ENV:-non-defini}, port=${PORT})"

if [ -z "${APP_SECRET:-}" ]; then
    echo "[start-api] AVERTISSEMENT : APP_SECRET n'est pas défini."
fi

mkdir -p var/cache var/log var/share

echo "[start-api] Reconstruction du cache Symfony..."
if php bin/console cache:clear --no-warmup --no-interaction; then
    php bin/console cache:warmup --no-interaction || true
else
    echo "[start-api] AVERTISSEMENT : cache Symfony non reconstruit — on continue."
fi

# --- Attente de la base (max ~60 s) ---------------------------------
attempt=1
while [ "$attempt" -le 12 ]; do
    if php bin/console doctrine:query:sql 'SELECT 1' --no-interaction >/dev/null 2>&1; then
        echo "[start-api] Base de données joignable (tentative ${attempt})."
        break
    fi
    echo "[start-api] Base non joignable (tentative ${attempt}/12), nouvelle tentative dans 5 s..."
    attempt=$((attempt + 1))
    sleep 5
done

echo "[start-api] Application des migrations (best effort)..."
if php bin/console doctrine:migrations:migrate --no-interaction --allow-no-migration; then
    echo "[start-api] Migrations appliquées."
else
    echo "[start-api] AVERTISSEMENT : migrations non appliquées (base indisponible ?) — on continue."
fi

echo "[start-api] Serveur sur 0.0.0.0:${PORT}"
exec php -d memory_limit=256M -S 0.0.0.0:"${PORT}" -t public public/router.php
