#!/usr/bin/env bash
set -Eeuo pipefail
stage=setup
trap 'echo "Sentinel integration failed during $stage at line $LINENO" >&2' ERR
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
stage=initial-readiness
ready 200
"${compose[@]}" exec -T gitlab grep -Fx "$(cat VERSION)" /home/git/gitlab/VERSION
stage=replication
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
stage=election
"${compose[@]}" stop redis-primary
for _ in {1..60}; do
    primary=$("${compose[@]}" exec -T sentinel-1 redis-admin --raw sentinel get-master-addr-by-name gitlabtest | head -1)
    if [[ $primary == redis-replica-* ]]; then break; fi
    sleep 1
done
[[ $primary == redis-replica-* ]]
[[ $("${compose[@]}" exec -T "$primary" redis-admin get sentinel-test) == persisted ]]
echo "Verified promotion and replicated data on $primary"
stage=post-promotion-readiness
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
echo "Verified readiness, login and unchanged container start time"
stage=enqueue
baseline=$(successful_jobs)
# Idle installations may have no scheduled work during this check. Enqueue
# the stock worker for an absent project so it returns without changing data.
"${compose[@]}" exec -T gitlab sudo -HEu git bundle exec rails runner '
    abort "Unexpected project in disposable database" if Project.exists?(id: 0)
    jid = ProjectCacheWorker.perform_async(0)
    abort "Sidekiq enqueue failed" if jid.blank?
'
echo "Enqueued a Sidekiq probe after promotion"
stage=sidekiq-processing
for _ in {1..60}; do
    done_count=$(successful_jobs)
    if (( done_count > baseline )); then break; fi
    sleep 3
done
(( done_count > baseline ))
stage=final-readiness
ready 36
[[ $(docker inspect -f '{{.State.StartedAt}}' "$container") == "$before" ]]
echo "Sidekiq processed jobs after promotion"
echo "GitLab stayed ready after promotion of $primary without a container restart"
