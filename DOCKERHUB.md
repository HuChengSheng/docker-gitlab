# GitLab Community Edition

This image packages GitLab CE for Linux on AMD64 and ARM64. It uses the sameersbn data layout, environment variables and `app:start` entrypoint. Mount the GitLab data volume at `/home/git/data` and logs at `/var/log/gitlab`. Use [Docker Compose](https://github.com/HuChengSheng/docker-gitlab/blob/19.5/docker-compose.yml) 2.30 or later with [PostgreSQL 18.7](https://hub.docker.com/r/huchengsheng/postgresql) and [Redis 7.4.12](https://hub.docker.com/r/huchengsheng/redis). The services use `postgresql:5432` and `redis:6379` on the private network. Preserve `/var/lib/postgresql` and `/data`. GitLab 19.x includes PostgreSQL clients 17 and 18. Enable `pg_trgm`, `btree_gist` and `amcheck`, verify `plpgsql` and grant the GitLab role CREATE on the public schema. Back up both services and test migrations on copies before changing images. Do not downgrade Redis data or switch PostgreSQL majors in place.

This branch defaults to GitLab CE `19.5.11`. Check the rendered image with `docker compose config --images`. Remove stale `GITLAB_IMAGE_VERSION` overrides only after checking the [required stops](https://docs.gitlab.com/update/upgrade_paths/) and [background migrations](https://docs.gitlab.com/update/background_migrations/).

GitLab CE `19.5.11` includes the [critical December 15 patch](https://docs.gitlab.com/releases/patches/patch-release-gitlab-19-6-4-released/) for `CVE-2026-151084`. Rails and Workhorse restrict image metadata handling. The image uses the matching GitLab CE ExifTool and Perl modules. Verify `exiftool -ver` reports at least `13.68` inside the container. Do not mount an older executable over it. This patch adds no database migrations or required environment variables. The default build pins the official CE source archive by commit and SHA-256. If verification fails, check the upstream release before retrying. Do not bypass the checksum.

The two Swarm examples and the Keycloak and Registry examples previously selected PostgreSQL 16. They now require `GITLAB_POSTGRESQL_IMAGE` in the Compose or stack environment. It has no default and takes a full image reference for a compatible PostgreSQL 17 or 18 deployment. For a **new** data volume, one example is `export GITLAB_POSTGRESQL_IMAGE=huchengsheng/postgresql:18.7`. For existing data, migrate separately on a verified copy first. Start the database before GitLab and verify that `gitlab` can create objects in the public schema of `gitlabhq_production`. The main Compose file handles the grant and requires no new setting.

## Versions and upgrades

If you supply custom [Pages mTLS settings](https://gitlab.com/gitlab-org/gitlab-pages/-/blob/v19.5.11/README.md), check `tls-client-auth-domains` before deployment. Use valid host names, one comma-separated list in a configuration file or repeated CLI flags. Matching ignores case. Confirm that client authentication actually requires certificates. Test the original Host with and without a certificate, including namespace-in-path deployments. Check startup warnings for domains where enforcement is unavailable.

| Release line | December 15, 2026 upstream patch |
| --- | --- |
| 19.4 | `19.4.13` |
| 19.5 | `19.5.11` |
| 19.6 | `19.6.4` |

From 19.4, upgrade to **19.5.11**, wait for all background migrations to finish in **Admin > Monitoring > Background migrations**, then upgrade to **19.6.4**. From 19.5, use the latest 19.5 patch and finish its background migrations before moving to 19.6. Keep a tested backup of the database, GitLab data and encryption secrets. Instances on older versions must also follow their earlier required stops. [GitLab upgrade paths](https://docs.gitlab.com/update/upgrade_paths/)

## Start with Docker Compose

Use the project's Compose file, set the host, database credentials and GitLab secrets for your instance, then run `docker compose up -d`. The example listens on port 10080 for HTTP and 10022 for SSH. To select a patch, set `GITLAB_IMAGE_VERSION` in the Compose project's `.env` file.

When upgrading an existing installation, retain its encryption keys and storage mounts. GitLab 19 requires PostgreSQL 17 or 18. Plan any PostgreSQL major upgrade separately and verify backups before changing the database image. [Compose file](https://github.com/HuChengSheng/docker-gitlab/blob/19.5/docker-compose.yml) · [Database requirements](https://docs.gitlab.com/install/requirements/)

## Local build troubleshooting

If unpacking CE exhausts the Docker host, check the storage driver and available inodes. Use the [single-platform OCI build instructions](https://github.com/HuChengSheng/docker-gitlab/blob/19.5/README.md#building-with-limited-disk-space) and `scripts/build-oci.sh` on an isolated overlay worker. Test restoration on a separate volume before upgrading.

### Gitaly fails on a new installation

Before Gitaly starts, the entrypoint creates a missing GitLab Shell link to the Rails secret. Existing files are preserved. If startup reports a broken link or an empty secret, check the mounts, the link target and read access for the GitLab user. Restore the matching secret from your backup. Do not delete or regenerate production secrets to bypass this check.
