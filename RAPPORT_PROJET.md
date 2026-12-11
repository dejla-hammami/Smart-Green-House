# Rapport de projet — Smart Greenhouse

**Date du rapport :** 11 décembre 2026
**Périmètre :** dépôt `dejla-hammami/Smart-Green-House`, API Symfony sur Render, frontend Flutter web sur Render, CI GitHub Actions.
**Branche de référence :** `develop` — commit `906a430`
**Méthode :** lecture du dépôt, vérification de l'historique Git, consultation de la CI GitHub Actions, appels HTTP réels sur les deux services Render, test fonctionnel complet inscription → connexion → suppression.

> Ce rapport ne contient aucun secret. Les valeurs sensibles n'ont pas été recopiées.
> Les push, merge et déploiements décrits au § 14 ont été effectués après autorisation explicite.

---

## 1. Résumé exécutif

Smart Greenhouse est une application de supervision de serre connectée composée de deux livrables :

1. **Une API REST** (Symfony 7.4, API Platform 5, PostgreSQL 16, JWT) déployée en Docker sur Render.
2. **Une application Flutter** (web via un static site Render, et shells Android/iOS) dont les écrans sont désormais branchés sur l'API réelle.

**État général : fonctionnel et démontrable.**

- L'API est en ligne, la documentation Swagger s'affiche, l'authentification JWT fonctionne.
- Le parcours réel **inscription → connexion → profil → suppression de compte** a été exécuté avec succès sur la production.
- Le frontend web est déployé, les deep links (`/dashboard`) sont servis correctement, et le bundle contient bien les appels `/api/register` et `/auth/login`.
- La CI GitHub Actions est verte sur `develop` (run #36) et sur `main` (run #37), avec 4 contrôles : Composer, lint PHP, PHPUnit + PostgreSQL, build et démarrage Docker.

**Points forts :**

- Séparation nette des deux authentifications : JWT pour les utilisateurs, jeton d'appareil haché en SHA-256 pour l'IoT.
- Règles de propriété appliquées à la fois sur les collections (`CurrentUserExtension`) et sur les opérations unitaires (expressions de sécurité API Platform).
- CI sérieuse : elle construit l'image, exécute le vrai point d'entrée `start-api.sh`, vérifie `/api`, `/api/me` (401) et les assets Swagger.
- Correctifs de production déjà validés (DBAL 4, routeur, assets Swagger, build Flutter, rewrite SPA).

**Risques principaux :**

1. **Secrets présents dans l'historique Git** : d'anciens fichiers `.env` ont été commités puis retirés du suivi. Les valeurs doivent être considérées comme compromises. La rotation est **en attente d'autorisation**.
2. **Pas de limitation de débit** sur `/auth/login` et `/api/register` : bruteforce et création massive de comptes possibles.
3. **Frontend branché et publié** : les écrans (tableau de bord, serres, capteurs, historique, notifications) utilisent l'API ; commits `304ecc4`/`906a430` poussés et déployés sur `develop`, puis mergés dans `main` (`a510d15`). Limites restantes : jeton en mémoire, filtrage côté client, alertes dérivées.
4. **Serveur PHP intégré (`php -S`)** : mono-processus, adapté à une démo, pas à une charge réelle.
5. **Santé non représentative** : `/health` et le healthcheck Docker interrogent `/api`, qui ne touche pas la base ; une panne PostgreSQL après démarrage n'est pas détectée.
6. **Dette de structure** : trois copies de l'application Flutter, un APK de ~46 Mo versionné, pas de job CI Flutter ; divergence `main`/`develop` résolue par le merge `a510d15`.

**Conclusion :** le projet est **prêt pour une démonstration ou un POC**, pas encore pour une production à trafic réel. Les actions P0 du § 16 doivent être traitées avant toute mise en production.

---

## 2. Périmètre et vérifications effectuées

| Élément | Valeur constatée |
|---|---|
| Dépôt | `dejla-hammami/Smart-Green-House` |
| Branche de travail | `develop` |
| Commit `develop` | `dce2723` (docs finales) ; code frontend `304ecc4`/`906a430` |
| Commit `main` | `ea26caf` — merge de `develop` |
| `prod` / `preprod` | `455853b` (ancien état, non déployé) |
| Commits accessibles depuis `develop` | 45 |
| API de production | <https://smartgreenhouse-v98g.onrender.com> |
| Frontend de production | <https://smart-green-house-apey.onrender.com> |
| CI `develop` | run **#36**, succès |
| CI `main` | run **#37**, succès |
| Déploiement API | `906a430`, statut **Live** |
| Déploiement static site | `906a430`, statut **Live** |

**Vérifications réelles exécutées le 11/12/2026 :**

| Test | Résultat |
|---|---|
| `GET /` | **302** → `/api/docs` |
| `GET /health` | **200** JSON `{"status":"ok", ...}` |
| `GET /api` | **200** `application/ld+json` |
| `GET /api/docs` (`Accept: text/html`) | **200** `text/html` |
| `GET /api/docs.jsonopenapi` | **200**, 56 116 octets, 17 chemins |
| `GET /api/me` sans jeton | **401** |
| `POST /api/register` (e-mail unique) | **201**, utilisateur créé (id 2) |
| `POST /auth/login` | **200**, JWT de 519 caractères |
| `GET /api/me` avec JWT | **200**, profil correct |
| `DELETE /api/users/2` avec JWT | **204** |
| `GET /api/me` après suppression | **401** |
| `POST /auth/login` après suppression | **401** |
| `OPTIONS /api/register` (preflight CORS) | **200**, origine du static site autorisée |
| `GET /` (static site) | **200** |
| `GET /dashboard` (deep link) | **200** |
| Bundle `main.dart.js` | 2 928 197 octets ; contient `/api/devices`, `/history`, `regenerate-token` et l'URL Render |
| Assets Swagger `swagger-ui.css` | **200** |
| `GET /history` (deep link) | **200** |
| `flutter analyze lib test` (local) | **No issues found** |
| `flutter test` (local) | **10 tests réussis** |
| `flutter build web --release` (local) | **réussi**, `build/web` généré |

Le compte de test créé pour ce contrôle a été **supprimé** à la fin (204), puis la connexion a été refusée (401) : aucun compte de test ne subsiste.

---

## 3. Architecture

```text
┌──────────────────────────────┐        ┌──────────────────────────────────┐
│  Navigateur / mobile          │        │  Objets connectés (ESP32, etc.)  │
│  Flutter web / app Flutter    │        │  X-Device-Token                  │
└──────────────┬───────────────┘        └───────────────┬──────────────────┘
               │ HTTPS                                  │ HTTPS
               ▼                                        ▼
┌──────────────────────────────┐        ┌──────────────────────────────────┐
│  Static Site Render           │        │  API Render (Docker)             │
│  srv-dc8qvqvlot8c738iuik0     │        │  srv-dc8r9ml9el5s73d6qbdg        │
│  Flutter 3.50.2 → build/web   │        │  Symfony 7.4 + API Platform 5    │
│  rewrite /* → /index.html     │        │  php:8.3-cli-alpine + php -S     │
└──────────────┬───────────────┘        └───────────────┬──────────────────┘
               │  fetch JSON + JWT                       │ Doctrine ORM
               └────────────────────────────────────────►│
                                                        ▼
                                            ┌──────────────────────────┐
                                            │  PostgreSQL managé        │
                                            │  (Render)                 │
                                            └──────────────────────────┘
```

**Caractéristiques :**

- API **stateless** : aucun cookie, aucun stockage de session serveur ; le JWT porte l'identité.
- Deux populations d'appelants : les **utilisateurs** (JWT) et les **appareils** (jeton d'appareil).
- Le static site et l'API sont deux services Render **indépendants**, tous deux branchés sur `develop`.
- Le frontend connaît l'URL de l'API à la compilation (`--dart-define=API_BASE_URL`), avec une valeur par défaut en dur.

---

## 4. Stack technique

| Couche | Technologie | Version / choix |
|---|---|---|
| Langage API | PHP | `>= 8.3`, plateforme Composer fixée à 8.3.0 |
| Framework | Symfony | 7.4 LTS |
| API | API Platform | 5.0.x (Doctrine ORM, Symfony) |
| ORM | Doctrine ORM | 3.8 |
| Base | PostgreSQL | 16 en compose/CI ; `DATABASE_SERVER_VERSION` par défaut 16 |
| Auth utilisateurs | Lexik JWT | 3.2, RS256 |
| Auth objets | Jeton d'appareil | en-tête `X-Device-Token`, hash SHA-256 en base |
| CORS | Nelmio CorsBundle | 2.6, regex d'origines |
| Documentation | OpenAPI / Swagger UI | `/api/docs`, `/api/docs.jsonopenapi` |
| Conteneur API | Docker | `php:8.3-cli-alpine`, serveur PHP intégré |
| Frontend | Flutter / Dart | Flutter 3.50.2, Dart 3.14.2 |
| Client HTTP | `package:http` | `^1.2.0` |
| CI | GitHub Actions | 4 jobs, PostgreSQL 16 |
| Hébergement | Render | 1 web service Docker + 1 static site |
| Tests API | PHPUnit | 12.5, PostgreSQL réel |

**Volumétrie du code :**

| Partie | Fichiers | Lignes |
|---|---:|---:|
| API PHP (`src/` + `tests/`) | 31 | 2 328 |
| Frontend Dart (`lib/`) | 10 | 3 248 |
| Migrations | 9 | — |
| Entités | 5 | — |

---

## 5. Structure du dépôt

| Chemin | Rôle | Observations |
|---|---|---|
| `src/` | Code de l'API | Contrôleurs, entités, repositories, sécurité, processors |
| `config/` | Configuration Symfony | `security.yaml`, `api_platform.yaml`, `nelmio_cors.yaml`, `doctrine.yaml` |
| `migrations/` | Schéma PostgreSQL | 9 migrations |
| `public/` | Point d'entrée HTTP | `index.php`, `router.php` |
| `tests/` | Tests PHPUnit | 5 fichiers, 16 méthodes |
| `Dockerfile` | Image de l'API | Extensions PHP, `assets:install`, utilisateur `www-data` |
| `start-api.sh` | Entrée de production | Cache, attente DB, migrations, `php -S` |
| `.github/workflows/ci.yml` | CI | 4 jobs |
| `lib/` | Application Flutter de référence | Celle qui est buildée et déployée |
| `web/` | Coquille Flutter web | `index.html`, manifeste, icônes |
| `scripts/build-frontend.sh` | Build du static site | Installe Flutter puis `flutter build web` |
| `mobile/` | Ancienne copie Flutter | 139 fichiers, non branchée à l'API |
| `ProjetProgMobile/` | Ancienne copie Flutter | 26 fichiers, non branchée à l'API |
| `android/`, `ios/`, `linux/`, `macos/`, `windows/` | Shells Flutter | Exclus de l'image Docker |
| `test/` | Tests Flutter racine | modèles, formatters, smoke test des écrans d'auth |
| `app-release.apk` | Artefact Android | ~46,3 Mo versionné, à sortir du dépôt |
| `README.md` | Documentation principale | Section « Application mobile » devenue obsolète |
| `AUDIT_REPORT.md` | Rapport d'audit antérieur | Sections 1 à 11.10 |

**Constat :** le dépôt mélange l'API à la racine et **trois copies** de l'application Flutter. Seule la copie racine (`lib/`) est buildée par le static site.

---

## 6. Modèle de données

### 6.1 Entités

| Entité | Table | Champs principaux | Contraintes |
|---|---|---|---|
| `User` | `` `user` `` | `id`, `firstName`, `lastName`, `email`, `roles` (JSON), `password` | e-mail unique ; e-mail normalisé en minuscules ; `roles` par défaut `[]` |
| `Device` | `device` | `id`, `no`, `location`, `apiTokenHash`, `isActive`, `lastSeenAt`, `createdAt`, `owner` | `apiTokenHash` unique ; `owner` obligatoire, `ON DELETE CASCADE` |
| `Sensors` | `sensors` | `id`, `type`, `unit`, `label`, `device` | type unique par appareil (`device_id`, `type`) ; `device` obligatoire, cascade |
| `Measurements` | `measurements` | `id`, `value` (double), `measuredAt`, `createdAt`, `sensor` | `sensor` obligatoire, cascade |
| `Commands` | `commands` | `id`, `actuator`, `action`, `durationSeconds`, `status`, `createdAt`, `executedAt`, `device`, `createdBy` | statut parmi `pending/sent/executed/failed` ; `createdBy` `ON DELETE SET NULL` |

### 6.2 Relations

```text
User 1 ──── N Device 1 ──── N Sensors 1 ──── N Measurements
  │              │
  │              └──────── N Commands
  └─────────────────────── N Commands (createdBy)
```

- Un utilisateur possède ses serres ; une serre possède ses capteurs et ses commandes.
- La suppression d'un utilisateur supprime en cascade ses serres, donc ses capteurs, mesures et commandes.
- La suppression d'un appareil supprime en cascade ses capteurs, mesures et commandes.
- La suppression d'un utilisateur met à `NULL` le champ `createdBy` des commandes qu'il a créées.

### 6.3 Rôles

| Rôle | Attribution | Portée |
|---|---|---|
| `ROLE_USER` | ajouté automatiquement à tout utilisateur | accès à ses propres ressources |
| `ROLE_ADMIN` | positionné en base ou via l'API admin | accès à toutes les ressources |
| `ROLE_DEVICE` | jeton d'appareil authentifié | routes `/api/iot/*` uniquement |

**Point d'attention :** aucun mécanisme de bootstrap ne permet de créer le premier administrateur (pas de commande CLI, pas de seed). Il faut modifier la colonne `roles` en base ou disposer d'un compte admin existant.

---

## 7. API

### 7.1 Conventions

- Format par défaut : **JSON-LD** (`application/ld+json`) ; le format JSON simple est accepté (`Accept: application/json`).
- Erreurs API Platform au format standard (`type`, `title`, `status`, `detail`), erreurs métier au format `{"error": "..."}`.
- Pagination API Platform par défaut sur les collections.
- Documentation interactive : `/api/docs` (nécessite `Accept: text/html`).
- Schéma OpenAPI : `/api/docs.jsonopenapi`.

### 7.2 Endpoints

| Méthode | Route | Auth | Description |
|---|---|---|---|
| `POST` | `/api/register` | public | Inscription (contrôleur dédié) |
| `POST` | `/auth/login` | public | Connexion → JWT + profil |
| `GET` | `/api/me` | JWT | Profil courant |
| `GET` | `/api/devices` | JWT | Serres de l'utilisateur (admin : toutes) |
| `POST` | `/api/devices` | JWT | Création d'une serre + `plainApiToken` |
| `GET` | `/api/devices/{id}` | JWT propriétaire/admin | Détail d'une serre |
| `PATCH` | `/api/devices/{id}` | JWT propriétaire/admin | Modification |
| `DELETE` | `/api/devices/{id}` | JWT propriétaire/admin | Suppression |
| `POST` | `/api/devices/{id}/regenerate-token` | JWT propriétaire/admin | Nouveau jeton d'appareil |
| `GET` | `/api/sensors` | JWT | Capteurs accessibles |
| `POST` | `/api/sensors` | JWT propriétaire de la serre | Création d'un capteur |
| `GET/PATCH/DELETE` | `/api/sensors/{id}` | JWT propriétaire/admin | Gestion d'un capteur |
| `GET` | `/api/measurements` | JWT | Mesures accessibles |
| `POST` | `/api/measurements` | JWT propriétaire de la serre | Création d'une mesure |
| `GET/PATCH/DELETE` | `/api/measurements/{id}` | JWT propriétaire/admin | Gestion d'une mesure |
| `GET` | `/api/commands` | JWT | Commandes accessibles |
| `POST` | `/api/commands` | JWT propriétaire de la serre | Création d'une commande |
| `GET/PATCH/DELETE` | `/api/commands/{id}` | JWT propriétaire/admin | Gestion d'une commande |
| `GET` | `/api/users` | JWT admin | Liste des utilisateurs |
| `POST` | `/api/users` | JWT admin | Création d'un utilisateur |
| `GET/PATCH/DELETE` | `/api/users/{id}` | propriétaire ou admin | Consultation / modification / suppression |
| `POST` | `/api/iot/measurements` | `X-Device-Token` | Envoi d'une mesure par l'objet |
| `GET` | `/api/iot/commands` | `X-Device-Token` | Commandes en attente |
| `PATCH` | `/api/iot/commands/{id}` | `X-Device-Token` | Acquittement d'une commande |

**Routes techniques :**

| Route | Réponse |
|---|---|
| `/` | 302 → `/api/docs` |
| `/health` | 200 JSON (sans accès base) |
| `/api` | 200, entrée API Platform |
| `/api/docs` | 200, Swagger UI |
| `/api/docs.jsonopenapi` | 200, OpenAPI JSON |

### 7.3 Flux d'authentification utilisateur

```text
POST /api/register   {firstName, lastName, email, password}
        │ 201 + profil (sans mot de passe)
        ▼
POST /auth/login     {email, password}
        │ 200 + { token, id, firstname, lastname, email, roles }
        ▼
GET /api/me          Authorization: Bearer <token>
        │ 200 + profil
        ▼
DELETE /api/users/{id}  Authorization: Bearer <token>
        │ 204
        ▼
Le jeton ne résout plus d'utilisateur → 401
```

**Détails vérifiés :**

- Le mot de passe est haché automatiquement (`password_hashers: auto`).
- Le JWT observé a une durée de vie de **1 heure** (`iat`/`exp` espacés de 3 600 s).
- Le payload de connexion est enrichi par `JwtUserListener` (`id`, `firstname`, `lastname`, `email`, `roles`).
- Un e-mail déjà utilisé renvoie **409**.
- Un e-mail invalide ou un mot de passe de moins de 8 caractères renvoie **400**.
- Les champs manquants ou non textuels renvoient **400**.

### 7.4 Flux IoT

1. Un utilisateur authentifié crée une serre (`POST /api/devices`) : la réponse contient un `plainApiToken` **affiché une seule fois**.
2. L'appareil envoie ses mesures avec `X-Device-Token: <jeton>` sur `/api/iot/measurements`.
3. L'appareil interroge ses commandes en attente avec `GET /api/iot/commands`.
4. L'appareil acquitte une commande avec `PATCH /api/iot/commands/{id}` (`sent`, `executed` ou `failed`).
5. Le serveur met à jour `lastSeenAt` à chaque authentification réussie de l'appareil.

**Sécurité du jeton :** seul le hash SHA-256 est stocké ; le jeton en clair n'est jamais relu depuis la base. Un jeton invalide ou un appareil inactif renvoie **401**.

### 7.5 Règles de sécurité

| Règle | Implémentation |
|---|---|
| Collections filtrées par propriétaire | `CurrentUserExtension` (Device, Sensors, Measurements, Commands) |
| Accès unitaire | expressions `security` / `securityPostDenormalize` sur chaque opération |
| Création de serre | le propriétaire est forcé à l'utilisateur courant (sauf admin) |
| Création de capteur/mesure/commande | refuse une ressource rattachée à la serre d'un autre utilisateur |
| Escalade de rôle | `UserWriteProcessor` réapplique les rôles précédents pour un non-admin |
| Administration | `ROLE_ADMIN` requis pour `/api/users` (collection et création) |
| Mot de passe | jamais sérialisé (`readable: false`), jamais renvoyé |

---

## 8. Frontend Flutter

### 8.1 Écrans

| Écran | Fichier | État |
|---|---|---|
| Connexion | `lib/screens/sign_in.dart` | **branché** — `POST /auth/login` |
| Inscription | `lib/screens/sign_up.dart` | **branché** — `POST /api/register` |
| Tableau de bord | `lib/screens/dashboard_screen.dart` | **branché** — `/api/devices`, `/api/sensors`, `/api/measurements` |
| Serres | `lib/screens/devices_screen.dart` | **branché** — liste et création |
| Détail d'une serre | `lib/screens/device_details_screen.dart` | **branché** — capteurs, édition, régénération de jeton, suppression |
| Vue globale historique | `lib/screens/history_overview_screen.dart` | **branché** — route `/history`, filtre par serre |
| Historique de mesures | `lib/screens/measurement_history_screen.dart` | **branché** — périodes Jour/Semaine/Mois |
| Capteur | `lib/screens/sensor_screen.dart` | **branché** — valeur courante, statistiques, graphique |
| Notifications | `lib/screens/notifications_screen.dart` | **branché** — alertes dérivées côté client |

### 8.2 Client API

`lib/services/api_client.dart` :

- URL de base : `String.fromEnvironment('API_BASE_URL', defaultValue: 'https://smartgreenhouse-v98g.onrender.com')`.
- Timeout de **75 s** pour absorber le réveil Render (jusqu'à ~50 s).
- `postJson` : `Content-Type` et `Accept` JSON, décodage de la réponse, extraction des messages d'erreur.
- `register(...)` : `POST /api/register`.
- `login(...)` : `POST /auth/login`, mémorise le jeton dans `ApiClient.authToken` (mémoire uniquement).
- `fetchMe()` : `GET /api/me`, met en cache le profil (`ApiClient.currentUser`).
- `fetchDevices/fetchDevice` : `GET /api/devices[/{id}]`.
- `createDevice/updateDevice/deleteDevice/regenerateDeviceToken` : CRUD des serres et renouvellement du jeton d'appareil (`PATCH` en `application/merge-patch+json`).
- `fetchSensors/fetchSensorsForDevice/fetchSensor` et `createSensor/deleteSensor` : capteurs.
- `fetchMeasurements/fetchMeasurementsForSensor` : mesures ; tri et fenêtre temporelle calculés côté client sur `measuredAt`.
- `fetchCommands`, `createCommand` : commandes.
- Les collections sont lues comme des tableaux JSON bruts ; la pagination serveur n'est pas fiable, le client agrège quelques pages puis filtre localement.
- Erreurs converties en `ApiException` avec message lisible (serveur injoignable, timeout, erreur métier).

### 8.3 Validation côté client

- Champs obligatoires.
- Format d'e-mail par expression régulière.
- Mot de passe ≥ 8 caractères.
- Confirmation identique au mot de passe.
- État de chargement (bouton désactivé, indicateur) et message d'erreur affiché.

### 8.4 Build et déploiement web

`scripts/build-frontend.sh` :

1. Installe Flutter `3.50.2` si absent (archive Linux officielle).
2. `git config --global --add safe.directory` pour le SDK et le workspace.
3. `flutter pub get`.
4. `flutter build web --release --base-href / --dart-define=API_BASE_URL="$API_BASE_URL"`.

Configuration Render du static site :

| Paramètre | Valeur |
|---|---|
| Branche | `develop` |
| Build Command | `bash scripts/build-frontend.sh` |
| Publish Directory | `build/web` |
| Variable | `SKIP_INSTALL_DEPS=true` |
| Rewrite | `/*` → `/index.html` (action Rewrite, 200) |

**Vérification du bundle déployé :** 2 928 197 octets, contient `/api/devices`, `/history`, `regenerate-token` et `https://smartgreenhouse-v98g.onrender.com`. Le static site sert `/`, `/dashboard` et `/history` en 200.

### 8.5 Limites du frontend

- **Jeton en mémoire uniquement** : un rechargement de page perd la session ; aucun `shared_preferences` ni stockage sécurisé. La déconnexion vide le jeton en mémoire (`ApiClient.logout`).
- **Routes non gardées** : `/dashboard` reste accessible par URL sans jeton ; les écrans affichent alors l'erreur 401 renvoyée par l'API.
- **Filtrage côté client** : l'API n'expose pas de filtre par serre/capteur ni de tri fiable ; les écrans chargent les collections puis filtrent et trient localement.
- **Pas d'endpoint notifications** : les alertes (capteur sans donnée, mesure périmée ou hors plage, appareil inactif, commande en attente) sont dérivées côté client ; l'état « lu » n'est pas persisté.
- **`isActive` absent de `GET /api/devices`** : le client considère un appareil actif par défaut ; `lastSeenAt` peut être `null`.
- **Interface partiellement anglophone**, messages d'erreur en français.
- **Dépendance `material_ui`** : les imports Material ont été migrés vers `package:material_ui/material_ui.dart` (Flutter 3.50 déprécie `flutter/material.dart`).

---

## 9. Déploiement Render

### 9.1 Service API

| Paramètre | Valeur |
|---|---|
| Type | Web Service, Docker, plan Free |
| Service ID | `srv-dc8r9ml9el5s73d6qbdg` |
| Branche | `develop` |
| Dernier commit de code déployé | `906a430` |
| Statut | **Live** |
| Health check | `/api` |
| URL | <https://smartgreenhouse-v98g.onrender.com> |

### 9.2 Static site

| Paramètre | Valeur |
|---|---|
| Type | Static Site, plan Free |
| Service ID | `srv-dc8qvqvlot8c738iuik0` |
| Branche | `develop` |
| Dernier commit de code déployé | `906a430` |
| Statut | **Live** |
| URL | <https://smart-green-house-apey.onrender.com> |

> Un commit de documentation postérieur au déploiement ne modifie pas le code servi : le bundle reste celui de `906a430`.

### 9.3 Variables d'environnement attendues

| Variable | Rôle | Obligatoire |
|---|---|---|
| `APP_ENV` | `prod` en production | oui (recommandé) |
| `APP_DEBUG` | `0` en production | oui (recommandé) |
| `APP_SECRET` | secret Symfony | **oui** |
| `DATABASE_URL` | connexion PostgreSQL | **oui** |
| `DATABASE_SERVER_VERSION` | version PostgreSQL pour DBAL 4 | non (défaut 16) |
| `JWT_SECRET_KEY` | clé privée PEM ou chemin | **oui** |
| `JWT_PUBLIC_KEY` | clé publique PEM ou chemin | **oui** |
| `JWT_PASSPHRASE` | passphrase des clés | selon les clés |
| `CORS_ALLOW_ORIGIN` | regex des origines autorisées | recommandé |
| `DEFAULT_URI` | URL publique de l'API | recommandé |
| `PORT` | port fourni par Render | fourni par Render |

**Défauts non secrets du code :**

- `DATABASE_SERVER_VERSION` → `16`.
- `CORS_ALLOW_ORIGIN` → `^https?://(localhost|127\.0\.0\.1)(:[0-9]+)?$`.
- `DEFAULT_URI` → `http://localhost`.

### 9.4 Séquence de démarrage

`start-api.sh` :

1. Vérifie `APP_ENV` et signale les variables manquantes **par leur nom** (jamais leur valeur).
2. Vérifie si les clés JWT sont fournies en PEM ou en chemin.
3. Rend `var/` inscriptible.
4. `cache:clear` puis `cache:warmup` (mémoire 512 Mo).
5. Attend PostgreSQL jusqu'à ~60 s (12 tentatives de 5 s).
6. Applique les migrations (best effort).
7. Démarre `php -S 0.0.0.0:$PORT -t public public/router.php`.

### 9.5 Contraintes du plan Free

- Mise en veille après inactivité : réveil ~50 s (le client Flutter attend 75 s).
- Système de fichiers éphémère : les clés JWT doivent être fournies en **contenu PEM** dans les variables, pas en fichiers.
- PostgreSQL managé : sauvegardes/restauration à vérifier et à documenter.
- Une seule instance : les migrations au démarrage ne sont pas concurrentes aujourd'hui, mais le deviendraient en cas de scale-out.

---

## 10. CI/CD

### 10.1 Workflow

`.github/workflows/ci.yml` — déclenché sur push `main`/`develop` et sur toute Pull Request.

| Job | Contenu | Durée indicative (run #35) |
|---|---|---:|
| `composer-validate` | `composer validate --strict` | 9 s |
| `lint` | `php -l` sur `src/`, `tests/`, `bin/` | 8 s |
| `tests` | PostgreSQL 16 + clés JWT + migrations + PHPUnit | 42 s |
| `docker` | build, `about`, démarrage réel, HTTP, Swagger | 2 min 02 s |

**Total :** 2 min 06 s — **succès**.

### 10.2 Ce que vérifie le job Docker

- L'image se construit avec `--no-dev`.
- `php bin/console about` fonctionne.
- Le conteneur démarre avec `APP_ENV=dev` alors que les dépendances de dev sont absentes.
- Le serveur intégré répond **200** sur `/api`.
- Le vrai point d'entrée `start-api.sh` répond **200** sur `/api`.
- `/api/me` renvoie **401** sans jeton.
- `/api/docs` renvoie **200**.
- `swagger-ui.css` renvoie **200** (assets installés).

### 10.3 Points de vigilance CI

- **Aucun job Flutter** : `flutter analyze`, `flutter test` et `flutter build web` ne sont pas exécutés en CI. Le static site est le seul contrôle du frontend.
- **Warnings Node.js 20** : 4 avertissements de dépréciation sur `actions/checkout@v4` (forcé sur Node 24). À mettre à jour.
- **Pas de déploiement automatisé** : Render déploie sur push, mais il n'y a pas de promotion `develop` → `main` ni de validation post-déploiement.
- **Pas de `doctrine:schema:validate`** en CI.
- **Pas de scan de sécurité** (dépendances, secrets, image).

---

## 11. Tests

### 11.1 Tests PHPUnit

| Fichier | Méthodes | Couverture |
|---|---:|---|
| `tests/KernelSmokeTest.php` | 2 | démarrage du kernel, services essentiels |
| `tests/Entity/UserTest.php` | 6 | valeurs par défaut, setters, rôles, relations |
| `tests/Functional/AuthTest.php` | 3 | inscription, connexion, validations, doublons, accès `/api/me` |
| `tests/Functional/GreenhouseApiTest.php` | 3 | CRUD serres, isolation par propriétaire, capteurs/mesures/commandes, flux IoT, CORS, OpenAPI |
| `tests/Functional/HomeControllerTest.php` | 2 | redirection `/`, `/health` |
| **Total** | **16** | |

Les tests fonctionnels utilisent un vrai PostgreSQL (pas SQLite), les migrations, des clés JWT générées à la volée et un client HTTP Symfony.

**Résultat de référence documenté** dans le README : `OK (14 tests, 127 assertions)`. Le dépôt contient 16 méthodes de test ; le décompte exact du dernier run n'a pas pu être réextrait des logs CI (accès aux logs GitHub Actions non authentifié). La CI exécute bien PHPUnit et est verte.

### 11.2 Ce qui est réellement vérifié

- Inscription : 201, normalisation de l'e-mail, absence du mot de passe dans la réponse.
- Connexion : 200, jeton non vide, profil enrichi, `ROLE_USER`.
- Validations : type invalide, e-mail invalide, mot de passe court, doublon (409).
- `/api/me` : 200 avec jeton, 401 sans jeton.
- Administration : 403 pour un utilisateur non admin.
- Isolation : un utilisateur ne voit ni ne modifie les serres d'un autre (403).
- CRUD complet : serre, capteur, mesure, commande.
- Unicité : capteur de même type sur un même appareil → 422.
- Flux IoT : rejet d'un jeton invalide, récupération des commandes, envoi d'une mesure, acquittement.
- Cascade : suppression d'une serre → 204.
- OpenAPI : présence de `/api/register`, `/api/me`, `/api/iot/measurements`.
- CORS : en-têtes présents, origine renvoyée.

### 11.3 Test réel de production

Le parcours complet a été exécuté sur Render (voir § 2) : inscription 201, connexion 200, profil 200, suppression 204, puis 401. **Le compte de test a été supprimé.**

### 11.4 Limites de test

- **Tests PHPUnit locaux non reproductibles dans cet environnement** : PostgreSQL local refuse l'authentification (`password authentication failed for user "postgres"`) et Docker n'est pas démarré. La CI reste la référence.
- **Tests frontend exécutés localement** : `flutter analyze lib test` sans erreur, 10 tests verts et `flutter build web --release` réussi (voir § 11.5).
- **Pas de test de charge**, pas de test de sécurité automatisé, pas de test de migration descendante.
- **Pas de test du renouvellement de jeton d'appareil** ni de l'inactivité d'un appareil.
- **Pas de test de la suppression d'utilisateur en cascade** côté PHPUnit (le test réel l'a confirmé manuellement).

### 11.5 Tests frontend

Exécutés avec Flutter 3.50.2 / Dart 3.14.2 (`flutter pub get`, `flutter analyze lib test`, `flutter test`, `flutter build web --release`) :

| Fichier | Contenu |
|---|---|
| `test/api_models_test.dart` | parsing des IRIs (`sensors`, `commands`, `sensor`), valeurs par défaut, `isPending`, libellés de types |
| `test/formatters_test.dart` | formats numériques, unités par type, plages normales |
| `test/widget_test.dart` | écran de connexion au démarrage, ouverture de l'inscription |

Résultat : **10 tests réussis**, `flutter analyze lib test` → `No issues found!`, build web généré dans `build/web` (`index.html` + `main.dart.js`). Les copies historiques `mobile/` et `ProjetProgMobile/` ne sont pas compilées par le static site et conservent leurs propres avertissements.

---

## 12. Sécurité

### 12.1 Points forts

- Mots de passe hachés automatiquement, jamais sérialisés.
- JWT signés en RS256, API stateless, jeton de 1 heure.
- Jeton d'appareil stocké **haché** (SHA-256) et affiché une seule fois.
- Contrôle de propriété systématique (collections + opérations unitaires).
- Protection contre l'escalade de rôle dans `UserWriteProcessor`.
- CORS restreint par regex ; origine du static site autorisée et vérifiée.
- `.env` et `config/jwt/*.pem` sont ignorés par Git **à l'état actuel**.
- Aucune clé PEM n'a été trouvée dans l'historique.
- `APP_ENV=prod` et `APP_DEBUG=0` dans l'image.
- HSTS fourni par Render.

### 12.2 Constats

| # | Sévérité | Constat | Détail |
|---|---|---|---|
| S1 | **Critique** | Secrets dans l'historique Git | Des `.env` ont été commités (`a4c6236`, `2405816`), avec des valeurs non vides pour `APP_SECRET`, `DATABASE_URL` et `JWT_PASSPHRASE`. Ils ont été retirés du suivi au commit `45c174d`, mais restent accessibles dans l'historique de `main` et `develop`. |
| S2 | **Élevé** | Pas de limitation de débit | `/auth/login` et `/api/register` acceptent un nombre illimité de tentatives : bruteforce, credential stuffing, création massive de comptes. |
| S3 | **Moyen** | Pas de révocation de JWT | Pas de refresh token, pas de logout serveur, pas de liste de révocation. Un jeton volé reste valide jusqu'à 1 h. |
| S4 | **Moyen** | Santé non représentative | `/health` et le healthcheck Docker interrogent `/api`, qui ne touche pas la base. Une panne PostgreSQL après démarrage n'est pas détectée. |
| S5 | **Moyen** | Serveur PHP intégré | `php -S` est mono-processus ; pas de gestion de charge, pas de timeout/worker adapté. |
| S6 | **Moyen** | Pas de création d'admin | Aucun bootstrap ; le premier admin doit être créé en base. |
| S7 | **Moyen** | Pas de politique de mot de passe avancée | Longueur minimale de 8, pas de complexité, pas de vérification contre les fuites connues. |
| S8 | **Faible** | Secrets de build | `APP_SECRET=build-only` est utilisé uniquement pendant `assets:install` ; il n'est pas persisté dans l'image. Risque faible, à documenter. |
| S9 | **Faible** | Absence d'en-têtes de sécurité | Pas de CSP, `X-Content-Type-Options`, `Referrer-Policy`, `Permissions-Policy`. |
| S10 | **Faible** | Swagger public | Le contrat OpenAPI est exposé publiquement. Acceptable en démo, à restreindre en production si nécessaire. |
| S11 | **Faible** | Surface de maintenance | 3 copies Flutter, APK de 46 Mo, tests frontend non exécutés en CI. |
| S12 | **Info** | Branches obsolètes | `prod` et `preprod` restent sur `455853b` ; un déploiement accidentel produirait un ancien état. |

### 12.3 Recommandation immédiate sur les secrets

1. Faire tourner le **mot de passe PostgreSQL** Render.
2. Générer un nouvel `APP_SECRET`.
3. Générer une nouvelle paire de clés JWT et une nouvelle `JWT_PASSPHRASE`, puis redéployer.
4. Vérifier que les anciens jetons ne sont plus acceptés.
5. Optionnellement, purger `.env` de l'historique (`git filter-repo` ou BFG) avec coordination des branches et force-push ; la rotation reste obligatoire même après purge.

**Statut : non réalisé — en attente d'autorisation explicite.**

---

## 13. Incidents et correctifs

| # | Symptôme | Cause | Correctif | Références |
|---|---|---|---|---|
| 1 | Le déploiement Render construisait l'APK Flutter, pas l'API | `Dockerfile` racine inadapté | Image `php:8.3-cli-alpine` dédiée à l'API | `45c174d` |
| 2 | `bin/console` échouait dans l'image | `.env` absent (ignoré par Git/Docker) | `cp .env.example .env` au build | `d4b2e22` |
| 3 | `Symfony Runtime is missing` | plugin Composer désactivé (`--no-plugins`) | plugins autorisés, `autoload_runtime.php` généré | `365ce5d` |
| 4 | 404 sur toutes les routes Symfony | serveur PHP sans routeur | `public/router.php` avec `SCRIPT_FILENAME` forcé | `6318a56` |
| 5 | 500 sur toutes les routes API | DBAL 4 exige `server_version`, absente de l'URL Render | `DATABASE_SERVER_VERSION` (défaut 16) | `c638375` |
| 6 | 404 à la racine de l'API | aucune route `/` | redirection 302 vers `/api/docs` + `/health` | `31b0ea9` |
| 7 | Static site en échec (exit 127) | build command et publish directory inexistants | `scripts/build-frontend.sh` + `build/web` | `b84b4ac`, `0bc19ea` |
| 8 | Deep links Flutter en 404 | pas de fallback SPA | rewrite `/*` → `/index.html` | `1832c05` |
| 9 | Swagger UI blanche | assets `/public/bundles` absents de l'image | `assets:install` au build + contrôle CI | `7e8c330`, `c86b875` |
| 10 | Inscription/connexion sans effet | boutons statiques, aucun client HTTP | `ApiClient`, formulaires fonctionnels, `--dart-define` | `4448624` |
| 11 | CI insuffisante | pas de test HTTP réel ni de démarrage | jobs Docker + `start-api.sh` + assets | `c00f1b6`, `7e8c330` |
| 12 | Écrans de données statiques | maquettes sans appels API | écrans branchés, client API, tests frontend | `304ecc4` |

**Merges vers `main` :** `9f657f7`, `9b3868d`, `a510d15` puis `ea26caf`. `main` contient désormais tout `develop`.

---

## 14. État vérifié au 11/12/2026

### 14.1 Dépôt

- `develop` = `dce2723` (docs ; code `906a430`), 46 commits.
- `main` = `ea26caf` : merge de `develop`, divergence résolue. `main` contient `4448624`, `304ecc4`, `906a430` et `dce2723`.
- `prod` = `preprod` = `455853b`, non déployés.
- Branches secondaires présentes : `chore/nettoyage-depot`, `ci/fix-env-install`, `ci/tests-docker`, `fix/audit-api`, `mobile-app`.
- Un commit de documentation postérieur à cette vérification peut exister ; il ne change ni le code ni le bundle déployé.

### 14.2 CI

- `develop` run #36 (`906a430`) : **succès**.
- `main` run #37 (`a510d15`) : **succès**.
- `develop` run #38 (`dce2723`) : **succès**.
- `main` run #39 (`ea26caf`) : **succès**.
- 4 warnings de dépréciation Node.js 20.

### 14.3 Production

- API : code `906a430`, Live ; `/health` 200, `/api` 200, `/api/docs` 200, `/api/me` 401.
- Static site : bundle `906a430`, Live ; `/` 200, `/dashboard` 200, `/history` 200.
- Tous les endpoints du § 2 répondent conforme.
- Le parcours d'inscription/connexion/suppression fonctionne.
- Le bundle déployé (2 928 197 octets) contient les appels API et les routes des écrans branchés.
- Le deep link `/dashboard` répond 200.

### 14.4 Ce qui n'est pas vérifié

- Les variables d'environnement Render (valeurs) et les logs de démarrage.
- La version PostgreSQL réelle de l'instance Render.
- La politique de sauvegarde/restauration de la base.
- Le comportement sous charge et la latence hors réveil.
- Le rendu visuel réel dans un navigateur (tests HTTP uniquement).
- Les builds Android/iOS.

---

## 15. Risques et dette technique

| Risque | Probabilité | Impact | Mitigation |
|---|---|---|---|
| Réutilisation d'anciens secrets | Moyenne | Critique | Rotation immédiate, purge d'historique |
| Bruteforce / création massive de comptes | Élevée | Élevé | Rate limiting, CAPTCHA, alertes |
| Panne DB non détectée | Moyenne | Élevé | `/ready` avec `SELECT 1`, supervision |
| Écrans branchés, filtrage/alertes côté client | Certaine | Faible | Tests frontend, job CI Flutter, évolution des endpoints |
| Perte de session au rechargement | Certaine | Moyen (UX) | Stockage sécurisé + refresh token |
| Indisponibilité au réveil Render | Élevée | Moyen | Plan payant, keep-alive, message UX |
| `php -S` sous charge | Moyenne | Élevé | FrankenPHP ou nginx + PHP-FPM |
| Absence de sauvegarde testée | Inconnue | Critique | Sauvegardes + restauration testée |
| `prod`/`preprod` en retard | Certaine | Moyen | Aligner ou archiver ces branches |
| Trois copies Flutter | Certaine | Moyen (maintenance) | Une seule copie, archiver les autres |
| APK de 46 Mo dans Git | Certaine | Faible/Moyen | Retirer du dépôt, GitHub Releases |
| Pas de CI Flutter | Certaine | Moyen | Job `flutter analyze/test/build` |
| Pas d'index explicites | Moyenne | Moyen | Index sur clés étrangères et `measured_at` |
| Absence d'observabilité | Élevée | Moyen | Logs structurés, Sentry, uptime |
| Erreurs 406 sur `/api/docs` avec `Accept: application/json` | Faible | Faible | Documenter l'usage (`text/html`) |

---

## 16. Recommandations priorisées

### P0 — avant toute mise en production

1. **Faire tourner les secrets** : mot de passe PostgreSQL, `APP_SECRET`, `JWT_PASSPHRASE`, paire de clés JWT ; redéployer et vérifier l'invalidation des anciens jetons.
2. **Traiter l'historique Git** : purge de `.env` (filter-repo/BFG) ou acceptation documentée du risque après rotation ; coordonner les force-push.
3. **Ajouter une limitation de débit** sur `/auth/login` et `/api/register` (Symfony RateLimiter ou reverse proxy), avec alertes sur les pics 401/429.
4. **Corriger la sonde de santé** : conserver `/health` en liveness et ajouter `/ready` avec `SELECT 1` ; pointer le healthcheck Render/Docker sur la sonde appropriée.
5. **Définir le bootstrap administrateur** (commande CLI idempotente) et la politique de mot de passe.
6. **Mettre en place sauvegardes et restauration** de la base, avec un test de restauration documenté.

### P1 — qualité et exploitation

7. **Écrans branchés et déployés** (`304ecc4`, `a510d15`) : ajouter un test end-to-end navigateur.
8. **Gérer la session frontend** : persistance sécurisée du jeton, déconnexion, rafraîchissement, garde de routes.
9. **Ajouter un job CI Flutter** : `flutter analyze lib test`, `flutter test`, `flutter build web` (les tests existent désormais).
10. **`main` alignée** (`ea26caf`) : activer la protection de branches et aligner ou archiver `prod`/`preprod`.
11. **Remplacer `php -S`** par FrankenPHP ou nginx + PHP-FPM pour la production.
12. **Observabilité** : logs structurés, identifiants de requête, Sentry, supervision uptime, métriques PostgreSQL, alertes.
13. **Index de base** : clés étrangères (`sensor_id`, `device_id`, `created_by_id`) et colonnes de tri (`measured_at`, `created_at`, `status`).
14. **Maintenir la documentation** : README (section mobile) et `AUDIT_REPORT.md` mis à jour ; ajouter un runbook d'exploitation.
15. **Ajouter `doctrine:schema:validate`** et un scan de dépendances à la CI.

### P2 — amélioration continue

16. **Nettoyer le dépôt** : retirer `app-release.apk`, archiver `mobile/` et `ProjetProgMobile/`.
17. **Versionner l'API** (`/api/v1`), documenter pagination et filtres, exemples OpenAPI.
18. **Erreurs normalisées** (`application/problem+json`) et codes d'erreur stables.
19. **En-têtes de sécurité** : CSP, `X-Content-Type-Options`, `Referrer-Policy`, `Permissions-Policy`.
20. **i18n FR/EN**, accessibilité, messages de réveil Render plus explicites.
21. **Dependabot**, mise à jour des actions GitHub (Node 24), images Docker épinglées par digest.
22. **Tests supplémentaires** : régénération de jeton, appareil inactif, cascade utilisateur, rate limiting, frontend.

---

## 17. Annexes

### 17.1 Commandes de vérification

```bash
API=https://smartgreenhouse-v98g.onrender.com
WEB=https://smart-green-house-apey.onrender.com

curl -i "$API/"                    # 302 -> /api/docs
curl -i "$API/health"              # 200 JSON
curl -i "$API/api"                 # 200
curl -i -H 'Accept: text/html' "$API/api/docs"
curl -s "$API/api/docs.jsonopenapi" | head -c 200
curl -i "$API/api/me"              # 401

# Inscription / connexion
curl -i -X POST "$API/api/register" \
  -H 'Content-Type: application/json' \
  -d '{"firstName":"Ada","lastName":"Lovelace","email":"ada@example.com","password":"StrongPass123!"}'

curl -i -X POST "$API/auth/login" \
  -H 'Content-Type: application/json' \
  -d '{"email":"ada@example.com","password":"StrongPass123!"}'

# Static site
curl -i "$WEB/"
curl -i "$WEB/dashboard"
```

### 17.2 Glossaire

| Terme | Définition |
|---|---|
| **JWT** | JSON Web Token, jeton signé portant l'identité de l'utilisateur. |
| **Jeton d'appareil** | Secret propre à une serre, envoyé via `X-Device-Token`, stocké haché. |
| **API Platform** | Framework au-dessus de Symfony exposant les entités comme ressources REST/OpenAPI. |
| **DBAL** | Couche d'abstraction base de données de Doctrine. |
| **Static site** | Hébergement de fichiers statiques (build Flutter web) chez Render. |
| **Rewrite SPA** | Réécriture de toutes les URL vers `index.html` pour les applications monopage. |
| **Liveness / readiness** | Sonde indiquant si le processus vit / s'il peut réellement servir les requêtes. |

### 17.3 Références utiles

| Ressource | URL |
|---|---|
| API | <https://smartgreenhouse-v98g.onrender.com> |
| Swagger | <https://smartgreenhouse-v98g.onrender.com/api/docs> |
| Frontend | <https://smart-green-house-apey.onrender.com> |
| Dépôt | <https://github.com/dejla-hammami/Smart-Green-House> |
| CI | <https://github.com/dejla-hammami/Smart-Green-House/actions> |

---

## 18. Limites de ce rapport

- Aucun accès aux **valeurs** des variables Render ni aux logs détaillés du service.
- Aucun accès authentifié aux logs bruts GitHub Actions ; les décomptes de tests proviennent du code source et du README.
- Vérifications essentiellement **HTTP** : le rendu visuel et l'ergonomie n'ont pas été inspectés dans un navigateur.
- Pas de test de charge, de sécurité intrusive ni de restauration de base.
- Le test réel de production a créé puis supprimé un compte ; aucun autre état n'a été modifié.
- Les secrets n'ont pas été affichés ni recopiés ; seules leur présence et leur longueur ont été contrôlées pour évaluer le risque.
