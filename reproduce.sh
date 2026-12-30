#!/usr/bin/env bash
# Replay both pull requests on your own machine. No board, no Arm toolchain and no GitHub account.
# Needs Docker, git, curl and bash on Linux, macOS or WSL.
set -euo pipefail
cd "$(dirname "$0")"
sha=446158f79173cfaa78f77691c5cee55bcf4bc145a5ff8908816ac4b8a382ca13
url=https://github.com/itainover-create/fw-mem-guard/releases/download/v0.6.0/fw-mem-guard-0.6.0-linux-x64.tar.gz
node=node:22-bookworm-slim@sha256:c88745c2d38bc82ba20d2bdfdb18423b1d2b8968dbcfc6dbae140044ed14b31e
out=${1:-reproduced}
mkdir "$out"
curl -fsSL "$url" -o "$out/cli.tar.gz"
if command -v sha256sum >/dev/null; then echo "$sha  $out/cli.tar.gz" | sha256sum -c -
else echo "$sha  $out/cli.tar.gz" | shasum -a 256 -c -; fi
mkdir "$out/cli"
tar -xzf "$out/cli.tar.gz" --strip-components=1 -C "$out/cli"

compare() { # change, expected exit
  mkdir -p "$out/$1/source"
  cp -R src float-link.txt "$out/$1/source/"
  (cd "$out/$1/source" && GIT_CEILING_DIRECTORIES=$(dirname "$PWD") git apply "$OLDPWD/changes/$1.patch")
  tools/prepare.sh . "$out/$1/source" "$out/$1/comparison" "$out/cli"
  code=0
  docker run --rm --platform linux/amd64 --network none -v "$(realpath "$out/cli"):/cli:ro" \
    -v "$(realpath "$out/$1/comparison"):/work:ro" -w /work "$node" \
    /cli/fw-memguard compare project.fwmg.json > "$out/$1/result.txt" || code=$?
  sed -n '/^BUDGET CHECKS/,/^$/p' "$out/$1/result.txt"
  echo "$1: exit $code (expected $2)"
  [ "$code" -eq "$2" ]
}
compare enable-float 2
compare use-fixed-point 0
echo "Both outcomes match the pull requests."
