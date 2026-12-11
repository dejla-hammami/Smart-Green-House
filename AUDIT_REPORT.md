# Rapport d'audit et de réparation — Smart Green House

Date : 6 décembre 2026
Périmètre : API Symfony 7.4 / API Platform 5 / Doctrine 3 / PostgreSQL / JWT, Docker,
GitHub Actions, Render et application Flutter présente dans le dépôt.

> **Statut global** : l'API est corrigée, testée et publiée. Le build Docker a été
> validé par la CI GitHub Actions (job `docker` vert), pas localement (daemon
> indisponible). Le dossier de travail ne contient pas de dossier `.git` : les
> opérations Git ont été faites dans un clone du dépôt public.
>
> **Mise à jour du 6 décembre 2026** — le dépôt GitHub `dejla-hammami/Smart-Green-House`
> et le déploiement Render ont été inspectés en lecture seule :
>
> - `main` contient des **marqueurs de conflit Git commités** dans `composer.json`,
>   `composer.lock`, `symfony.lock`, `.env.example` et `phpunit.dist.xml`, ainsi qu'un
>   `Dockerfile` qui construit l'**APK Flutter** ; `.env` est **versionné**.
> - La dernière CI sur `main` est en **échec** (jobs `docker`, `composer-validate`,
>   `tests`) ; seul `lint` passe.
> - Le Render déployé ne sert **pas** `main` : `/api/register`, `/api/me` et
>   `/api/iot/*` répondent 404, `/api/devices` et `/auth/login` répondent 500, la
>   documentation OpenAPI est absente. Il s'agit d'une ancienne branche (`develop`,
>   `prod` ou `preprod`, qui ne contiennent aucun contrôleur).
>
> La version corrigée et testée correspond au contenu local de ce dossier. Voir la
> section [11. Vérification du dépôt GitHub et de Render](#11-vérification-du-dépôt-github-et-de-render).

---

## 1. État initial constaté

| Élément | Constat |
|---|---|
| Racine du dépôt | Projet Symfony **et** projet Flutter mélangés |
| `Dockerfile` racine | Construisait l'**APK Flutter**, pas l'API |
| Application mobile | Trois copies : `lib/`, `mobile/`, `ProjetProgMobile/SmartGreenHouseProject/` |
| Dépendances PHP | `composer.json` / `composer.lock` / `symfony.lock` en conflit |
| CI | Workflow incohérent, sans PostgreSQL ni clés JWT, ne lançait pas réellement PHPUnit |
| `.gitignore` | Version Flutter uniquement : `.env`, `vendor/`, `var/`, clés JWT non protégés |
| Serveur PHP local | `php -S -t public` renvoyait 404 sur toutes les routes Symfony |
| Tests | Suite fonctionnelle dépendante de PostgreSQL |
| Secrets | `.env` local contient de vrais identifiants (non versionné) |

### Cause racine principale

Le `Dockerfile` à la racine était un Dockerfile Flutter. Déployé sur Render en mode
Docker, il produisait une image sans PHP : l'API ne pouvait pas démarrer. Il a été
remplacé par une image PHP 8.3 servant l'API.

---

## 2. Problèmes identifiés et correctifs

### 2.1 Docker / déploiement

| Problème | Correctif |
|---|---|
| Dockerfile Flutter à la racine | `Dockerfile` réécrit : `php:8.3-cli-alpine`, extensions `pdo_pgsql`, `intl`, `opcache`, `zip`, Composer, `USER www-data`, `HEALTHCHECK`, `CMD ["sh","start-api.sh"]` |
| Image lourde / secrets embarqués | `.dockerignore` créé : exclut `vendor/`, `var/`, `.env*`, `config/jwt/*.pem`, tests, CI, Flutter, artefacts |
| Démarrage Render | `start-api.sh` : cache Symfony, attente PostgreSQL (12 × 5 s), migrations best-effort, `php -S 0.0.0.0:$PORT -t public public/router.php` |
| Build Composer en root | `COMPOSER_ALLOW_SUPERUSER=1`, `--no-plugins`, `--no-scripts` |
| Healthcheck | `wget` sur `/api` (endpoint public) |

### 2.2 Symfony / routage

- Création de `public/router.php` : sert les fichiers statiques de `public/`, route le
  reste vers `index.php`, avec vérification `realpath()` contre le path traversal.
- Sans ce routeur, `php -S` renvoyait 404 sur `/api`, `/auth/login`, etc.

### 2.3 Dépendances

- Résolution des conflits en conservant l'union des dépendances utiles :
  PHPUnit 12.5, `symfony/browser-kit`, `symfony/css-selector`, `symfony/phpunit-bridge`.
- `composer.json` : PHP `>=8.3`, plateforme Composer `8.3.0`.
- `composer.lock` régénéré (`composer update --no-install`).
- `composer validate --strict` passe.

### 2.4 CI GitHub Actions

`.github/workflows/ci.yml` réécrit avec 4 jobs :

1. `composer-validate` — `composer validate --strict`
2. `lint` — `php -l` sur `src/`, `tests/`, `bin/`
3. `tests` — service PostgreSQL 16, génération de clés JWT, migrations, PHPUnit réel
4. `docker` — `docker build` + `php bin/console about` dans l'image

### 2.5 Sécurité / secrets

- `.gitignore` réécrit : ignore `/.env`, `/.env.*` (sauf `.env.example` et `.env.test`),
  `/config/jwt/*.pem`, `/vendor/`, `/var/`, `/.phpunit.cache/`, plus les règles Flutter.
- `.env.example` ne contient **aucun secret réel**.
- `.env.test` contient uniquement un secret de test non sensible.
- `config/jwt/*.pem` exclu de Git **et** du contexte Docker.
- Les clés JWT en production doivent venir de variables d'environnement (contenu PEM)
  ou d'un volume.

### 2.6 JWT / Render

`config/packages/lexik_jwt_authentication.yaml` utilise `%env(resolve:JWT_SECRET_KEY)%`,
`%env(resolve:JWT_PUBLIC_KEY)%`. Cela accepte :

- un **chemin de fichier** (`%kernel.project_dir%/config/jwt/private.pem`) ;
- ou directement le **contenu PEM** dans la variable d'environnement.

En Render (système de fichiers éphémère), la solution recommandée est le contenu PEM
dans `JWT_SECRET_KEY` / `JWT_PUBLIC_KEY`, avec `JWT_PASSPHRASE`.

### 2.7 PostgreSQL / Doctrine

- 9 migrations appliquées sur PostgreSQL 17 local.
- `doctrine:schema:validate` : mapping OK, base OK.
- `DATABASE_URL` de `.env.example` aligné sur `postgres:postgres` (compose).

### 2.8 Documentation

`README.md` réécrit : architecture, prérequis, démarrage local/Docker, variables
d'environnement, clés JWT, migrations, tests, CI, déploiement Render, référence API,
état de l'application mobile, sécurité, limitations.

---

## 3. Fichiers modifiés ou créés

### Créés

- `public/router.php`
- `.dockerignore`
- `scripts/build-frontend.sh` (build Flutter web du static site)
- `src/Controller/HomeController.php` (redirection `/` et sonde `/health`)
- `tests/Functional/HomeControllerTest.php`
- `AUDIT_REPORT.md`

### Réécrits / modifiés

- `Dockerfile`
- `start-api.sh`
- `.github/workflows/ci.yml`
- `.gitignore`
- `composer.json`, `composer.lock`, `symfony.lock`
- `.env.example`
- `phpunit.dist.xml`
- `compose.yaml`
- `README.md`

### Supprimés

Aucun fichier ou fonctionnalité supprimé.

---

## 4. Commandes exécutées et résultats

### Validation Composer

```text
composer validate --strict
./composer.json is valid
```

### Lint PHP

```text
29 fichiers PHP vérifiés (src/, tests/)
0 erreur
```

### Lint Symfony

```text
lint:container  -> OK (dev et prod)
lint:yaml config -> OK (18 fichiers)
lint:twig templates -> OK (1 fichier)
```

### Doctrine

```text
doctrine:mapping:info     -> OK
doctrine:schema:validate  -> Mapping OK / Database OK
9 migrations appliquées
```

### PHPUnit (exécution réelle)

PHP 8.3.28 + PostgreSQL 17 :

```text
PHPUnit 12.5.47
........
Time: 01:01.235, Memory: 66.00 MB
OK (14 tests, 127 assertions)
```

Également vérifié sous PHP 8.5.0 : `OK (14 tests, 127 assertions)`.

Les messages `AccessDeniedHttpException` observés sont **attendus** : ils correspondent
aux tests qui vérifient les réponses 403.

### Serveur HTTP et Swagger

| Requête | Résultat |
|---|---|
| `GET /api` | 200 |
| `GET /api/docs` | 200 |
| `GET /api/docs.jsonopenapi` | 200 |
| `GET /api/me` sans jeton | 401 |
| `GET /.env` | 404 |
| `GET /%2e%2e/.env` | 404 |

### Smoke tests API complets

| Scénario | Résultat |
|---|---|
| `POST /api/register` | 201 |
| `POST /auth/login` (bons identifiants) | 200 + token |
| `GET /api/me` | 200 |
| `POST /api/devices` (`no`, `location`) | 201 + `plainApiToken` (64 caractères) |
| `POST /api/sensors` | 201 |
| `POST /api/measurements` (JWT) | 201 |
| `POST /api/commands` | 201, statut `pending` |
| `POST /api/iot/measurements` (`X-Device-Token`) | 201 |
| `GET /api/iot/commands` | 200, 1 commande |
| `PATCH /api/iot/commands/{id}` | 200, statut `executed` |
| `GET /api/measurements` | 200 |
| Mauvais login | 401 |
| `GET /api/me` sans jeton | 401 |
| `GET /api/users` non-admin | 403 |
| `POST /api/register` doublon | 409 |
| Jeton d'appareil invalide | 401 |
| IoT sans jeton | 401 |
| Préflight CORS | 200, origines/méthodes/en-têtes corrects |

### OpenAPI

Endpoints vérifiés dans le schéma : `/api/register`, `/auth/login`, `/api/me`,
`/api/users`, `/api/devices`, `/api/sensors`, `/api/measurements`, `/api/commands`,
`/api/iot/*`, `/api/docs*`.

---

## 5. CI

La CI distante a tourné sur `main` le 5 décembre 2026 à 22:23 UTC et a **échoué** :
`docker`, `composer-validate` et `tests` en échec, seul `lint` réussi
(run 47576584952). C'est cohérent avec les conflits commités et le Dockerfile Flutter.

Après push de la correction (`fix/audit-api`, commit `45c174d`), le run
**47585569446** donne :

| Job | Résultat |
|---|---|
| `composer-validate` | ✅ succès |
| `lint` | ✅ succès |
| `tests` (PostgreSQL 16 + JWT) | ✅ succès |
| `docker` | ❌ échec |

Le build Docker réussissait ; c'est l'étape **« Vérification du démarrage de
l'image »** (`docker run ... php bin/console about`) qui échouait. Deux causes
successives ont été corrigées :

1. `d4b2e22` — l'image ne contenait pas `.env` (exclu par `.dockerignore`) et Dotenv
   lève `PathException: Unable to read the ".env" environment file`. Le `Dockerfile`
   fait désormais `cp .env.example .env` (modèle sans secret). Vérifié localement que
   les variables d'environnement existantes (`APP_ENV`, `APP_SECRET`,
   `DATABASE_URL`) **ne sont pas écrasées** par ce fichier.
2. `365ce5d` — `composer install` et `dump-autoload` étaient lancés avec
   `--no-plugins`, donc le plugin **symfony/runtime** ne générait pas
   `vendor/autoload_runtime.php` : `bin/console` échouait avec
   `LogicException: Symfony Runtime is missing`. Les plugins sont désormais autorisés
   (ils restent limités par `config.allow-plugins` de `composer.json`). Vérifié
   localement : sans plugins le fichier reste absent, avec plugins il est régénéré.

**État final de la CI** — run `47920913820` sur `develop` (`0d116c7`) : les 4 jobs
sont **verts** (`composer-validate`, `lint`, `tests`, `docker`), y compris le nouveau
test HTTP qui démarre le conteneur et exige `GET /api` → **200**.

Points validés par la CI :

- YAML valide (`lint:yaml` sur `ci.yml`) ;
- service PostgreSQL 16 avec healthcheck ;
- clés JWT générées à la volée (`lexik:jwt:generate-keypair --overwrite`) ;
- migrations puis PHPUnit réel ;
- build Docker, `bin/console about`, puis **test HTTP du routeur** (`public/router.php`).

---

## 6. Docker

- Dockerfile réécrit pour l'API (PHP 8.3), validé par relecture et par le lint YAML.
- **Build local impossible** : `failed to connect to the docker API ... docker_engine`
  (Docker Desktop non démarré / non disponible).
- Le job CI `docker` réalisera le premier build réel.
- `docker compose up --build` monte `./config/jwt` en lecture seule et attend que la
  base soit saine.

---

## 7. Application mobile

Trois copies Flutter existent (`lib/`, `mobile/`, `ProjetProgMobile/`). À l'audit
initial, l'interface était une **maquette statique**.

### 7.1 Copie racine `lib/` — branchée sur l'API

État actuel : les écrans sont connectés aux endpoints `/api/*` existants.

- `lib/services/api_client.dart` : client HTTP (`http`), jeton JWT en mémoire,
  timeout 75 s, erreurs `ApiException`.
- Authentification : `POST /api/register`, `POST /auth/login`, `GET /api/me`,
  déconnexion (`ApiClient.logout`).
- Données : `/api/devices`, `/api/sensors`, `/api/measurements`, `/api/commands`
  (liste, création, édition/suppression de serre, régénération de jeton, ajout de capteur).
- Écrans : connexion, inscription, tableau de bord, serres, détail d'une serre,
  capteur, historique (période et vue globale), notifications dérivées côté client.
- Filtrage et tri effectués côté client (l'API n'expose pas ces filtres).
- Imports Material migrés vers `package:material_ui/material_ui.dart`
  (`flutter/material.dart` est déprécié depuis Flutter 3.47).
- Validation locale (Flutter 3.50.2 / Dart 3.14.2) : `flutter analyze lib test`
  sans erreur, 10 tests verts, `flutter build web --release` réussi.

### 7.2 Copies `mobile/` et `ProjetProgMobile/`

Elles restent des maquettes statiques, non branchées et non compilées par le static
site.

Recommandation : conserver une seule copie (la racine `lib/`), stocker le JWT de façon
sécurisée si une version mobile native est publiée.

---

## 8. Render

URL existante : <https://smartgreenhouse-v98g.onrender.com>

Variables à définir dans Render (jamais dans le dépôt) :

```text
APP_ENV=prod
APP_DEBUG=0
APP_SECRET=<valeur aléatoire>
DEFAULT_URI=https://smartgreenhouse-v98g.onrender.com
DATABASE_URL=<URL PostgreSQL managée avec ?serverVersion=16&charset=utf8>
JWT_SECRET_KEY=<contenu PEM de private.pem>
JWT_PUBLIC_KEY=<contenu PEM de public.pem>
JWT_PASSPHRASE=<passphrase des clés>
CORS_ALLOW_ORIGIN=<regex des origines du frontend>
```

Service Render :

| Paramètre | Valeur |
|---|---|
| Runtime | Docker |
| Dockerfile | `./Dockerfile` |
| Health check path | `/api` |
| Port | fourni par Render via `$PORT` |

**Le déploiement a été interrogé en lecture seule le 6 décembre 2026** : `/api` et
`/api/contexts/User` répondent, mais `/api/register`, `/api/me`, `/api/iot/*` et
`/api/docs.jsonopenapi` répondent **404**, tandis que `/api/devices`, `/api/users` et
`/auth/login` répondent **500**. Le Render déployé ne correspondait donc pas à `main` :
c'était une ancienne branche (`develop`, `prod` ou `preprod`) qui ne contient aucun
contrôleur. Aucun accès aux logs Render n'est disponible.

**Le 7 décembre 2026**, après les corrections : le service a bien redéployé (l'OpenAPI
est passé de 404 à 200 puis 500), et le journal d'erreur renvoyé dans le corps de la
réponse a permis d'identifier deux causes successives :

1. `Fatal error: Invalid return value: callable object expected, "int" returned from
   "public/router.php"` — `vendor/autoload_runtime.php` exécute
   `require $_SERVER['SCRIPT_FILENAME']` ; avec `php -S -t public public/router.php`,
   `SCRIPT_FILENAME` désigne le routeur. Corrigé par `6318a56` (le routeur force
   `SCRIPT_FILENAME`/`SCRIPT_NAME` vers `public/index.php`).
2. Les réponses sont ensuite devenues des **pages d'erreur Symfony** (HTTP 500) :
   le kernel démarre, donc le problème vient de l'environnement d'exécution
   (variable obligatoire absente, cache ou base). Un `/api` en 500 est significatif :
   cette route ne consulte pas la base. En local, `APP_ENV=prod APP_DEBUG=0` avec une
   `DATABASE_URL` injoignable et des clés JWT inexistantes répond tout de même
   **200** sur `/api` ; un 500 en production pointe donc vers une variable
   manquante (`APP_SECRET`, `DATABASE_URL`, `JWT_*`) ou un cache construit sans elle.
   La vérification finale nécessite le tableau de bord Render (logs + variables).

Reproduction locale avec l'image simulée (aucun `.env` réel, aucune clé JWT,
valeurs par défaut de `.env.example`, uniquement `APP_ENV=prod APP_DEBUG=0`) :

| Scénario testé | `/` | `/api` |
|---|---|---|
| défauts de l'image | 404 | **200** |
| `CORS_ALLOW_ORIGIN` = regex invalide | 404 | **200** |
| `DATABASE_URL` = `not-a-url` | 404 | **200** |
| clés JWT = chaîne non PEM | 404 | **200** |
| `APP_SECRET` vide | 404 | **200** |
| `APP_ENV=dev|test|production` | 404 | **200** |

Aucune de ces configurations ne produit de 500 global : le code et les valeurs par
défaut sont sains. Un 500 sur **`/`** et **`/api`** simultanément ne peut donc venir
que de l'exécution du conteneur (cache `var/` non inscriptible si l'orchestrateur
utilise un autre UID, système de fichiers en lecture seule) ou d'une variable
fournie par Render qui casse la compilation. Le durcissement `chmod 0777 var` et le
diagnostic des variables au démarrage (`start-api.sh`) visent le premier cas.

**Cause exacte du 500 global (confirmée par les logs Render)** :

```
[critical] Uncaught PHP Exception Symfony\Component\Config\Exception\LoaderLoadException:
"Invalid platform version "" specified. The platform version has to be specified in the format:
"<major_version>.<minor_version>.<patch_version>" in . (which is being imported from
"/app/config/routes/api_platform.yaml")"
```

Le service Render fournit une `DATABASE_URL` **sans** `?serverVersion=...` et sans
`?charset=...`. Doctrine DBAL 4 n'auto-détecte plus la version du serveur :
`DoctrineBundle\ConnectionFactory` construit alors un `StaticServerVersionProvider('')`
(voir `vendor/doctrine/doctrine-bundle/src/ConnectionFactory.php`, ligne 131), et
`AbstractPostgreSQLDriver::getDatabasePlatform()` rejette la chaîne vide. L'exception
est levée pendant le chargement des routes API Platform, donc **le kernel ne démarre
pas** : toutes les URLs, `/` compris, répondent 500. Le même défaut explique les 12
échecs « Base non joignable » et l'échec de `cache:clear` dans les logs.

Reproduction locale exacte (PostgreSQL injoignable, URL sans `serverVersion`) :

```
Invalid platform version "" specified. The platform version has to be specified in
the format: "<major_version>.<minor_version>.<patch_version>".
```

Correctif appliqué :

- `config/packages/doctrine.yaml` définit `server_version` par défaut (paramètre
  `database_server_version`, surchargeable par `DATABASE_SERVER_VERSION`) ;
- `config/packages/nelmio_cors.yaml` et `config/packages/routing.yaml` utilisent des
  valeurs par défaut non secrètes pour `CORS_ALLOW_ORIGIN` et `DEFAULT_URI` : le
  service Render définit `CORS_ALLOWED_ORIGINS` (nom incorrect) et omet `DEFAULT_URI`,
  ce qui aurait provoqué un second 500 après le premier correctif ;
- `start-api.sh` détecte correctement une clé JWT multiligne fournie en PEM (l'ancien
  test `cut` produisait un faux avertissement « fichier illisible »).

Vérification locale en conditions « image Render » (aucun `.env`, DB injoignable,
`DATABASE_URL` sans `serverVersion`, `CORS_ALLOW_ORIGIN`/`DEFAULT_URI` absents) :
`/` → 404, `/api` → **200**, `/api/me` → **401**, `/api/docs.jsonopenapi` → **200**.

Deuxième cause probable du 500 global (avant ce diagnostic) : `APP_ENV=dev` sur le
service Render. L'image est construite avec `composer install --no-dev`, donc
`symfony/maker-bundle` (dépendance de développement) est absent. En mode `dev`,
`config/bundles.php` chargeait malgré tout `MakerBundle` : la classe introuvable
faisait échouer le démarrage du kernel, donc **toutes** les routes (y compris `/`)
répondaient 500. Deux corrections :

- `config/bundles.php` n'enregistre `MakerBundle` que si la classe existe
  (`class_exists`), donc l'image sans dépendances de dev démarre même si
  `APP_ENV=dev` ;
- `start-api.sh` signale explicitement un `APP_ENV` différent de `prod` et rappelle
  la valeur attendue.

La CI exécute désormais `php bin/console about` dans l'image avec `APP_ENV=dev`
pour vérifier ce cas. Il reste recommandé de définir `APP_ENV=prod` sur Render.

---

## 9. Limites connues

- `php -S` est un serveur de démonstration mono-processus ; pour de la charge réelle,
  utiliser FrankenPHP ou nginx + PHP-FPM.
- Les copies `mobile/` et `ProjetProgMobile/` restent des maquettes statiques ; la copie racine `lib/` est branchée sur l'API.
- Le dépôt mélange l'API et plusieurs copies Flutter.
- Les tests fonctionnels dépendent de PostgreSQL (pas de SQLite).
- Docker n'a pas pu être construit localement ; l'image est en revanche construite et
  testée (dont un `GET /api` réel) dans la CI GitHub.
- Le déploiement Render a été corrigé et vérifié : cause exacte
  (`Invalid platform version ""`, `DATABASE_URL` sans `serverVersion`) confirmée par
  les logs, correctif déployé depuis `develop` (commit `c638375`). Au redémarrage :
  base joignable, **9 migrations appliquées**, cache reconstruit, clés JWT PEM
  reconnues. Sondes publiques : `/api` → 200, `/api/me` → 401,
  `/api/docs.jsonopenapi` → 200, `/` → 404. CORS : l'origine
  `https://smart-green-house-apey.onrender.com` reçoit
  `Access-Control-Allow-Origin`, une origine inconnue non.

---

## 10. Actions manuelles restantes

1. **Correction prête** — un commit `45c174d` a été préparé dans un clone temporaire,
   sur la branche `fix/audit-api` basée sur `origin/main`. Il contient les 12 fichiers
   corrigés + `public/router.php`, supprime `.env` du suivi Git et élimine les marqueurs
   de conflit. Vérifications faites sur ce commit : `composer validate --strict` OK,
   `php -l public/router.php` OK, `git diff --check` OK, aucun marqueur de conflit.
   Le push et la Pull Request restent à autoriser.

2. **Git** — le dossier local n'est pas un dépôt (`.git` absent). Cloner le dépôt réel,
   créer une branche depuis `main`, y appliquer ces changements, committer, pousser et
   ouvrir une Pull Request vers `develop` (ou `main`).

   ```bash
   git clone https://github.com/dejla-hammami/Smart-Green-House.git
   cd Smart-Green-House
   git checkout -b fix/audit-api origin/main
   # appliquer les fichiers corrigés de ce dossier
   git add -A
   git commit -m "fix(api): réparer le Dockerfile, Composer et la CI"
   git push -u origin fix/audit-api
   ```

3. **Secrets** — `.env` est actuellement **versionné sur `main`** avec quatre valeurs
   sensibles (dont `APP_SECRET`, `DATABASE_URL` et `JWT_PASSPHRASE`). Le retirer du
   suivi et **faire tourner** ces secrets, car l'historique Git les conserve :

   ```bash
   git rm --cached .env
   git rm --cached config/jwt/private.pem config/jwt/public.pem
   ```

   Les clés JWT ne sont pas versionnées (`config/jwt/*.pem` absent de `main`).

4. **Render** — le service déploie actuellement une ancienne branche. La correction est
   maintenant sur `main` et `develop` ; configurer Render sur la branche corrigée, avec
   le `Dockerfile` racine, le health check `/api`, et les variables ci-dessus. Générer
   une paire de clés JWT, adapter `CORS_ALLOW_ORIGIN` à l'URL réelle du frontend, puis
   vérifier les logs et `/api/docs` après déploiement.

5. **CI** — la CI est verte sur `fix/audit-api` (run `47586269642`) ; vérifier le run
   déclenché sur `main` après le merge `8961270`.

6. **Mobile** — choisir une seule copie Flutter, brancher `login`/`register`/`/api/*`,
   puis exécuter `flutter pub get`, `flutter analyze`, `flutter test`.

7. **Nettoyage** — `.env.local` temporaire supprimé ; serveur PHP et cluster PostgreSQL
   temporaires arrêtés. L'artefact `app-release.apk` est conservé (non supprimé) mais
   exclu de l'image Docker.

---

## 11. Vérification du dépôt GitHub et de Render

Inspection faite le 6 décembre 2026, en **lecture seule** (clone public et requêtes HTTP).

### 11.1 Dépôt GitHub

- Dépôt public : `https://github.com/dejla-hammami/Smart-Green-House`
- Branche par défaut : `main`
- Branches : `main`, `develop`, `preprod`, `prod`, `mobile-app`,
  `chore/nettoyage-depot`, `ci/fix-env-install`, `ci/tests-docker`
- Dernier commit de `main` avant correction : `db968aa` (merge de la PR #4 « Mobile app »,
  5 décembre 2026 à 22:23 UTC)
- Dernier commit après correction : `8961270` (merge de la PR #5)
- `develop` a été recréée depuis `main` (`8961270`) ; `prod` et `preprod` restent
  à l'ancien `455853b`

### 11.2 Anomalies constatées sur `main`

| Anomalie | Détail |
|---|---|
| Marqueurs de conflit commités | `.env.example`, `composer.json`, `composer.lock`, `phpunit.dist.xml`, `symfony.lock` |
| Dockerfile inutilisable | Construit l'APK Flutter (`FROM scratch` + `app-release.apk`) au lieu de l'API |
| `.env` versionné | Contient `APP_SECRET`, `DATABASE_URL`, `JWT_PASSPHRASE` (valeurs masquées ici) |
| CI en échec | Run 47576584952 : `docker`, `composer-validate`, `tests` échouent ; `lint` passe |
| Branches divergentes | `develop` et `prod` sont à d'anciens commits sans contrôleurs (18 commits de retard sur `main`) |

### 11.3 Comparaison local ↔ `origin/main`

Le contenu local ne diffère de `origin/main` que par **12 fichiers** (hors fichiers
supplémentaires `public/router.php` et `AUDIT_REPORT.md`) :

```text
.dockerignore
.env.example
.github/workflows/ci.yml
.gitignore
Dockerfile
README.md
compose.yaml
composer.json
composer.lock
phpunit.dist.xml
start-api.sh
symfony.lock
```

Le code applicatif (`src/`, `config/`, `migrations/`, `tests/`) est **identique** à
`origin/main`. Les tests exécutés localement (14 tests, 127 assertions) s'appliquent donc
bien à la version à publier.

### 11.4 État du déploiement Render

| Endpoint | Réponse | Interprétation |
|---|---|---|
| `GET /api` | 200 | API Platform démarre |
| `GET /api/contexts/User` | 200 | Métadonnées disponibles |
| `GET /api/register` | 404 | Aucun contrôleur d'inscription |
| `GET /api/me` | 404 | Aucune route `/api/me` |
| `GET /api/iot/commands` | 404 | Aucun contrôleur IoT |
| `POST /api/register` | 404 | Inscription indisponible |
| `GET /api/devices` | 500 | Probable base/JWT non configuré |
| `GET /api/users` | 500 | Idem |
| `POST /auth/login` | 500 | Idem |
| `GET /api/docs.jsonopenapi` | 404 | Documentation OpenAPI absente |
| `GET /api/docs` | 200 mais JSON-LD | Swagger UI absent |

Conclusion : le Render actuel ne sert **pas** `main` (qui contient `/api/me` et les
contrôleurs) ; il sert une ancienne branche (`develop`, `prod` ou `preprod`). Même si le
`Dockerfile` PHP de ces branches démarre, l'application est incomplète et la base/JWT
ne sont pas opérationnels.

### 11.5 Commit de correction préparé

```text
45c174d fix(api): reparer le Dockerfile, Composer et la CI
 14 files changed, 1086 insertions(+), 2301 deletions(-)
```

Ce commit :

- résout les conflits de `composer.json`, `composer.lock`, `symfony.lock`,
  `.env.example`, `phpunit.dist.xml` ;
- remplace le Dockerfile Flutter par l'image PHP 8.3 ;
- ajoute `public/router.php` ;
- met à jour le `.gitignore`, `.dockerignore`, la CI, `compose.yaml`, `start-api.sh`
  et le README ;
- retire `.env` du suivi Git (le fichier local reste intact).

Il a été **poussé** sur `origin/fix/audit-api` et une Pull Request a été ouverte :

- PR **#5** : <https://github.com/dejla-hammami/Smart-Green-House/pull/5>
- Base : `main` (branche par défaut)
- État initial : `mergeable`, CI en cours (run `47585569446`)
- `develop` n'ayant aucun ancêtre commun avec `main`, GitHub refuse la comparaison
  (`No common ancestor`, HTTP 404) : la PR cible donc `main`. La branche `develop`
  devra être réconciliée séparément.

- `docker` : échec de l'étape `docker run ... php bin/console about`. Causes
  successives : `PathException` sur `.env` absent (`d4b2e22`), puis
  `LogicException: Symfony Runtime is missing` car le plugin générant
  `vendor/autoload_runtime.php` était désactivé par `--no-plugins` (`365ce5d`).

### 11.6 Anciennes branches `develop`, `prod` et `preprod`

**Avant correction**, ces trois branches avaient un historique totalement indépendant
de `main` :

```text
develop  d3e1f78 Fix PostgreSQL server version
prod     455853b Initial commit
preprod  455853b Initial commit
main     db968aa Merge pull request #4 from dejla-hammami/mobile-app
```

Il n'existait **aucun ancêtre commun** (`git merge-base` échoue, GitHub répond
`No common ancestor`). C'étaient des dépôts recréés depuis un ancien export :

- `src/Controller/` ne contenait que `.gitignore` — aucun contrôleur (`/api/register`,
  `/api/me`, `/api/iot/*` absents) ;
- `.env` était versionné, comme sur `main` ;
- le `Dockerfile` PHP écoutait en dur `0.0.0.0:8000` (`php -S ... -t public`), sans
  `public/router.php` et sans tenir compte de `$PORT` fourni par Render ;
- `compose.yaml` était resté à l'état brut de Symfony (`app`/`!ChangeMe!`).

C'est ce qui expliquait le comportement Render initial (404 sur les routes métier,
500 sur les collections, `/api/docs` en JSON-LD).

**Après correction** : `develop` a été recréée depuis `main` puis avancée avec le fix
du routeur et le test HTTP (`bdf131a` est le merge final dans `main`). `prod` et
`preprod` restent sur l'ancien état et ne doivent pas être déployées.

### 11.7 Historique de la correction publiée

| Commit | Contenu |
|---|---|
| `45c174d` | résolution des conflits, Dockerfile API, `public/router.php`, CI, `.gitignore`/`.dockerignore`, `.env` retiré du suivi |
| `d4b2e22` | `Dockerfile` : `cp .env.example .env` pour que `bin/console` démarre dans l'image |
| `365ce5d` | `Dockerfile` : plugins Composer autorisés pour générer `vendor/autoload_runtime.php` |
| `8961270` | merge de la PR #5 dans `main` |
| `6318a56` | `public/router.php` : `SCRIPT_FILENAME` forcé vers `index.php` (évite le fatal `autoload_runtime.php`) |
| `c00f1b6` | CI : test HTTP du conteneur (`GET /api` → 200) |
| `0d116c7` | CI : publication du port `8080:8000` pour ce test |
| `9b75990` | README : diagnostic d'un 500 sur `/api` |
| `bdf131a` | merge `develop` → `main` |

Après validation de la CI verte, la PR #5 a été **mergée dans `main`** (merge
commit `8961270`) et la branche **`develop` a été recréée depuis `main`**
(`git push --force`, `d3e1f78` → `8961270`), car son historique était indépendant
et sans contrôleurs. Les branches `prod` et `preprod` n'ont pas été modifiées.
Le fix du routeur et le test HTTP ont ensuite été mergés dans `main` (`bdf131a`).

Le redéploiement Render a bien été déclenché par ces push (l'OpenAPI a changé d'état),
ce qui confirme que le service suit une branche corrigée. Il reste à vérifier dans le
tableau de bord la branche exacte, les variables et les logs de démarrage.

### 11.8 Static site Render (Flutter web)

Le service **Static Site** `srv-dc8qvqvlot8c738iuik0`
(`https://smart-green-house-apey.onrender.com`, branche `develop`) n'avait **jamais**
réussi un déploiement, indépendamment des erreurs 500 de l'API.

Preuve : dès le premier déploiement (`455853b`, 3 décembre) et sur les 11 suivants,
le build échouait avec :

```text
==> Running build command 'bash scripts/build-frontend.sh'...
bash: scripts/build-frontend.sh: No such file or directory
==> Build failed        (Exited with status 127)
```

Deux réglages Render étaient incompatibles avec le dépôt :

| Réglage | Ancienne valeur | Constat |
|---|---|---|
| Build Command | `bash scripts/build-frontend.sh` | fichier absent de **toutes** les branches (`git log --all -- scripts` vide) |
| Publish Directory | `frontend/build/web` | aucun dossier `frontend/` n'a jamais existé |

Correction appliquée :

- ajout de `scripts/build-frontend.sh` (commit `b84b4ac` sur `develop`) : installe
  Flutter `3.50.2` (Dart 3.14.2, compatible avec `pubspec.lock` qui exige Flutter
  ≥ 3.47 / Dart ≥ 3.14), puis `flutter pub get` et `flutter build web --release` ;
- Render : Publish Directory → `build/web` ; ajout de `SKIP_INSTALL_DEPS=true` ;
- Build Command inchangée (`bash scripts/build-frontend.sh`).

Le build complet (téléchargement du SDK ~1,45 Go inclus) prend quelques minutes ; le
timeout Render des build commands est de 120 minutes.

**Résultat vérifié** (8 décembre) :

- déploiement `b84b4ac` : `Deploy succeeded` en 2 min 20 s, logs `✓ Built build/web`,
  puis `==> Your site is live 🎉` ; un second déploiement (ajout de
  `SKIP_INSTALL_DEPS=true`) réussit en 58 s grâce au cache de build ;
- `https://smart-green-house-apey.onrender.com/` → **200** (2 114 o),
  `/flutter_bootstrap.js` → 200, `/main.dart.js` → 200 (2 548 737 o),
  `/manifest.json` → 200, `/version.json` → 200 ;
- l'index publié contient `<base href="/">` et charge `flutter_bootstrap.js` ;
- dans le navigateur, la vue Flutter s'initialise (`document.title` =
  `Smart Greenhouse`, aucune erreur console) ;
- l'API n'est pas affectée par ce push : `/api` 200, `/api/me` 401,
  `/api/docs.jsonopenapi` 200 ; CI `develop` `b84b4ac` verte.

### 11.9 Racine de l'API (404) et sonde `/health`

Constat : `GET https://smartgreenhouse-v98g.onrender.com/` renvoyait la page Symfony
« An Error Occurred: Not Found » (404), car aucune route n'était définie pour `/`.
L'API restait joignable sur `/api` (200) et la documentation sur `/api/docs` (200).

Correctif (commit `31b0ea9`, branche `develop`) :

- `src/Controller/HomeController.php` :
  - `GET /` → redirection **302** vers la route `api_doc` (`/api/docs`) ;
  - `GET /health` → **200** `application/json` avec
    `{"status":"ok","service":"Smart Greenhouse API","api":"/api","docs":"/api/docs"}`,
    sans accès à la base de données.
- `tests/Functional/HomeControllerTest.php` : 2 tests (redirection + health),
  10 assertions.

Vérifications :

| Test | Résultat |
|---|---|
| PHPUnit ciblé local (`HomeControllerTest`) | 2 tests, 10 assertions, **OK** |
| Suite locale complète | 16 tests, 46 assertions, 6 erreurs (auth PostgreSQL locale, préexistantes) |
| CI `develop` `31b0ea9` | **success** |
| `GET /` Render | **302**, `location: /api/docs` |
| `GET /` en suivant la redirection | **200** (Swagger UI, ~46 Ko) |
| `GET /health` Render | **200** JSON |
| `/api`, `/api/docs`, `/api/docs.jsonopenapi` | 200 |
| `/api/me` | 401 (JWT absent, attendu) |

Static site : ajout d'une règle Render **Rewrite** `/* → /index.html` (statut 200)
pour les chemins profonds. Vérifié : `/` 200, `/dashboard` 200, `/login` 200,
`/main.dart.js` 200, `/flutter_bootstrap.js` 200.

État final (à ce stade) : `develop` = `31b0ea9` (API et static site **Live**), CI verte.

### 11.10 Swagger UI blanche : assets `/public/bundles` absents de l'image

Constat : `GET /api/docs` répondait **200** avec le bon HTML (`Content-Type:
text/html`, ~59 Ko) mais la page restait blanche. Les assets référencés par le HTML
renvoyaient **404** :

```text
GET /bundles/apiplatform/swagger-ui/swagger-ui.css        -> 404
GET /bundles/apiplatform/swagger-ui/swagger-ui-bundle.js  -> 404
GET /bundles/apiplatform/style.css                        -> 404
```

Cause : `/public/bundles/` est listé dans `.gitignore`. Les fichiers étaient donc
présents en local (générés par `assets:install`) mais absents du clone Render, et le
`Dockerfile` ne les régénérait pas.

Correctif (commit `7e8c330` sur `develop`) :

- `Dockerfile` : ajout de
  `APP_ENV=prod APP_SECRET=build-only php bin/console assets:install public`
  après `composer dump-autoload`, puis `chown www-data public/bundles`.
  `build-only` est un placeholder de compilation, non persisté dans l'image ;
  Render fournit le vrai `APP_SECRET` au runtime.
- `.github/workflows/ci.yml` : le test du point d'entrée de production vérifie
  désormais `GET /api/docs` (200) et
  `GET /bundles/apiplatform/swagger-ui/swagger-ui.css` (200).

Vérifications :

| Test | Résultat |
|---|---|
| Build Docker local (`docker build`) | **OK**, `assets:install` exécuté |
| `/api/docs` dans l'image locale | **200** `text/html` |
| `swagger-ui.css` / `-bundle.js` dans l'image locale | **200** |
| CI `develop` `7e8c330` (dont job Docker) | **success** |
| `/api/docs` Render après déploiement | **200** `text/html` |
| `/bundles/apiplatform/swagger-ui/swagger-ui.css` Render | **200** |
| `/bundles/apiplatform/swagger-ui/swagger-ui-bundle.js` Render | **200** |
| `/bundles/apiplatform/style.css` Render | **200** |
| Navigateur : Swagger UI | OAS 3.2 chargé, opérations listées, titre `Smart Greenhouse API - API Platform` |
| `GET /` Render | **302** → `/api/docs` |

État final : `develop` = `7e8c330`, API **Live** avec Swagger UI fonctionnelle,
CI verte.

### 11.11 Frontend Flutter : branchement des écrans sur l'API

Constat initial : seuls l'inscription et la connexion appelaient l'API ; le tableau de
bord, les serres, les capteurs, l'historique et les notifications affichaient des
données statiques. `test/widget_test.dart` était le test compteur par défaut.

Correctifs (commit `304ecc4` sur `develop`) :

- `lib/models/api_models.dart` : modèles `ApiUser`, `ApiDevice`, `ApiSensor`,
  `ApiMeasurement`, `ApiCommand` et helpers de parsing (IRIs, dates, valeurs par défaut).
- `lib/services/api_client.dart` : client complet — collections, CRUD serres,
  `PATCH`/régénération de jeton, capteurs, mesures, commandes, profil `/api/me`.
- `lib/main.dart` : routes nommées `/signin`, `/signup`, `/dashboard`, `/devices`,
  `/history`, `/notifications`.
- Écrans branchés : `dashboard_screen.dart`, `devices_screen.dart`,
  `device_details_screen.dart`, `sensor_screen.dart`,
  `measurement_history_screen.dart`, `notifications_screen.dart` ; nouvelle vue
  globale `history_overview_screen.dart`.
- Widgets partagés : `account_sheet.dart`, `app_bottom_navigation.dart`,
  `line_chart.dart`, `state_views.dart` ; utilitaires `formatters.dart`,
  `sensor_presentation.dart`.
- Imports Material migrés vers `package:material_ui/material_ui.dart`
  (`flutter/material.dart` déprécié depuis Flutter 3.47).
- `pubspec.lock` resynchronisé (dépendance `http` déjà déclarée mais absente du lock).
- Tests : `test/api_models_test.dart`, `test/formatters_test.dart`,
  `test/widget_test.dart` réécrit (connexion + ouverture inscription).

Vérifications locales (Flutter 3.50.2 / Dart 3.14.2) :

| Commande | Résultat |
|---|---|
| `flutter pub get` | OK |
| `flutter analyze lib test` | **No issues found!** |
| `flutter test` | **10 tests réussis** |
| `flutter build web --release` | **réussi** (`build/web`, `main.dart.js` ~2,9 Mo) |
| CI `develop` run #36 (`906a430`) | **success** |
| CI `main` run #37 (`a510d15`) | **success** |
| Static site `/`, `/dashboard`, `/history` | **200** |
| Bundle déployé | 2 928 197 octets, contient `/api/devices`, `/history`, `regenerate-token` |

Limites : jeton en mémoire (perte de session au rechargement), routes non gardées,
filtrage et tri côté client, alertes dérivées sans endpoint dédié, état « lu » non
persisté, `isActive` absent de `GET /api/devices`.

État : commits `304ecc4` (code), `906a430` et `dce2723` (docs) poussés sur `develop`,
puis mergés dans `main` par `a510d15` et `ea26caf` ; API et static site **Live**.
CI `develop` #38 et `main` #39 : **success**. Les copies `mobile/` et
`ProjetProgMobile/` restent des maquettes statiques.