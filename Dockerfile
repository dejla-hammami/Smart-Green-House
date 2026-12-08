# ============================================================
#  Smart Greenhouse — image de l'API Symfony
#  Cible : Render (Docker) / docker compose / CI
# ============================================================
FROM php:8.3-cli-alpine

# --- Extensions système nécessaires à Symfony + PostgreSQL ---
RUN apk add --no-cache libpq icu-libs oniguruma libzip \
    && apk add --no-cache --virtual .build-deps \
        $PHPIZE_DEPS \
        postgresql-dev \
        icu-dev \
        oniguruma-dev \
        libzip-dev \
    && docker-php-ext-install -j"$(nproc)" pdo_pgsql intl opcache zip \
    && apk del .build-deps \
    && rm -rf /tmp/*

# --- Opcache : code immuable en production ---
RUN { \
        echo 'opcache.enable=1'; \
        echo 'opcache.memory_consumption=256'; \
        echo 'opcache.max_accelerated_files=20000'; \
        echo 'opcache.validate_timestamps=0'; \
    } > /usr/local/etc/php/conf.d/opcache.ini

COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer

WORKDIR /app

# --- Dépendances PHP (sans scripts : pas d'APP_SECRET au build) ---
# NB : ne PAS passer --no-plugins ici. Le plugin symfony/runtime génère
# vendor/autoload_runtime.php, sans lequel bin/console échoue avec
# "Symfony Runtime is missing". Les plugins autorisés sont déclarés dans
# la section config.allow-plugins de composer.json.
COPY composer.json composer.lock symfony.lock ./
RUN COMPOSER_ALLOW_SUPERUSER=1 composer install \
        --no-dev \
        --no-scripts \
        --no-interaction \
        --no-progress \
        --prefer-dist \
        --optimize-autoloader \
        --classmap-authoritative

# --- Code applicatif ---
COPY . .

# --- Environnement ---
# .env n'est pas versionné (il contient les vrais identifiants) et il est exclu
# par .dockerignore. Or Symfony (Dotenv) exige un fichier .env lisible au boot
# de bin/console : sans lui -> PathException "Unable to read the .env
# environment file". On part donc du modèle SANS SECRET ; les variables
# d'environnement du déploiement (Render, CI, docker run -e ...) restent
# prioritaires car Dotenv n'écrase pas les variables déjà définies.
RUN cp .env.example .env

# 0777 : si l'orchestrateur lance le conteneur avec un autre UID que
# www-data, le cache doit rester inscriptible (sinon 500 sur chaque route).
#
# assets:install : /public/bundles/ est ignoré par Git. Sans cette commande,
# la page /api/docs (Swagger UI) est servie sans CSS/JS et reste blanche
# (404 sur /bundles/apiplatform/swagger-ui/*). APP_SECRET=build-only est un
# simple placeholder de compilation : il n'est pas persisté dans l'image et
# Render fournit le vrai secret au runtime.
RUN COMPOSER_ALLOW_SUPERUSER=1 composer dump-autoload \
        --no-dev \
        --no-scripts \
        --optimize \
        --classmap-authoritative \
    && APP_ENV=prod APP_SECRET=build-only php bin/console assets:install public --no-interaction \
    && mkdir -p var/cache var/log var/share \
    && chown -R www-data:www-data var public/bundles \
    && chmod -R 0777 var

ENV APP_ENV=prod \
    APP_DEBUG=0 \
    PORT=8000

USER www-data

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD wget -qO- "http://127.0.0.1:${PORT}/api" >/dev/null || exit 1

CMD ["sh", "start-api.sh"]
