# GitLab Community Edition

This image packages GitLab CE for Linux on AMD64 and ARM64. It uses the sameersbn data layout, environment variables and `app:start` entrypoint. Mount the GitLab data volume at `/home/git/data` and logs at `/var/log/gitlab`. Use [Docker Compose](https://github.com/HuChengSheng/docker-gitlab/blob/master/docker-compose.yml) 2.30 or later with [PostgreSQL 18.7](https://hub.docker.com/r/huchengsheng/postgresql) and [Redis 7.4.12](https://hub.docker.com/r/huchengsheng/redis). The services use `postgresql:5432` and `redis:6379` on the private network. Preserve `/var/lib/postgresql` and `/data`. GitLab 19.x includes PostgreSQL clients 17 and 18. Enable `pg_trgm`, `btree_gist` and `amcheck`, verify `plpgsql` and grant the GitLab role CREATE on the public schema. Back up both services and test migrations on copies before changing images. Do not downgrade Redis data or switch PostgreSQL majors in place.

## Versions and upgrades

| Release line | December 9, 2026 patch |
| --- | --- |
| 19.4 | `19.4.12` |
| 19.5 | `19.5.10` |
| 19.6 | `19.6.3` |

From 19.4, upgrade to **19.5.10**, wait for all background migrations to finish in **Admin > Monitoring > Background migrations**, then upgrade to **19.6.3**. From 19.5, use the latest 19.5 patch and finish its background migrations before moving to 19.6. Keep a tested backup of the database, GitLab data and encryption secrets. Instances on older versions must also follow their earlier required stops. [GitLab upgrade paths](https://docs.gitlab.com/update/upgrade_paths/)

## Start with Docker Compose

Use the project's Compose file, set the host, database credentials and GitLab secrets for your instance, then run `docker compose up -d`. The example listens on port 10080 for HTTP and 10022 for SSH. To select a patch, set `GITLAB_IMAGE_VERSION` in the Compose project's `.env` file.

When upgrading an existing installation, retain its encryption keys and storage mounts. GitLab 19 requires PostgreSQL 17 or 18. Plan any PostgreSQL major upgrade separately and verify backups before changing the database image. [Compose file](https://github.com/HuChengSheng/docker-gitlab/blob/master/docker-compose.yml) · [Database requirements](https://docs.gitlab.com/install/requirements/)
