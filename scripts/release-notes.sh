#!/usr/bin/env bash
# Render from the checked-out version. Never execute Markdown as shell code.
set -euo pipefail
version=${GIT_TAG:-${1:-}}
digest=${DIGEST:-${2:-}}
[[ $version =~ ^[1-9][0-9]*\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ && $version == "$(cat VERSION)" ]] || exit 1
[[ $digest =~ ^sha256:[a-f0-9]{64}$ ]] || exit 1
series=${version%.*}
base="https://github.com/HuChengSheng/docker-gitlab/blob/$version"
printf 'GitLab CE **%s** runs on Linux AMD64 and ARM64.\n\n' "$version"
cat "maintenance/releases/$version.md"
cat <<END

## Pull the image

\`\`\`sh
docker pull huchengsheng/gitlab:$version
docker pull ghcr.io/huchengsheng/gitlab:$version
\`\`\`

Both registries serve the same image index, \`$digest\`.

Keep the original secrets and the volume mounted at \`/home/git/data\`. Follow the [required stops](https://docs.gitlab.com/update/upgrade_paths/) and complete background migrations before continuing.

[Deployment guide]($base/README.md) · [Validation report]($base/maintenance/reports/$series/$version.md)
END
