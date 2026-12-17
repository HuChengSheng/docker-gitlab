#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
project="sentinel-check-$$-$RANDOM"
compose=(docker compose -p "$project" -f docker-compose.yml
    -f ../docker-redis/docker-compose.sentinel.yml -f docker-compose.redis-sentinel.yml)
export REDIS_PASSWORD
REDIS_PASSWORD=$(openssl rand -hex 24)
export REDIS_SENTINEL_MASTER_NAME=gitlabtest
unset REDIS_PASSWORD_FILE
cleanup() {
    if (( $? != 0 )); then
        "${compose[@]}" ps -a
        "${compose[@]}" logs --tail 35 gitlab sentinel-1
    fi
    "${compose[@]}" down --timeout 10 -v
}
trap cleanup EXIT
ready() {
    for ((i=0; i<$1; i++)); do
        if "${compose[@]}" exec -T gitlab curl -fs --max-time 5 'http://127.0.0.1/-/readiness?all=1' >/dev/null; then
            return 0
        fi
        sleep 5
    done
    return 1
}
# Exercise the exact checkout even before its numeric image exists.
export GITLAB_IMAGE_VERSION
GITLAB_IMAGE_VERSION="sentinel-$(git rev-parse HEAD)"
docker build --build-arg VERSION="$(cat VERSION)" -t "huchengsheng/gitlab:$GITLAB_IMAGE_VERSION" .
"${compose[@]}" up -d --build
ready 200
"${compose[@]}" exec -T gitlab grep -Fx "$(cat VERSION)" /home/git/gitlab/VERSION
container=$("${compose[@]}" ps -q gitlab)
before=$(docker inspect -f '{{.State.StartedAt}}' "$container")
"${compose[@]}" exec -T redis-primary redis-admin set sentinel-test persisted
for replica in redis-replica-1 redis-replica-2; do
    for _ in {1..30}; do
        if [[ $("${compose[@]}" exec -T "$replica" redis-admin get sentinel-test) == persisted ]]; then break; fi
        sleep 1
    done
    [[ $("${compose[@]}" exec -T "$replica" redis-admin get sentinel-test) == persisted ]]
done
"${compose[@]}" stop redis-primary
for _ in {1..60}; do
    primary=$("${compose[@]}" exec -T sentinel-1 redis-admin --raw sentinel get-master-addr-by-name gitlabtest | head -1)
    if [[ $primary == redis-replica-* ]]; then break; fi
    sleep 1
done
[[ $primary == redis-replica-* ]]
[[ $("${compose[@]}" exec -T "$primary" redis-admin get sentinel-test) == persisted ]]
ready 36
[[ $(docker inspect -f '{{.State.StartedAt}}' "$container") == "$before" ]]
"${compose[@]}" exec -T gitlab curl -fsS http://127.0.0.1/users/sign_in -o /dev/null
# Check the successful job count on the elected primary. GitLab can namespace
# the Sidekiq keys. Exclude failures and work recorded before promotion.
successful_jobs() {
    local stats processed failed queued_processed queued_failed value
    stats=$("${compose[@]}" exec -T "$primary" redis-admin --raw mget \
        stat:processed stat:failed resque:gitlab:stat:processed resque:gitlab:stat:failed)
    {
        read -r processed
        read -r failed || failed=0
        read -r queued_processed || queued_processed=0
        read -r queued_failed || queued_failed=0
    } <<< "$stats"
    for value in "$processed" "$failed" "$queued_processed" "$queued_failed"; do
        [[ $value =~ ^[0-9]*$ ]] || return 1
    done
    echo "$((processed + queued_processed - failed - queued_failed))"
}
baseline=$(successful_jobs)
for _ in {1..60}; do
    done_count=$(successful_jobs)
    if (( done_count > baseline )); then break; fi
    sleep 3
done
(( done_count > baseline ))
echo "Sidekiq processed jobs after promotion"
echo "GitLab stayed ready after promotion of $primary without a container restart"
