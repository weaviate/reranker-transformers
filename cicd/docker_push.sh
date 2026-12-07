#!/usr/bin/env bash

set -eou pipefail

remote_repo=${REMOTE_REPO?Variable REMOTE_REPO is required}
model_name=${MODEL_NAME?Variable MODEL_NAME is required}
digest_dir=${DIGEST_DIR?Variable DIGEST_DIR is required}
git_tag=$GITHUB_REF_NAME

function main() {
  echo "git ref type is $GITHUB_REF_TYPE"
  echo "git ref name is $GITHUB_REF_NAME"
  echo "git tag is $git_tag"
  push_digest
}

# Builds and pushes the image for the runner's own platform, untagged. The
# per-platform digests are combined into the release tags by docker_merge.sh.
function push_digest() {
  if [ ! -z "$git_tag" ] && [ "$GITHUB_REF_TYPE" == "tag" ]; then
    docker buildx create --use
    metadata_file=$(mktemp)

    echo "Push $remote_repo by digest for $(docker version -f '{{.Server.Os}}/{{.Server.Arch}}')"
    docker buildx build \
      --build-arg "MODEL_NAME=$model_name" \
      --output "type=image,name=$remote_repo,push-by-digest=true,name-canonical=true,push=true" \
      --metadata-file "$metadata_file" \
      .

    digest=$(jq -r '."containerimage.digest"' "$metadata_file")
    mkdir -p "$digest_dir"
    touch "$digest_dir/${digest#sha256:}"
  fi
}

main "${@}"
