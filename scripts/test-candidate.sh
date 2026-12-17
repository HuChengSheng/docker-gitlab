#!/usr/bin/env bash
# Native, disposable test image for an unpublished release. Never push it.
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(cat VERSION)
image="huchengsheng/gitlab:check-$(git rev-parse HEAD)"
export GITLAB_IMAGE_VERSION=${image##*:}
echo "Testing $(git rev-parse HEAD) on $(uname -m)"
docker build --progress plain --build-arg VERSION="$version" -t "$image" .
docker image inspect "$image" --format '{{.Os}}/{{.Architecture}} {{.Id}}'
printf 'Test archive SHA-256: '
docker save "$image" | sha256sum
docker run --rm --entrypoint bash "$image" -ec '
  test "$(cat /home/git/gitlab/VERSION)" = "$GITLAB_VERSION"
  dpkg --compare-versions "$(node -p process.versions.node)" ge 22.23.0
  test "$(yarn --version)" = 4.18.1
  test -s db/post_migrate/20261130132027_queue_backfill_all_diff_commits_to_partitioned.rb
  test "$(sudo -HEu git exiftool -ver)" = 13.68
  grep -Fq "struct=0" lib/gitlab/sanitizers/exif.rb
  grep -aFq "struct=0" /usr/local/bin/gitlab-workhorse
'
bash scripts/test-functions.sh
bash scripts/test-companions.sh "$image"
