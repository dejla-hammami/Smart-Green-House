# Smart Greenhouse — API IoT (Symfony 7.4)

API REST de supervision d'une serre connectée : utilisateurs, serres/appareils,
capteurs, mesures et commandes d'actionneurs. Authentification des utilisateurs
par JWT, authentification des objets connectés par jeton d'appareil.

> **État du dépôt** — le dépôt contient l'API Symfony à la racine **et** plusieurs
> copies d'une application Flutter (`lib/`, `mobile/`, `ProjetProgMobile/`).
> Le `Dockerfile` racine construit désormais **l'API** (et non l'APK Flutter).
> Voir la section [Application mobile](#application-mobile).

---

## Sommaire

- [Architecture](#architecture)
- [Prérequis](#prérequis)
- [Démarrage rapide](#démarrage-rapide)
- [Variables d'environnement](#variables-denvironnement)
- [Clés JWT](#clés-jwt)
- [Base de données et migrations](#base-de-données-et-migrations)
- [Lancer l'API](#lancer-lapi)
- [Tests](#tests)
- [CI GitHub Actions](#ci-github-actions)
- [Déploiement Render](#déploiement-render)
- [Référence API](#référence-api)
- [Application mobile](#application-mobile)
- [Sécurité](#sécurité)
- [Limitations connues](#limitations-connues)

---

## Architecture

| Élément | Version / choix |
|---|---|
| PHP | 8.3 (plateforme Composer fixée à 8.3.0) |
| Symfony | 7.4 LTS |
| API Platform | 5.x |
| Doctrine ORM | 3.x |
| Base de données | PostgreSQL 16 (compose) / 17 (local vérifié) |
| Authentification | Lexik JWT 3.x + jeton d'appareil (`X-Device-Token`) |
| Documentation | OpenAPI / Swagger UI sur `/api/docs` |
| Conteneur | `php:8.3-cli-alpine`, serveur PHP intégré (démo/Render) |
| CI | GitHub Actions (Composer, lint PHP, PHPUnit + PostgreSQL, build Docker) |

Entités : `User`, `Device`, `Sensors`, `Measurements`, `Commands`.

---

## Prérequis

- PHP **8.3+** avec les extensions `ctype`, `iconv`, `pdo_pgsql`, `intl`, `mbstring`, `openssl`, `zip`
- [Composer](https://getcomposer.org/) 2.x
- PostgreSQL 16/17 **ou** Docker + Docker Compose
- (mobile uniquement) Flutter SDK récent

---

## Démarrage rapide

### Option A — Docker Compose (recommandé)

Les clés JWT ne sont **pas** versionnées. Il faut donc les générer sur la machine
hôte avant de démarrer les conteneurs (le volume `config/jwt` est monté en
lecture seule dans le conteneur) :

```bash
composer install
php bin/console lexik:jwt:generate-keypair
docker compose up --build
```

- API : <http://localhost:8000/api>
- Swagger UI : <http://localhost:8000/api/docs>
- PostgreSQL : `localhost:5432` (base `greenhouse`, utilisateur `postgres`)

`compose.override.yaml` publie le port PostgreSQL pour le développement local.
Le conteneur `app` applique automatiquement les migrations au démarrage
(`start-api.sh`).

### Option B — PHP local + PostgreSQL

```bash
composer install

# 1. Configurer la connexion dans .env (ne pas committer .env)
#    DATABASE_URL="postgresql://postgres:motdepasse@127.0.0.1:5432/greenhouse?serverVersion=17&charset=utf8"

# 2. Clés JWT (respecte JWT_PASSPHRASE défini dans .env)
php bin/console lexik:jwt:generate-keypair

# 3. Base + schéma
php bin/console doctrine:database:create --if-not-exists
php bin/console doctrine:migrations:migrate --no-interaction

# 4. Serveur de développement
php -S 0.0.0.0:8000 -t public public/router.php
```

> `public/router.php` est indispensable : sans lui, `php -S -t public` renvoie
> des 404 sur toutes les routes Symfony (`/api`, `/auth/login`, ...).

---

## Variables d'environnement

Copier `.env.example` vers `.env` puis renseigner les valeurs locales :

```bash
cp .env.example .env
```

| Variable | Rôle | Exemple / remarque |
|---|---|---|
| `APP_ENV` | Environnement | `dev`, `test`, `prod` |
| `APP_DEBUG` | Debug | `1` en dev, `0` en prod |
| `APP_SECRET` | Secret Symfony | valeur aléatoire, **obligatoire en prod** |
| `DEFAULT_URI` | URL publique | `https://smartgreenhouse-v98g.onrender.com` |
| `DATABASE_URL` | Connexion PostgreSQL | `?serverVersion=...&charset=utf8` recommandé |
| `DATABASE_SERVER_VERSION` | Version PostgreSQL de secours | facultatif, `16` par défaut (DBAL 4 l'exige) |
| `JWT_SECRET_KEY` | Clé privée | chemin de fichier **ou** contenu PEM |
| `JWT_PUBLIC_KEY` | Clé publique | chemin de fichier **ou** contenu PEM |
| `JWT_PASSPHRASE` | Passphrase des clés | vide si clés non chiffrées |
| `CORS_ALLOW_ORIGIN` | Origines autorisées (regex) | adapter au frontend |

**Ne jamais committer `.env`** : il contient les identifiants réels. Le fichier
est ignoré par `.gitignore` avec `config/jwt/*.pem`.

---

## Clés JWT

```bash
php bin/console lexik:jwt:generate-keypair --overwrite
```

- Génère `config/jwt/private.pem` et `config/jwt/public.pem`.
- Les clés sont chiffrées avec `JWT_PASSPHRASE` (`.env`).
- `config/jwt/*.pem` est ignoré par Git et par le contexte Docker.

En production (Render), deux possibilités :

1. **Contenu PEM dans les variables d'environnement** (recommandé sans disque
   persistant) : coller le contenu de `private.pem` dans `JWT_SECRET_KEY`, celui
   de `public.pem` dans `JWT_PUBLIC_KEY`, et définir `JWT_PASSPHRASE`.
   Lexik accepte directement le contenu PEM lorsque la valeur n'est pas un
   chemin de fichier.
2. **Fichiers sur un disque persistant** : monter un disque et pointer
   `JWT_SECRET_KEY` / `JWT_PUBLIC_KEY` vers les fichiers.

Sans clés valides, `POST /auth/login` échoue (500). C'est le point de
configuration à vérifier en premier sur un déploiement.

---

## Base de données et migrations

```bash
php bin/console doctrine:database:create --if-not-exists
php bin/console doctrine:migrations:migrate --no-interaction
php bin/console doctrine:schema:validate
```

- Les migrations sont dans `migrations/`.
- En environnement `test`, le nom de base est suffixé `_test`
  (`config/packages/doctrine.yaml`).
- `doctrine:schema:validate` doit afficher **Mapping OK** et **Database OK**.

---

## Lancer l'API

### Développement

```bash
php -S 0.0.0.0:8000 -t public public/router.php
```

### Production (image Docker)

```bash
docker build -t smart-greenhouse-api .
docker run --rm -p 8000:8000 \
  -e APP_ENV=prod -e APP_DEBUG=0 -e APP_SECRET=... \
  -e DATABASE_URL='postgresql://user:pass@host:5432/db?serverVersion=16&charset=utf8' \
  -e JWT_SECRET_KEY='...PEM...' -e JWT_PUBLIC_KEY='...PEM...' -e JWT_PASSPHRASE=... \
  smart-greenhouse-api
```

L'image :

- installe les dépendances sans `vendor/` local (`.dockerignore`),
- écoute sur `0.0.0.0:$PORT` (Render),
- applique les migrations au démarrage (avec attente de la base),
- expose un `HEALTHCHECK` sur `/api`.

---

## Tests

Les tests fonctionnels utilisent **PostgreSQL** (pas SQLite) et tronquent les
tables entre les tests.

```bash
# Base de test (suffixe _test ajouté automatiquement)
php bin/console doctrine:database:create --if-not-exists --env=test
php bin/console doctrine:migrations:migrate --no-interaction --env=test

php bin/phpunit
```

Résultat de référence de l'audit (PHP 8.3.28 + PostgreSQL 17) :

```text
OK (14 tests, 127 assertions)
```

> Les tests nécessitent des clés JWT valides et une base accessible. En CI, une
> base PostgreSQL 16 est fournie comme service et les clés sont générées à la
> volée.

---

## CI GitHub Actions

`.github/workflows/ci.yml` exécute 4 jobs sur chaque push (`main`, `develop`) et
chaque Pull Request :

1. **composer-validate** — `composer validate --strict` (JSON + lock synchronisé)
2. **lint** — `php -l` sur `src/`, `tests/`, `bin/`
3. **tests** — PHPUnit avec PostgreSQL 16 + clés JWT générées
4. **docker** — `docker build` puis `php bin/console about` dans l'image

---

## Déploiement Render

URL existante : <https://smartgreenhouse-v98g.onrender.com>

Configuration attendue du service Render :

| Paramètre | Valeur |
|---|---|
| Runtime | **Docker** |
| Dockerfile | `./Dockerfile` (racine) |
| Health check path | `/api` |
| Port | Render fournit `$PORT` (l'image l'utilise) |

Variables d'environnement à définir dans Render (jamais dans le dépôt) :

```text
APP_ENV=prod
APP_DEBUG=0
APP_SECRET=<valeur aléatoire>
DEFAULT_URI=https://smartgreenhouse-v98g.onrender.com
DATABASE_URL=<URL PostgreSQL managée avec ?serverVersion=16&charset=utf8>
JWT_SECRET_KEY=<contenu PEM de private.pem>
JWT_PUBLIC_KEY=<contenu PEM de public.pem>
JWT_PASSPHRASE=<passphrase utilisée pour les clés>
CORS_ALLOW_ORIGIN=<regex des origines du frontend>
```

Points d'attention :

- La base PostgreSQL de Render (ou externe) doit être accessible depuis le
  service ; les migrations sont appliquées au démarrage.
- Le plan gratuit a un système de fichiers éphémère : privilégier le **contenu
  PEM** pour les clés JWT plutôt que des fichiers.
- `php -S` est un serveur de démonstration mono-processus. Pour une charge réelle,
  remplacer par FrankenPHP ou nginx + PHP-FPM.
- Vérifier les logs Render au premier déploiement (`cache:clear`, migrations).
  `start-api.sh` y écrit `[start-api] ...` : au démarrage, il liste **les noms**
  des variables manquantes (jamais les valeurs) et signale les clés JWT fournies
  en PEM ou illisibles.
- Un **500 sur `/api`** est un bon indicateur : cette route ne consulte pas la base.
  Si elle échoue, c'est presque toujours une variable obligatoire absente
  (`APP_SECRET`, `DATABASE_URL`, `JWT_*`) ou un cache invalide — lire les logs du
  service, car `APP_DEBUG=0` masque le détail. Une cause vérifiée sur Render :
  `Invalid platform version ""` quand `DATABASE_URL` ne contient pas
  `?serverVersion=...` (DBAL 4 exige une version explicite). Le code fournit
  désormais un défaut (`DATABASE_SERVER_VERSION`, sinon 16).
- Un 500 sur **toutes** les URLs, `/` compris, signifie que le kernel ne démarre
  pas (cache `var/` non inscriptible, `.env` absent, variable d'environnement
  invalide) ; ce n'est pas un problème de route ni de base. L'image rend `var/`
  inscriptible par n'importe quel UID (`chmod 0777`) pour couvrir le cas où
  l'orchestrateur ne réutilise pas l'utilisateur `www-data`.
- Vérifier le **nom exact** des variables : l'application attend
  `CORS_ALLOW_ORIGIN` (pas `CORS_ALLOWED_ORIGINS`) et `DEFAULT_URI`. Le code tolère
  leur absence grâce à des défauts non secrets, mais la valeur Render doit être
  corrigée pour autoriser réellement le frontend.
- L'image est construite avec `composer install --no-dev` : `APP_ENV=dev` y est
  déconseillé. `config/bundles.php` ignore désormais `MakerBundle` s'il est absent
  (sinon la classe manquante faisait échouer le kernel → 500 sur toutes les
  routes). Conserver `APP_ENV=prod`.
- Le service Render doit suivre la branche corrigée (`develop` ou `main`), avec le
  `Dockerfile` de la racine. Un push sur cette branche déclenche le redéploiement.

### Points d'entrée HTTP

| Chemin | Réponse |
|---|---|
| `/` | **302** → `/api/docs` (évite le 404 à la racine) |
| `/health` | **200** JSON `{"status":"ok", ...}` (sonde sans accès base) |
| `/api` | 200 (entrypoint API Platform) |
| `/api/docs` | Swagger UI |
| `/api/docs.jsonopenapi` | OpenAPI JSON |
| `/api/me` | 401 sans JWT |
| `/auth/login` | POST uniquement (GET → 405) |

Ces routes sont fournies par `src/Controller/HomeController.php` et couvertes par
`tests/Functional/HomeControllerTest.php`.

La page Swagger UI s'appuie sur des assets statiques servis depuis
`/public/bundles/apiplatform/…`. Ce dossier est **ignoré par Git** : il est généré
au build de l'image Docker par `php bin/console assets:install public`. Sans cette
étape, `/api/docs` répondait 200 mais restait blanche (404 sur
`/bundles/apiplatform/swagger-ui/swagger-ui.css`). La CI vérifie désormais que ces
assets répondent 200.

### Static site Render (frontend Flutter web)

Le dépôt contient aussi une application **Flutter** (racine : `lib/`, `web/`). Elle est
publiée par un service **Static Site** Render distinct de l'API :

| Paramètre | Valeur |
|---|---|
| Branche | `develop` |
| Build Command | `bash scripts/build-frontend.sh` |
| Publish Directory | `build/web` |
| Variable | `SKIP_INSTALL_DEPS=true` (installation gérée par le script) |

`scripts/build-frontend.sh` installe Flutter (version `FLUTTER_VERSION`, défaut
`3.50.2`, compatible avec le `pubspec.lock` qui exige Flutter ≥ 3.47 / Dart ≥ 3.14),
puis exécute `flutter pub get` et `flutter build web --release` (sortie `build/web`).

> **Pourquoi le static site échouait auparavant** : la configuration Render pointait
> vers `scripts/build-frontend.sh` et `frontend/build/web`, deux chemins absents du
> dépôt (aucun commit ne les a jamais contenus). Tous les déploiements échouaient donc
> avec `bash: scripts/build-frontend.sh: No such file or directory` (exit 127), depuis
> le tout premier déploiement. Corriger ces deux réglages est indispensable ; publier
> `web/` tel quel ne fonctionne pas, car ce dossier ne contient que la coquille HTML
> Flutter (`flutter_bootstrap.js` et `main.dart.js` sont générés par le build).

Une règle Render **Rewrite** `/* → /index.html` (action Rewrite, statut 200) a été
ajoutée : les chemins profonds (`/dashboard`, `/login`, …) servent l'application au
lieu d'un 404, tandis que les fichiers réels (`/main.dart.js`, `/flutter_bootstrap.js`,
icônes) restent servis normalement (Render ne réécrit pas un chemin où un fichier
existe).

---

## Référence API

| Méthode | Route | Auth | Description |
|---|---|---|---|
| `POST` | `/api/register` | public | Inscription |
| `POST` | `/auth/login` | public | Connexion → `{ token, id, firstname, lastname, email, roles }` |
| `GET` | `/api/me` | JWT | Profil courant |
| `GET` | `/api/docs` | public | Swagger UI |
| `GET` | `/api/docs.jsonopenapi` | public | Schéma OpenAPI |
| `GET/POST` | `/api/devices` | JWT | Liste / création de serres |
| `POST` | `/api/devices/{id}/regenerate-token` | JWT (propriétaire/admin) | Nouveau jeton d'appareil |
| `GET/POST` | `/api/sensors` | JWT | Capteurs |
| `GET/POST` | `/api/measurements` | JWT | Mesures |
| `GET/POST` | `/api/commands` | JWT | Commandes |
| `GET` | `/api/users` | JWT admin | Utilisateurs |
| `POST` | `/api/iot/measurements` | `X-Device-Token` | Envoi d'une mesure par l'objet |
| `GET` | `/api/iot/commands` | `X-Device-Token` | Commandes en attente |
| `PATCH` | `/api/iot/commands/{id}` | `X-Device-Token` | Acquittement d'une commande |

Exemple de flux vérifié :

```bash
# Inscription
curl -X POST http://localhost:8000/api/register \
  -H 'Content-Type: application/json' \
  -d '{"firstName":"Ada","lastName":"Lovelace","email":"ada@example.com","password":"StrongPass123!"}'

# Connexion
curl -X POST http://localhost:8000/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"ada@example.com","password":"StrongPass123!"}'

# Création d'une serre (JWT)
curl -X POST http://localhost:8000/api/devices \
  -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"no":"SGH-001","location":"Serre A"}'
# → la réponse contient plainApiToken (affiché une seule fois)

# Mesure envoyée par l'objet
curl -X POST http://localhost:8000/api/iot/measurements \
  -H "X-Device-Token: $DEVICE_TOKEN" -H 'Content-Type: application/json' \
  -d '{"sensorType":"temperature","value":24.1}'
```

---

## Application mobile

Le dossier contient **trois copies** de l'application Flutter :

- `lib/` (racine, avec `pubspec.yaml`, `android/`, `ios/`, ...) — **copie de référence**, branchée sur l'API ;
- `mobile/` — ancienne copie, non branchée ;
- `ProjetProgMobile/SmartGreenHouseProject/` — ancienne copie, non branchée.

### Copie racine (`lib/`) — branchée sur l'API

- `lib/services/api_client.dart` : client HTTP (`package:http`) avec `Authorization: Bearer`,
  timeout de 75 s (réveil Render), erreurs converties en `ApiException`.
- URL de base configurable :
  ```bash
  flutter build web --dart-define=API_BASE_URL=https://smartgreenhouse-v98g.onrender.com
  ```
  (défaut : `https://smartgreenhouse-v98g.onrender.com`).
- Authentification : `POST /api/register`, `POST /auth/login` (JWT en mémoire),
  `GET /api/me`, déconnexion via la feuille de compte.
- Données : `/api/devices`, `/api/sensors`, `/api/measurements`, `/api/commands`
  (lecture, création, édition/suppression de serre, régénération de jeton, ajout de capteur).
- Écrans branchés : connexion, inscription, tableau de bord, serres, détail d'une serre,
  capteur, historique (période et vue globale), notifications dérivées des données API.
- Tests : `flutter test` (10 tests) ; analyse `flutter analyze lib test` sans erreur.
- `material_ui` est utilisé pour les imports Material (Flutter 3.50 déprécie
  `package:flutter/material.dart`).

### Copies `mobile/` et `ProjetProgMobile/`

Elles restent des maquettes statiques et ne sont pas compilées par le static site.
Recommandation : les supprimer ou les archiver pour éviter les divergences, et ne
conserver que la copie racine.

> Validation locale effectuée avec Flutter 3.50.2 / Dart 3.14.2 : `flutter pub get`,
> `flutter analyze lib test`, `flutter test` (10/10) et `flutter build web --release`.

---

## Sécurité

- `.env`, `.env.local`, `.env.*` (sauf `.env.example` et `.env.test`) et
  `config/jwt/*.pem` sont ignorés par Git.
- Si `.env` ou des clés ont déjà été commités dans l'historique, les retirer du
  suivi **sans supprimer le fichier local** :

  ```bash
  git rm --cached .env
  git rm --cached config/jwt/private.pem config/jwt/public.pem
  ```

  puis **faire tourner** le mot de passe PostgreSQL, `APP_SECRET` et la
  passphrase JWT (l'historique Git conserve les anciennes valeurs).
- Ne jamais placer de secret dans `.env.example`, dans le README, dans un
  workflow ou dans une image Docker.
- `APP_ENV=prod` + `APP_DEBUG=0` en production (sinon les traces exposent la
  configuration et les requêtes SQL).
- Les collections sont filtrées par propriétaire (`CurrentUserExtension`) ; les
  routes d'administration vérifient `ROLE_ADMIN`.
- Le jeton d'appareil est stocké **haché** (`sha256`) ; le jeton en clair n'est
  renvoyé qu'à la création / régénération.

---

## Limitations connues

- Serveur PHP intégré (`php -S`) : mono-processus, adapté à la démo/Render,
  pas à une production à forte charge.
- Application mobile statique (voir ci-dessus).
- Le dépôt mélange l'API et plusieurs copies Flutter ; une réorganisation
  (API à la racine, mobile dans `mobile/`) reste à faire.
- Les tests fonctionnels dépendent de PostgreSQL (pas de SQLite).
- Le déploiement Render a été interrogé (HTTP) mais pas via son tableau de bord :
  en l'absence d'accès aux logs et aux variables, un 500 persistant ne peut pas être
  diagnostiqué plus finement depuis l'environnement d'audit.
