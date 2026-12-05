<<<<<<< HEAD
# ============================================================
#  Image de production — Smart Greenhouse API
#  Optimisations :
#   - composer install AVANT le code → cache de layers :
#     seul un changement de composer.json/lock réinstalle les dépendances
#   - --no-dev : aucune dépendance de développement dans l'image
#   - .dockerignore : ni vendor/, ni .git, ni les clés privées JWT,
#     ni .env ne sont copiés dans l'image
#   - start-api.sh : migrations (best effort) puis serveur sur $PORT
# ============================================================
FROM php:8.3-cli

# 1) Extensions et outils (couche rarement modifiée → très bien cachée)
RUN apt-get update && apt-get install -y --no-install-recommends \
        git \
        unzip \
        libpq-dev \
    && docker-php-ext-install pdo pdo_pgsql \
=======
FROM php:8.3-cli

WORKDIR /app

RUN apt-get update && apt-get install -y \
    git \
    unzip \
    libicu-dev \
    libpq-dev \
    && docker-php-ext-install pdo pdo_pgsql intl \
>>>>>>> b19cccc (Initial commit)
    && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

<<<<<<< HEAD
WORKDIR /app

# 2) Dépendances AVANT le code applicatif (clé du cache de layers)
COPY composer.json composer.lock ./
RUN composer install \
        --no-dev \
        --no-interaction \
        --no-scripts \
        --prefer-dist \
        --no-progress

# 3) Code applicatif
COPY . .
RUN composer dump-autoload --optimize --no-scripts --no-interaction \
    && mkdir -p var/cache var/log \
    && chmod +x start-api.sh

# 4) .env VIDE (sans aucun secret) : Symfony Dotenv exige que le fichier
#    EXISTE, sinon PathException à chaque requête. Toutes les valeurs
#    réelles sont fournies par les variables d'environnement du
#    déploiement (Render), qui l'emportent sur ce fichier.
RUN printf '%s\n' \
        '# Fichier vide volontairement - configuration via variables d environnement.' \
        '# Voir .env.example pour la liste des variables attendues.' \
        > /app/.env

# 5) Répertoires d'exécution (écriture par le conteneur)
RUN chown -R www-data:www-data var 2>/dev/null || true
=======
COPY composer.json composer.lock symfony.lock ./
RUN composer install --no-interaction --no-scripts --prefer-dist

COPY . .
RUN php bin/console cache:clear --no-warmup || true
>>>>>>> b19cccc (Initial commit)

EXPOSE 8000

CMD ["./start-api.sh"]
