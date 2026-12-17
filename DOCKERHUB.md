# GitLab Community Edition for AMD64 and ARM64

[Source code](https://github.com/HuChengSheng/docker-gitlab) · [English guide](https://github.com/HuChengSheng/docker-gitlab/blob/master/README.md) · [简体中文](https://github.com/HuChengSheng/docker-gitlab/blob/master/README_zh.md) · [Release notes](https://github.com/HuChengSheng/docker-gitlab/releases)

Host Git repositories, review merge requests and run GitLab CI/CD pipelines. This community image packages GitLab CE with Gitaly, Workhorse, Puma, Sidekiq, NGINX and SSH. It uses the sameersbn environment variables and `/home/git/data` layout. PostgreSQL and Redis run as separate services. Register a [GitLab Runner](https://docs.gitlab.com/runner/) to execute CI jobs.

## Choose an image

| Patch tag | Series tag | When to use it |
| --- | --- | --- |
| [19.7.0](https://github.com/HuChengSheng/docker-gitlab/releases/tag/19.7.0) | `19.7` | Latest stable release. [Native recovery and failover tests](https://github.com/HuChengSheng/docker-gitlab/blob/19.7.0/maintenance/reports/19.7/19.7.0.md) |
| [19.6.4](https://github.com/HuChengSheng/docker-gitlab/releases/tag/19.6.4) | `19.6` | Previous stable minor |
| [19.5.11](https://github.com/HuChengSheng/docker-gitlab/releases/tag/19.5.11) | `19.5` | Required upgrade stop between 19.4 and 19.7 |
| [19.4.13](https://github.com/HuChengSheng/docker-gitlab/releases/tag/19.4.13) | `19.4` | Historical only |

Use a patch tag to reproduce a deployment. Both Linux architectures share one tag. The same release is also available as `ghcr.io/huchengsheng/gitlab:19.7.0`.

These images address [CVE-2026-151084](https://docs.gitlab.com/releases/patches/patch-release-gitlab-19-6-4-released/). Keep GitLab CE’s bundled ExifTool 13.68 and matching Perl modules. These releases prepare the Shell secret before Gitaly starts, preserve existing secrets and backup names, and escape Pages domains in NGINX.

## Start a new installation

Use a Linux host with enough memory and disk for GitLab, its database and backups. The supplied stack uses Docker Compose 2.30 or later for the PostgreSQL startup hook. [GitLab requirements](https://docs.gitlab.com/install/requirements/) · [Docker Compose lifecycle hooks](https://docs.docker.com/compose/how-tos/lifecycle/)

### 1. Download the Compose configuration

Run these commands in a new directory. The [Compose file](https://github.com/HuChengSheng/docker-gitlab/blob/19.7.0/docker-compose.yml) starts all three services. The GitLab image alone expects an existing PostgreSQL database and Redis endpoint.

```sh
curl -fsSLo docker-compose.yml https://raw.githubusercontent.com/HuChengSheng/docker-gitlab/19.7.0/docker-compose.yml
docker compose version
```

### 2. Set credentials and external addresses

Edit `docker-compose.yml` before starting it. Keep the configured file private. For a fresh installation, generate a different value for every secret. Run `openssl rand -hex 32` for each 64-character value and `openssl rand -hex 16` for each 32-character value. On an existing instance, restore its original secrets.

| Setting | What to enter |
| --- | --- |
| `DB_PASS` | Use the same strong password under both `postgresql` and `gitlab`. |
| `GITLAB_ROOT_PASSWORD` | Set the initial password for `root`. Changing this variable later does not reset the account. |
| `GITLAB_SECRETS_DB_KEY_BASE`, `GITLAB_SECRETS_SECRET_KEY_BASE`, `GITLAB_SECRETS_OTP_KEY_BASE` | Replace each placeholder with its own 64-character value. Keep a protected copy for recovery. |
| `GITLAB_SECRETS_ENCRYPTED_SETTINGS_KEY_BASE` | Replace the placeholder with another 64-character value. |
| `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`, `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY` | Preserve the bracketed syntax `["value"]` and replace each value with a separate 32-character key. |
| `GITLAB_SECRETS_ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` | Use another 32-character value. |
| `GITLAB_HOST`, `GITLAB_PORT`, `GITLAB_SSH_PORT` | For local access, keep `localhost`, `10080` and `10022`. For remote clients, use the public hostname and reachable ports so clone URLs work. |

For a local-only test, bind the published ports to `127.0.0.1:10080:80` and `127.0.0.1:10022:22`. Before exposing the service, configure [HTTPS and reverse proxy settings](https://github.com/HuChengSheng/docker-gitlab/blob/master/README.md#ssl).

### 3. Start the stack and sign in

```sh
docker compose config --images
docker compose pull
docker compose up -d
docker compose ps
docker compose logs --tail 60 gitlab
```

The first boot runs database migrations. Once the following check reports success, open `http://localhost:10080/users/sign_in` and sign in as `root` with the initial password. Add your SSH public key to your profile before testing `ssh -T -p 10022 git@localhost`.

```sh
docker compose exec -T gitlab curl -fsS "http://127.0.0.1/-/readiness?all=1"
```

## Storage and service connections

| Component | Persistent location | Operational detail |
| --- | --- | --- |
| GitLab | `/home/git/data` | Keep repositories, uploads, artifacts and local backups on this volume. Mount `/var/log/gitlab` separately to retain logs across container replacement. |
| PostgreSQL | `/var/lib/postgresql` in the companion image | The example uses `postgresql:5432`, database `gitlabhq_production`, role `gitlab` and extensions `pg_trgm`, `btree_gist` and `amcheck` alongside the default `plpgsql`. |
| Redis | `/data` in the Redis container | The example connects to `redis:6379`. Keep the internal service private and use `noeviction` for Sidekiq queues. |

For an external database, set `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER` and `DB_PASS`. Grant the application role permission to create objects in the target schema. GitLab 19 supports PostgreSQL 17 and 18. The image includes `postgresql-client-17` and `postgresql-client-18` and selects the matching client at startup. The supplied Compose file uses [PostgreSQL 18.7](https://hub.docker.com/r/huchengsheng/postgresql).

For a standalone Redis instance, set `REDIS_HOST` and `REDIS_PORT`. The base Compose file waits for `huchengsheng/redis:7.4.12` to become healthy. The [companion Redis guide](https://github.com/HuChengSheng/docker-redis#use-with-gitlab) covers persistence and migration. GitLab does not support Redis Cluster.

**Redis authentication and Sentinel** are built into the 19.7 series. The 19.6.4, 19.5.11 and 19.4.13 images lack these features. Follow the [Sentinel guide](https://github.com/HuChengSheng/docker-gitlab/blob/19.7.0/README.md#redis-sentinel). Use a separate project for the example and migrate any existing Redis data explicitly.

## Back up, restore and upgrade

From the same Compose directory, create an application backup and list the available archives.

```sh
docker compose run --rm gitlab app:rake gitlab:backup:create
docker compose exec -T gitlab ls -lh /home/git/data/backups
```

Copy the archive off the host and store the original encryption keys and configuration separately. Back up external object storage independently. Test restoration with the same GitLab version and edition on isolated volumes. [Restore instructions](https://github.com/HuChengSheng/docker-gitlab/blob/master/README.md#restoring-backups) · [GitLab backup documentation](https://docs.gitlab.com/administration/backup_restore/)

Before upgrading to 19.7, reserve space for PostgreSQL rows and WAL during [BackfillAllDiffCommitsToPartitioned](https://docs.gitlab.com/update/versions/gitlab_19_changes/). Monitor Sidekiq and `migrations.log`. Pause if space runs low. To roll back, restore the matching backup and original keys on the previous image. Test Go TLS handshakes through your proxies and firewalls.

To upgrade from 19.4, set `GITLAB_IMAGE_VERSION=19.5.11` in the Compose directory's `.env` file. Run the following commands and wait for the instance to become ready. Confirm all [background migrations](https://docs.gitlab.com/update/background_migrations/) have finished before repeating with `GITLAB_IMAGE_VERSION=19.7.0`. Older installations may need earlier stops. [Upgrade paths](https://docs.gitlab.com/update/upgrade_paths/)

```sh
docker compose config --images
docker compose pull gitlab
docker compose up -d --no-deps gitlab
docker compose logs --tail 60 gitlab
```

## Troubleshooting

- **HTTP 502 during startup** — Inspect migration output and run `docker compose exec gitlab supervisorctl status`. Check Puma, Workhorse and Gitaly before changing proxy settings.
- **Database connection or schema errors** — Check `docker compose logs postgresql` and confirm the database name, credentials, extensions and schema grants.
- **Wrong clone URL** — Compare the advertised GitLab host and ports with the host port mappings and reverse proxy configuration.

## Source and support

[Image Dockerfile](https://github.com/HuChengSheng/docker-gitlab/blob/19.7.0/Dockerfile) · [Builds](https://github.com/HuChengSheng/docker-gitlab/actions) · [GitHub Packages](https://github.com/HuChengSheng/docker-gitlab/pkgs/container/gitlab) · [GitLab CE source](https://gitlab.com/gitlab-org/gitlab-foss) · [GitLab administration](https://docs.gitlab.com/administration/) · [Upstream image project](https://github.com/sameersbn/docker-gitlab)
