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

# L'image est installée avec `composer install --no-dev` : en mode dev, des
# bundles de développement (MakerBundle) sont absents. Les bundles optionnels
# sont protégés dans config/bundles.php, mais APP_ENV=prod reste la valeur
# attendue en production.
if [ "${APP_ENV:-}" != "prod" ]; then
    echo "[start-api] AVERTISSEMENT : APP_ENV=${APP_ENV:-non-defini} (attendu : prod)."
    echo "[start-api]   -> définir APP_ENV=prod dans les variables du déploiement."
fi

# --- Diagnostic des variables (noms uniquement, jamais les valeurs) ---
missing=""
for name in APP_SECRET DATABASE_URL; do
    eval "value=\${$name:-}"
    if [ -z "$value" ]; then
        missing="$missing $name"
    fi
done
if [ -n "$missing" ]; then
    echo "[start-api] AVERTISSEMENT : variables obligatoires non définies :$missing"
    echo "[start-api]   -> à renseigner dans les variables d'environnement du déploiement."
fi

# Variables facultatives : un défaut non secret est appliqué par la config.
for name in CORS_ALLOW_ORIGIN DEFAULT_URI; do
    eval "value=\${$name:-}"
    if [ -z "$value" ]; then
        echo "[start-api] $name non défini : valeur par défaut utilisée."
    fi
done
if [ -z "${CORS_ALLOW_ORIGIN:-}" ] && [ -n "${CORS_ALLOWED_ORIGINS:-}" ]; then
    echo "[start-api] AVERTISSEMENT : CORS_ALLOWED_ORIGINS est défini mais la variable attendue est CORS_ALLOW_ORIGIN ; renommez-la."
fi

# Les clés JWT peuvent être fournies soit par un chemin, soit par le contenu PEM.
for name in JWT_SECRET_KEY JWT_PUBLIC_KEY; do
    eval "value=\${$name:-}"
    if [ -z "$value" ]; then
        echo "[start-api] AVERTISSEMENT : $name n'est pas défini (les routes JWT échoueront)."
    else
        case "$value" in
            "-----BEGIN"*)
                echo "[start-api] $name fourni en contenu PEM."
                ;;
            *)
                if [ ! -r "$value" ]; then
                    echo "[start-api] AVERTISSEMENT : $name ne correspond ni à un contenu PEM ni à un fichier lisible."
                fi
                ;;
        esac
    fi
done

# --- Répertoires inscriptibles -------------------------------------
# Render (ou un orchestrateur) peut lancer le conteneur avec un UID différent
# de www-data : sans cache inscriptible, chaque requête finit en HTTP 500.
mkdir -p var/cache var/log var/share
chmod -R 0777 var 2>/dev/null || true

# --- Cache Symfony --------------------------------------------------
# memory_limit augmenté : la compilation du conteneur (API Platform) peut
# dépasser la limite CLI par défaut (128 Mo).
echo "[start-api] Reconstruction du cache Symfony..."
if php -d memory_limit=512M bin/console cache:clear --no-warmup --no-interaction; then
    php -d memory_limit=512M bin/console cache:warmup --no-interaction || true
else
    echo "[start-api] AVERTISSEMENT : cache Symfony non reconstruit — on continue."
fi

# --- Attente de la base (max ~60 s) ---------------------------------
attempt=1
while [ "$attempt" -le 12 ]; do
    if php -d memory_limit=512M bin/console doctrine:query:sql 'SELECT 1' --no-interaction >/dev/null 2>&1; then
        echo "[start-api] Base de données joignable (tentative ${attempt})."
        break
    fi
    echo "[start-api] Base non joignable (tentative ${attempt}/12), nouvelle tentative dans 5 s..."
    attempt=$((attempt + 1))
    sleep 5
done

echo "[start-api] Application des migrations (best effort)..."
if php -d memory_limit=512M bin/console doctrine:migrations:migrate --no-interaction --allow-no-migration; then
    echo "[start-api] Migrations appliquées."
else
    echo "[start-api] AVERTISSEMENT : migrations non appliquées (base indisponible ?) — on continue."
fi

echo "[start-api] Serveur sur 0.0.0.0:${PORT}"
exec php -d memory_limit=256M -S 0.0.0.0:"${PORT}" -t public public/router.php
