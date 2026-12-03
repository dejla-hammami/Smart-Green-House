# 🌱 Smart Greenhouse — API

Backend **IoT** pour la gestion de serres connectées : appareils, capteurs,
mesures et commandes à distance. Expose une **API REST** consommable par un
frontend web ou mobile.

---

## 🧩 Stack

| Élément | Version |
|---|---|
| PHP | `>= 8.2` |
| Symfony | **7.4** |
| API Platform | REST (attributs `#[ApiResource]`) |
| Doctrine ORM | 3.7 |
| Authentification | **JWT** (Lexik JWT 3.2, RS256) |
| Base de données | **PostgreSQL 16** |
| Conteneurisation | Docker + `compose.yaml` |

---

## 📦 Ce que contient l'API

| Entité | Description |
|---|---|
| `User` | Comptes utilisateurs (authentification par e-mail) |
| `Device` | Serres / appareils, avec `apiTokenHash` et `isActive` |
| `Sensors` | Capteurs rattachés à un appareil |
| `Measurements` | Mesures horodatées des capteurs |
| `Commands` | Commandes envoyées aux appareils |

Routes exposées via `#[ApiResource]` sur les entités → préfixe **`/api/`**.

---

## 🚀 Démarrage rapide

### 1. Prérequis
- PHP **8.2+** avec les extensions `pdo_pgsql`, `intl`
- [Composer](https://getcomposer.org/)
- [Docker](https://www.docker.com/) + Docker Compose

### 2. Cloner et configurer l'environnement
```bash
git clone https://github.com/dejla-hammami/Smart-Green-House.git
cd Smart-Green-House
cp .env.example .env
```
Puis éditer `.env` :

| Variable | À mettre |
|---|---|
| `APP_SECRET` | `php bin/console secret:generate` |
| `DATABASE_URL` | ta chaîne PostgreSQL (voir étape 4) |
| `CORS_ALLOW_ORIGIN` | regex des origines autorisées |

> ⚠️ **`.env` n'est pas suivi par git** (il contient de vrais identifiants).
> Ne mets **jamais** de secret dans `.env.example`.

### 3. Installer les dépendances
```bash
composer install
```

> ⚠️ **Dans cet ordre** : `composer install` exécute le script `cache:clear`
> qui charge `.env`. Sans ce fichier, la commande échoue avec
> `Unable to read the ".env" environment file` — c'est ce que vérifie le
> check `tests` de la CI.

### 4. Démarrer PostgreSQL
```bash
docker compose up -d
```

`compose.yaml` ne contient **que le service base de données** (le serveur PHP
tourne côté hôte). Le port publiquement exposé est **aléatoire** — récupère-le :
```bash
docker compose port database 5432
```

> ⚠️ **`serverVersion` doit correspondre** à la version réelle du serveur
> (16 ici). S'il est absent ou faux, Doctrine lève `InvalidPlatformVersion`
> et **tous** les endpoints renvoient 500. Vérifie
> `config/packages/doctrine.yaml`.

### 5. Créer le schéma
```bash
php bin/console doctrine:migrations:migrate -n
```

### 6. Générer les clés JWT 🔑
```bash
php bin/console lexik:jwt:generate-keypair --overwrite
```
Les fichiers `config/jwt/*.pem` sont **ignorés par git** — ne jamais les commiter.

> **Sans cette étape, `POST /auth/login` renvoie 500** car les valeurs par
> défaut de `JWT_SECRET_KEY` / `JWT_PUBLIC_KEY` ne sont pas des clés valides.

### 7. Lancer le serveur
```bash
php -S 127.0.0.1:8000 -t public
```
L'API répond sur **http://127.0.0.1:8000**

---

## 🔑 Obtenir un token

```bash
curl -X POST http://127.0.0.1:8000/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"ton@email.com","password":"ton mot de passe"}'
```

Réponse `200` :
```json
{ "token": "eyJhbGciOiJSUzI1NiIs..." }
```

Utilise ensuite ce token sur toutes les routes sous `/api/` :
```
Authorization: Bearer <token>
```

---

## 🌐 Endpoints

| Méthode | Route | Auth |
|---|---|---|
| `POST` | `/auth/login` | publique → renvoie un token |
| `*` | `/api/...` (ressources) | **JWT requis** |
| `GET` | `/api/docs` | Swagger UI — nécessite `PUBLIC_ACCESS` (voir *À faire*) |

---

## 🗂️ Structure du projet

```
├── bin/console          # CLI Symfony
├── config/
│   ├── packages/        # doctrine, api_platform, security, lexik_jwt...
│   └── jwt/             # clés JWT (ignorées par git)
├── migrations/          # schéma de la BDD (7 migrations)
├── public/index.php      # point d'entrée HTTP
├── src/
│   ├── Entity/          # User, Device, Sensors, Measurements, Commands
│   ├── Repository/      # repositories Doctrine
│   ├── Event/Listener/  # listeners JWT / utilisateur
│   └── Kernel.php
├── templates/
├── compose.yaml         # PostgreSQL 16
├── Dockerfile           # image PHP 8.3
└── .env.example         # modèle de configuration
```

---

## 🐳 Docker (image complète)

```bash
docker build -t smart-greenhouse-api .
docker run --rm -p 8000:8000 smart-greenhouse-api
```

> ⚠️ Le `Dockerfile` installe les dépendances **après** `COPY . .`, donc
> **aucun cache de layer** : chaque modification du code réinstalle Composer.
> À optimiser (copier d'abord `composer.json` / `composer.lock`).

---

## 📋 À faire (état connu au 03/12/2026)

- [ ] **`serverVersion`** décommenté dans `config/packages/doctrine.yaml`
- [ ] `security.yaml` : activer les `access_control` (sinon `/api/docs` inaccessible)
- [ ] `require-dev` vide → ajouter PHPUnit et écrire des tests
- [ ] CI GitHub Actions (4 checks) + protection de branche
- [ ] Déploiement (Render) + sauvegardes de la BDD
- [ ] Titre API Platform : `Hello API Platform` → `Smart Greenhouse API`

---

## 🤝 Contribuer

1. Créer une **branche** (jamais travailler directement sur `main`)
2. Commit avec un **message en français**, format :
   `feat(scope): description` / `fix(scope): description`
3. Ouvrir une **Pull Request**
4. Relecture puis merge en **squash**

---

Fait avec Symfony + API Platform 🌿
