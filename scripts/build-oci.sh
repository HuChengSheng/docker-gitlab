#!/usr/bin/env bash
# Use an isolated builder. Never load the CE layers into Docker's VFS store.
set -euo pipefail
cd "$(dirname "$0")/.."
builder=${1:?supply a dedicated Buildx builder name}
arch=${2:?supply amd64 or arm64}
output=${3:?supply an absolute path for the OCI archive outside the build context}
[[ $arch == amd64 || $arch == arm64 ]] || exit 2
[[ $output == /* && ! -e $output && ! -L $output ]] || exit 2
version=$(tr -d '\r\n' < VERSION)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
details=$(docker buildx inspect "$builder" --bootstrap)
if ! grep -Eq '^[[:space:]]*org.mobyproject.buildkit.worker.snapshotter:[[:space:]]+(overlayfs|fuse-overlayfs)[[:space:]]*$' <<< "$details"; then
  echo 'Choose a dedicated overlayfs or fuse-overlayfs snapshotter.' >&2
  exit 1
fi
df -h "$(dirname "$output")"
docker buildx build --builder "$builder" --platform "linux/$arch" \
  --progress plain --build-arg "VERSION=$version" \
  --tag "local/gitlab:$version-$arch" --output "type=oci,dest=$output" .
