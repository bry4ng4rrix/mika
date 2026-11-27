# Déploiement (VPS) et CI/CD GitHub Actions

## En production

```
Internet ──▶ web (nginx) :8020 ──▶ /            application de gestion (Flutter web)
                                ├─▶ /client/      application des clients (soirées, réservations)
                                ├─▶ /api, /media  api :8000 (réseau Docker)
                                └─▶ /docs, /redoc api :8000
             PostgreSQL : réseau Docker uniquement, jamais publié
```

- Serveur : `garrix@157.173.103.147` (Ubuntu 24.04), dossier `~/mika`, projet Docker `mika`.
- **Gestion (équipe)** : http://157.173.103.147:8020/ (n'importe quel navigateur, ordinateur ou téléphone).
- **Clients (page publique)** : http://157.173.103.147:8020/client/ : soirées publiées et réservations.
  Les deux appellent l'API à leur propre adresse : pas de CORS, rien à configurer.
- **Applications Android et Linux** : adresse du serveur `http://157.173.103.147:8020` (lien
  « Serveur : … » sous le formulaire de connexion, ou Paramètres → Serveur), ou au build :
  `--dart-define=API_URL=http://157.173.103.147:8020` (même chose pour `clients_mobile`).
- Une seule entrée publique, nginx (`deploy/nginx.conf`, image `deploy/Dockerfile`) : il sert la
  version web et transmet `/api`, `/media`, `/docs`, `/redoc` à l'API, qui n'a plus de port public.
  Les autres ports du VPS (80, 443, 2560, 3000, 3003, 8001, 8010, 8090, 8501…) appartiennent à
  d'autres applications (`appels-offre`, `videomind`, `laura`, `profilelink`, `ocr`, `beszel`…) :
  ne pas les réutiliser.
- `docker-compose.prod.yml` (surcharge) : service `web`, PostgreSQL et API non publiés, image sans
  pytest (`INSTALL_DEV=false`), healthchecks, redémarrage automatique, logs limités.
- Au démarrage, le conteneur de l'API applique les migrations Alembic puis le seed (idempotent).

URLs : `/` (application web), `/api/v1/health`, `/docs` (Swagger), `/redoc`, `/api/v1/...`, `/media/...`.

Dans le navigateur, les jetons de connexion sont gardés dans le `localStorage` du site (le stockage
chiffré de Flutter exige HTTPS) ; les PDF et exports Excel sont téléchargés par le navigateur.

**Temps réel** : les applications ouvrent un WebSocket sur `/api/v1/ws` (nginx transmet le passage
en WebSocket). Les changements sont diffusés par le processus de l'API lui-même : uvicorn doit
rester à **un seul processus** (pas de `--workers`), sinon il faudrait un canal commun (Redis ou
PostgreSQL LISTEN/NOTIFY).

## Le `.env` du serveur

Il n'existe que sur le serveur (`~/mika/.env`, droits 600), n'est jamais versionné ni copié par le
déploiement. Valeurs propres à la production :

| Variable | Valeur |
|---|---|
| `APP_ENV` | `production` (l'API refuse alors un `JWT_SECRET_KEY` de moins de 32 caractères) |
| `API_PORT` | `8020` |
| `POSTGRES_USER`, `POSTGRES_DB` | `mika` |
| `POSTGRES_PASSWORD`, `JWT_SECRET_KEY` | générés aléatoirement sur le serveur |
| `INITIAL_ADMIN_USERNAME`, `INITIAL_ADMIN_EMAIL` | `mika`, `mika@andasibe.mg` (premier ADMIN, créé une seule fois) |
| `CORS_ORIGINS` | vide (les applications natives n'en ont pas besoin) |
| `INSTALL_DEV` | `false` |
| `TIMEZONE` | `Indian/Antananarivo` |

Après une modification du `.env` : `dc up -d` (voir plus bas).

## Déploiement manuel

```bash
VPS_HOST=157.173.103.147 VPS_USER=garrix SSH_KEY=~/.ssh/mika_deploy scripts/deploy.sh
```

Nécessite Flutter sur le poste. `scripts/deploy.sh` compile les deux versions web (`frontend`, et
`clients_mobile` avec `--base-href /client/`), copie le backend (sans `.env`, sources Flutter, `.git`)
et les versions web (dans `deploy/web` et `deploy/web/client`),
remplace l'ancien code du serveur, lance `docker compose -f docker-compose.yml -f
docker-compose.prod.yml up -d --build --wait`, puis vérifie `/api/v1/health` et la page d'accueil.

## CI/CD GitHub Actions

Le workflow `.github/workflows/ci-cd.yml` :

| Job | Quand | Rôle |
|---|---|---|
| `backend` | push et pull request | Ruff, pytest (PostgreSQL 17 en service) |
| `frontend` | push et pull request | `flutter analyze`, `flutter test --exclude-tags visual` |
| `clients` | push et pull request | `flutter analyze`, `flutter test` de `clients_mobile` |
| `docker` | push et pull request | construction de l'image de production de l'API |
| `deploy` | push sur `main` (ou lancement manuel) | `scripts/deploy.sh` (compilation web + envoi sur le VPS), après les quatre autres jobs |

Flutter 3.50 en CI (comme en local) : `flutter_localizations` y exige `intl ^0.20.3`. Les avis de
dépréciation de cette version ne bloquent pas l'analyse (`--no-fatal-infos`).

Les captures de référence (`test/visual`, tag `visual`) dépendent des polices installées sur le
poste : elles restent à lancer en local (`flutter test`).

### Clé SSH de déploiement (une fois, sur votre poste)

```bash
ssh-keygen -t ed25519 -N "" -C github-actions-mika -f ~/.ssh/mika_deploy
ssh-copy-id -i ~/.ssh/mika_deploy.pub garrix@157.173.103.147
ssh -i ~/.ssh/mika_deploy garrix@157.173.103.147 echo ok    # doit répondre sans mot de passe
```

### Secrets (déjà créés)

GitHub → dépôt → **Settings → Secrets and variables → Actions → New repository secret** :

| Nom | Valeur |
|---|---|
| `VPS_HOST` | `157.173.103.147` |
| `VPS_USER` | `garrix` |
| `VPS_SSH_KEY` | contenu **complet** de `~/.ssh/mika_deploy` (de `-----BEGIN OPENSSH PRIVATE KEY-----` à `-----END OPENSSH PRIVATE KEY-----`) |
| `VPS_KNOWN_HOSTS` | `157.173.103.147 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMdshL0Cl49iFeAVG0nL/Hj2DNuKAC58WfvzrilrYKCV` |

`VPS_KNOWN_HOSTS` empêche une usurpation du serveur (vérifiable avec
`ssh-keyscan -t ed25519 157.173.103.147`).

Variables (onglet **Variables**) : `VPS_PATH` = `mika`, `API_PORT` = `8020` (port vérifié après le
déploiement).

Le job `deploy` utilise l'environnement GitHub `production` : dans **Settings → Environments →
production**, vous pouvez exiger une validation manuelle avant chaque déploiement.

## Exploitation

```bash
ssh garrix@157.173.103.147      # shell fish : lancer « bash » d'abord pour les commandes ci-dessous
cd ~/mika
alias dc='docker compose -f docker-compose.yml -f docker-compose.prod.yml'   # toujours les 2 fichiers

dc ps                      # état (api et web doivent être "healthy")
dc logs -f api web         # logs ; Ctrl+C pour quitter
dc up -d                   # appliquer une modification du .env
dc restart api             # redémarrer l'API
dc exec -T postgres pg_dump -U mika mika > sauvegarde_$(date +%F).sql   # sauvegarde
```

Ne lancez jamais `dc down -v` : cela supprime les volumes, donc la base et les photos.

Console SQL (sur le serveur) : `dc exec postgres psql -U mika mika`.

## À faire

1. **Changer le mot de passe de l'ADMIN** après la première connexion.
2. **Sécurité SSH** : changer le mot de passe du compte `garrix` (`passwd`), puis désactiver la
   connexion SSH par mot de passe une fois les clés en place.
3. **HTTPS** : faire pointer un nom de domaine vers le serveur, puis ajouter un certificat
   (Caddy ou Certbot en frontal). Sans HTTPS, les jetons circulent en clair sur le réseau.
