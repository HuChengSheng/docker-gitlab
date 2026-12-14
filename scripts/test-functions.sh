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

# Reproduce a cold start without booting Rails. Check for an existing custom file too.
(
  temp=$(mktemp -d)
  trap 'rm -rf "$temp"' EXIT
  GITLAB_INSTALL_DIR=$temp/rails
  GITLAB_SHELL_INSTALL_DIR=$temp/shell
  mkdir "$GITLAB_INSTALL_DIR" "$GITLAB_SHELL_INSTALL_DIR"
  secret=$GITLAB_INSTALL_DIR/.gitlab_shell_secret
  link=$GITLAB_SHELL_INSTALL_DIR/.gitlab_shell_secret
  gitlab_prepare_shell_secret
  [[ -s $secret && $link -ef $secret && $(stat -c %a "$secret") == 600 ]]
  original=$(sha256sum "$secret")
  gitlab_prepare_shell_secret
  [[ $original == "$(sha256sum "$secret")" ]]
  unlink "$link"
  echo custom > "$link"
  gitlab_prepare_shell_secret
  [[ $(<"$link") == custom && ! -L $link ]]
  unlink "$link"
  ln -s "$temp/missing" "$link"
  if gitlab_prepare_shell_secret 2>/dev/null; then exit 1; fi
  [[ $(readlink "$link") == "$temp/missing" ]]
  unlink "$link"
  : > "$secret"
  if gitlab_prepare_shell_secret 2>/dev/null; then exit 1; fi
)
echo 'PASS first-boot Shell secret, restart and custom file protection'
