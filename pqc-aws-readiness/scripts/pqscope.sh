#!/bin/sh
# Run pqscope in Docker. The current directory is mounted at /out for CBOMs and registers.
# ~/.aws is mounted read-only; this script never reads it. Pick a profile with AWS_PROFILE.
#   scripts/pqscope.sh aws discover -regions eu-west-1 -o /out/inventory.cbom.json
#   scripts/pqscope.sh prioritize -in /out/inventory.cbom.json -csv /out/register.csv
# Override the image with PQSCOPE_IMAGE, for example a local build: PQSCOPE_IMAGE=pqscope:dev
set -eu
image="${PQSCOPE_IMAGE:-ghcr.io/sumonmselim/pqscope:latest}"
aws_mount=""
[ -d "$HOME/.aws" ] && aws_mount="-v $HOME/.aws:/home/nonroot/.aws:ro"
# shellcheck disable=SC2086 # aws_mount is empty or two words on purpose
exec docker run --rm $aws_mount -v "$PWD:/out" \
  -e AWS_PROFILE -e AWS_REGION -e AWS_ACCESS_KEY_ID -e AWS_SECRET_ACCESS_KEY -e AWS_SESSION_TOKEN \
  "$image" "$@"
