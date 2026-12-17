#!/usr/bin/env bash
# Exercise published images or a local candidate in an isolated Compose project on a clean runner.
set -Eeuo pipefail
trap 'echo "Integration check failed at line $LINENO" >&2' ERR
cd "$(dirname "$0")/.."
project="gitlab-check-$$-$RANDOM"
stack=(docker compose -p "$project" -f docker-compose.yml)
if [[ -n ${1:-} ]]; then
  stack+=(-f scripts/candidate.yml)
fi
trap '"${stack[@]}" down --timeout 15 --volumes' EXIT
version=$(cat VERSION)
images=$("${stack[@]}" config --images)
for image in "gitlab:${GITLAB_IMAGE_VERSION:-$version}" postgresql:18.7 redis:7.4.12; do
  grep -Fxq "huchengsheng/$image" <<< "$images"
done

"${stack[@]}" up -d --wait --wait-timeout 180 redis postgresql
pg=("${stack[@]}" exec -T postgresql psql -XAt -v ON_ERROR_STOP=1 -U gitlab -d gitlabhq_production)
"${pg[@]}" -c "SELECT has_schema_privilege(current_user, 'public', 'create')" | grep -qx t
"${pg[@]}" -c "SELECT count(*) FROM pg_extension WHERE extname IN ('amcheck','btree_gist','pg_trgm','plpgsql')" | grep -qx 4
"${pg[@]}" -c "SHOW max_locks_per_transaction" | grep -qx 128
redis=("${stack[@]}" exec -T redis redis-admin --raw)
"${redis[@]}" ping | grep -qx PONG
"${redis[@]}" config get maxmemory-policy | grep -qx noeviction
"${redis[@]}" set companion-check persisted
"${redis[@]}" save
"${stack[@]}" up -d --force-recreate --wait --wait-timeout 90 redis
"${redis[@]}" get companion-check | grep -qx persisted
"${redis[@]}" del companion-check

if [[ -z ${1:-} ]]; then "${stack[@]}" pull gitlab; fi
docker run --rm --entrypoint /bin/bash "${1:-huchengsheng/gitlab:$version}" -ec '
  for major in 17 18; do
    /usr/lib/postgresql/$major/bin/pg_dump --version
    /usr/lib/postgresql/$major/bin/psql --version
  done'
"${stack[@]}" up -d --no-deps gitlab
gl=("${stack[@]}" exec -T gitlab)
ready() {
  for _ in {1..180}; do
    if "${gl[@]}" curl -fs --max-time 5 'http://127.0.0.1/-/readiness?all=1' >/dev/null; then
      "${gl[@]}" curl -fsS http://127.0.0.1/users/sign_in -o /dev/null
      "${gl[@]}" grep -Fx '18 postgresql:5432 gitlabhq_production' /home/git/.postgresqlrc
      echo "GitLab $version is ready with PostgreSQL and Redis"
      return 0
    fi
    if [[ $(docker inspect -f '{{.RestartCount}}' "$("${stack[@]}" ps -aq gitlab)") -ge 2 ]]; then break; fi
    sleep 5
  done
  "${stack[@]}" logs --tail 40 gitlab
  exit 1
}
ready
if [[ -z ${1:-} ]]; then exit 0; fi

# Check the startup sequence and a real restore on this project's private volumes.
secret() {
  "${gl[@]}" bash -ec '
    test -s .gitlab_shell_secret
    test .gitlab_shell_secret -ef /home/git/gitlab-shell/.gitlab_shell_secret
    sha256sum .gitlab_shell_secret
  '
}
check_services() {
  "${gl[@]}" supervisorctl status core:gitaly gitlab:puma sidekiq gitlab:gitlab-workhorse
  "${gl[@]}" grep -Fq -- '-pages-domain pages.example.test' /etc/supervisor/conf.d/gitlab-pages.conf
  # NGINX parses two backslashes in the file as one literal regex escape.
  "${gl[@]}" grep -Fq 'pages\\.example\\.test' /etc/nginx/conf.d/gitlab-pages.conf
  "${gl[@]}" nginx -t
  local probe="route-$RANDOM-$RANDOM"
  "${gl[@]}" curl -sS --max-time 20 -H 'Host: probe.pages.example.test' "http://127.0.0.1/$probe-pages" -o /dev/null
  "${gl[@]}" curl -sS --max-time 20 -H 'Host: probe.pagesXexampleXtest' "http://127.0.0.1/$probe-main" -o /dev/null
  "${gl[@]}" grep -Fq "/$probe-pages" /var/log/gitlab/nginx/gitlab_pages_access.log
  "${gl[@]}" grep -Fq "/$probe-main" /var/log/gitlab/nginx/gitlab_access.log
  echo 'PASS NGINX routes the Pages host and rejects lookalikes'
  "${gl[@]}" curl -fsSL http://127.0.0.1/users/sign_in -o /dev/null
  "${pg[@]}" -c 'SELECT count(*) FROM users' | grep -Eq '^[1-9][0-9]*$'
  "${redis[@]}" ping | grep -qx PONG
}
check_services
before=$(secret)
"${gl[@]}" touch /home/git/data/.volume-check
"${stack[@]}" restart gitlab
ready
check_services
test "$(secret)" = "$before"
"${gl[@]}" test -f /home/git/data/.volume-check
echo 'PASS Shell secret, Pages, restart and persistence'
"${pg[@]}" -c 'CREATE TABLE restore_probe(id int); INSERT INTO restore_probe VALUES (42)'
"${stack[@]}" stop gitlab
"${stack[@]}" rm -f gitlab
job=("${stack[@]}" run --rm -T --no-deps gitlab)
"${job[@]}" app:rake gitlab:backup:create
backup=$("${stack[@]}" run --rm -T --no-deps --entrypoint find gitlab /home/git/data/backups -name '*_gitlab_backup.tar' -size +0 -printf '%f\n')
[[ $backup == *"${version}_gitlab_backup.tar" && $backup != *$'\n'* ]]
echo "Backup: $backup"
"${pg[@]}" -c 'DELETE FROM restore_probe'
"${job[@]}" app:rake gitlab:backup:restore "BACKUP=${backup%_gitlab_backup.tar}" force=yes
test "$("${pg[@]}" -c 'SELECT id FROM restore_probe')" = 42
"${stack[@]}" up -d --no-deps gitlab
ready
check_services
echo 'PASS backup and restore'
