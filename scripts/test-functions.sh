#!/usr/bin/env bash
# Run in a disposable shell from the repository root with gettext installed.
set -eo pipefail
export GITLAB_RUNTIME_DIR="$PWD/assets/runtime"
export GITLAB_USER
GITLAB_USER=$(whoami)
# shellcheck source=assets/runtime/functions
source "$GITLAB_RUNTIME_DIR/functions"
fixture=$(mktemp)
trap 'rm -f "$fixture"' EXIT
# Do not change users in a unit test. The fixture already belongs to this user.
sudo() {
  [[ $1 == -HEu && $2 == "$GITLAB_USER" && $3 == envsubst ]] || return 1
  shift 2
  "$@"
}
printf '%s\n' '{{GITLAB_HOST}} ${GITLAB_PORT} ${UNLISTED}' > "$fixture"
export GITLAB_HOST=git.example.test GITLAB_PORT=443 UNLISTED=untouched
update_template "$fixture" GITLAB_HOST GITLAB_PORT
[[ $(cat "$fixture") == 'git.example.test 443 ${UNLISTED}' ]]
# Verify the real wrappers preserve arguments without invoking Rails or a database.
bundle() {
  [[ $# == 4 && $1 == exec && $2 == rake && $3 == gitlab:env:info && $4 == 'LABEL=two words *' ]]
}
unset BACKUP
execute_raketask gitlab:env:info 'LABEL=two words *'
echo 'PASS template allowlist and Rake argument boundaries'
