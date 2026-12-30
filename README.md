# Block a firmware pull request that uses too much Flash

**45,388 bytes of Flash still free. The check failed anyway. Why?**

This repository holds a small STM32F407 temperature logger and two open pull requests. Both print the same text. Both images fit the 64 KiB slot. One adds 13,468 bytes of Flash and the other adds 32.

You need no board, no debug probe and no Arm toolchain to follow along. Everything happens at link time.

## The challenge

The logger prints `235 tenths`. The review asks for `23.5 C`. The team allows one change to add at most 4,096 bytes of Flash.

## Predict the result

The quick patch uses `%.1f` and links the newlib-nano float formatter. How many bytes does one decimal place cost? Write your number down before you open the pull request.

## See the pull request

| Pull request | What it changes | Flash growth | `firmware-budget` check |
|---|---|---:|---|
| [#1 Print the temperature with the float formatter](https://github.com/itainover-create/fw-mem-guard-pr-demo/pull/1) | `%.1f` and `-u _printf_float` | +13,468 B | Fails, 9,372 B over the limit |
| [#2 Print the same text from integer tenths](https://github.com/itainover-create/fw-mem-guard-pr-demo/pull/2) | Sign, whole degrees, one digit | +32 B | Passes |

Open the **Checks** tab of a pull request and the step **Check the Flash and RAM budgets**. The first line names the region, the actual growth, the limit and the overage. Both pull requests stay open on purpose, so that you can inspect them.

## See the blocked merge

A failed check does not block a merge by itself. Here a [branch rule](https://github.com/itainover-create/fw-mem-guard-pr-demo/rules) on `main` requires the `firmware-budget` check, and nobody is on its bypass list. That is why GitHub refuses to merge #1 and allows #2.

## See the fix

The sensor already delivers integer tenths, so the second patch prints the sign, the whole degrees and one digit without floating point. [Read the full analysis](https://itainover-create.github.io/fw-mem-guard/newlib-nano-printf-float-flash.html), including the 48 bytes that the section totals miss.

## Reproduce it on your machine

With Docker, git, curl and bash on Linux, macOS or WSL:

```sh
git clone https://github.com/itainover-create/fw-mem-guard-pr-demo
cd fw-mem-guard-pr-demo
./reproduce.sh
```

The script builds the same three images, checks the CLI archive by SHA-256 and expects exit 2 for the float patch and exit 0 for the integer patch. The images are byte for byte the ones published in [Lab 03](https://github.com/itainover-create/fw-mem-guard-labs/blob/main/docs/03-flash-growth-ci.md), so you can also skip Docker and open those files in VS Code. Do not flash the images to a board.

## Try your own build

[Compare two builds from your project](https://itainover-create.github.io/fw-mem-guard/TRY_IT.html#your-builds). You need the final GNU ld MAP file and the matching little-endian ARM ELF32 file from each build. Then copy the [workflow](.github/workflows/firmware-budget.yml), replace the build step with yours and make the check required on your branch.

## How the check is set up

- [FW Mem Guard Action 0.6.1](https://github.com/itainover-create/fw-mem-guard-action/releases/tag/v0.6.1), pinned to commit `5cf5847ff3301d18d3d860bbf7074ac6a80483f5`. It runs the Linux CLI 0.6.0. The two have separate version numbers.
- The base commit and the proposed commit are built with the same pinned toolchain: GNU Arm GCC 14.2.rel1 and newlib-nano 4.5.0 from Debian.
- The [budgets](budgets.json), the build tools and the toolchain come from the base commit. A source change cannot raise its own limit. A pull request that edits the workflow file still needs a person to review it.

These are measurements of linked images. They say nothing about timing, stack use or behavior on a board.

## License

The original code is under the [MIT License](LICENSE). The images link newlib-nano and libgcc code under its own terms, see [licenses](licenses/linked.json). The FW Mem Guard CLI is a separate product with [its own license](https://itainover-create.github.io/fw-mem-guard/LICENSE.txt).
