#!/usr/bin/env bash
# Build two source trees with one pinned toolchain, then create the budget project that compares them.
# Usage: tools/prepare.sh BASE_TREE HEAD_TREE NEW_OUTPUT_DIR UNPACKED_CLI_DIR
# The tools, the toolchain and the budgets come from BASE_TREE. HEAD_TREE only supplies sources.
set -euo pipefail
base=$(realpath "$1")
head=$(realpath "$2")
mkdir "$3"
out=$(realpath "$3")
cli=$(realpath "$4")
user="$(id -u):$(id -g)"
node=node:22-bookworm-slim@sha256:c88745c2d38bc82ba20d2bdfdb18423b1d2b8968dbcfc6dbae140044ed14b31e

docker build --quiet --platform linux/amd64 -t fwmg-pr-demo-toolchain "$base/container"
for side in base head; do
  mkdir "$out/$side"
  echo "== $side"
  docker run --rm --platform linux/amd64 --network none --user "$user" \
    -v "${!side}:/source:ro" -v "$base/tools:/tools:ro" -v "$out/$side:/out" \
    fwmg-pr-demo-toolchain python3 /tools/build.py /source /out
done
cat > "$out/inputs.json" <<'JSON'
{"baselineMap": "base/firmware.map", "baselineElf": "base/firmware.elf",
 "currentMap": "head/firmware.map", "currentElf": "head/firmware.elf"}
JSON
echo '{"flash": ["FLASH"], "ram": ["CCM", "SRAM"]}' > "$out/regions.json"
cp "$base/budgets.json" "$out/budgets.json"
docker run --rm --platform linux/amd64 --network none --user "$user" \
  -v "$cli:/cli:ro" -v "$out:/work" -w /work "$node" \
  /cli/fw-memguard init project.fwmg.json --inputs inputs.json --regions regions.json --budgets budgets.json
