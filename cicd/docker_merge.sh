#!/usr/bin/env bash

set -eou pipefail

remote_repo=${REMOTE_REPO?Variable REMOTE_REPO is required}
digests_root=${DIGESTS_ROOT?Variable DIGESTS_ROOT is required}
git_tag=$GITHUB_REF_NAME

# Every image (a model's tag name, or "custom") has one digest directory per
# platform: $DIGESTS_ROOT/digests-<image>-amd64 and .../digests-<image>-arm64.
platforms=(amd64 arm64)

function main() {
  if [ -z "$git_tag" ] || [ "$GITHUB_REF_TYPE" != "tag" ]; then
    echo "Not a tag build, nothing to merge"
    exit 0
  fi

  for amd64_dir in "$digests_root"/digests-*-amd64; do
    image=$(basename "$amd64_dir")
    image=${image#digests-}
    image=${image%-amd64}
    merge "$image"
  done
}

function merge() {
  local image=$1
  local sources=()

  for platform in "${platforms[@]}"; do
    local dir="$digests_root/digests-$image-$platform"
    local digests=("$dir"/*)
    if [ "${#digests[@]}" -ne 1 ] || [ ! -f "${digests[0]}" ]; then
      echo "Expected exactly one $platform digest for $image in $dir"
      exit 1
    fi
    sources+=("$remote_repo@sha256:$(basename "${digests[0]}")")
  done

  echo "Tag & Push $remote_repo:$image, $remote_repo:$image-latest, $remote_repo:$image-$git_tag"
  docker buildx imagetools create \
    --tag "$remote_repo:$image" \
    --tag "$remote_repo:$image-latest" \
    --tag "$remote_repo:$image-$git_tag" \
    "${sources[@]}"
  docker buildx imagetools inspect "$remote_repo:$image-$git_tag"
}

main "${@}"
