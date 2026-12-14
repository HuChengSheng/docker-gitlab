#!/usr/bin/env bash
# Exercise the published images in an isolated Compose project on a clean runner.
set -euo pipefail
cd "$(dirname "$0")/.."
project="gitlab-check-$$-$RANDOM"
stack=(docker compose -p "$project" -f docker-compose.yml)
trap '"${stack[@]}" down --timeout 15 --volumes' EXIT
version=$(cat VERSION)
images=$("${stack[@]}" config --images)
for image in "gitlab:$version" postgresql:18.7 redis:7.4.12; do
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

"${stack[@]}" pull gitlab
docker run --rm --entrypoint /bin/bash "huchengsheng/gitlab:$version" -ec '
  for major in 17 18; do
    /usr/lib/postgresql/$major/bin/pg_dump --version
    /usr/lib/postgresql/$major/bin/psql --version
  done'
"${stack[@]}" up -d --no-deps gitlab
gl=("${stack[@]}" exec -T gitlab)
for _ in {1..180}; do
  if "${gl[@]}" curl -fs --max-time 5 'http://127.0.0.1/-/readiness?all=1' >/dev/null; then
    "${gl[@]}" curl -fsS http://127.0.0.1/users/sign_in -o /dev/null
    "${gl[@]}" grep -Fx '18 postgresql:5432 gitlabhq_production' /home/git/.postgresqlrc
    echo "GitLab $version is ready with PostgreSQL and Redis"
    exit 0
  fi
  if [[ $(docker inspect -f '{{.RestartCount}}' "$("${stack[@]}" ps -aq gitlab)") -ge 2 ]]; then break; fi
  sleep 5
done
"${stack[@]}" logs --tail 40 gitlab
exit 1
