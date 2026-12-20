# ss-tweaks

Reproducible builds of iOS tweaks used by Sideload Studio recipes.

Every tweak lives in `tweaks/<id>/`:

- `source.json` pins the upstream repository and the exact commit that is built, the runner (`ubuntu-24.04` or `macos-15`) and the upstream licence.
- `AUDIT.md` records the malware review of that commit (date, commit, findings). A commit is only built after it was reviewed; an update means reviewing the diff.
- `patches/*.patch` (optional) are applied with `git apply` on top of the pinned commit.
- `build.sh <source-dir> <out-dir>` builds the tweak and leaves the files to publish (`.deb`/`.dylib`) in `<out-dir>`.

Builds run only by hand (`Actions` -> `build-tweak` -> `Run workflow`, input `tweak`). The workflow checks out the pinned commit, verifies it, applies the patches, sets up a pinned Theos (`tools/setup-theos.sh`), runs `build.sh` and publishes a release `<id>-v<version>-r<revision>-<commit>` whose assets carry GitHub's SHA-256 `digest`. Recipes pin those digests.

Upstream projects keep their own licences; patches here are under the licence of the project they modify.
