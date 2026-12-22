<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/hero-still.webp">
  <img src="docs/hero.webp" alt="ss-tweaks: pinned, read, rebuilt" width="100%">
</picture>

<br>

Reproducible builds of iOS tweaks used by Sideload Studio recipes.

<img src="docs/pipeline.webp" alt="pin one commit, read it, patch it, build it, seal it with a digest" width="100%">

## tweaks

| tweak | upstream | commit | runner | review |
|---|---|---|---|---|
| **[apollo-reborn](tweaks/apollo-reborn)** | [Apollo-Reborn/Apollo-Reborn](https://github.com/Apollo-Reborn/Apollo-Reborn) | [`caa8fc7`](https://github.com/Apollo-Reborn/Apollo-Reborn/commit/caa8fc74ac40071ca90191d6863e4a072842281e) | `macos-15` | [audit](tweaks/apollo-reborn/AUDIT.md) |
| **[spotify-eevee](tweaks/spotify-eevee)** | [SideloadLabs/EeveeSpotifyReincarnated](https://github.com/SideloadLabs/EeveeSpotifyReincarnated) | [`f733e46`](https://github.com/SideloadLabs/EeveeSpotifyReincarnated/commit/f733e46063398fd64e86e7e520cb51652aead8af) | `macos-15` | [audit](tweaks/spotify-eevee/AUDIT.md) |
| **[tiktok-infinitok](tweaks/tiktok-infinitok)** | [SideloadLabs/Infinitok-public](https://github.com/SideloadLabs/Infinitok-public) | [`74d7286`](https://github.com/SideloadLabs/Infinitok-public/commit/74d7286418c2ed826eb3df9242fb2c8b28519d31) | `ubuntu-24.04` | [audit](tweaks/tiktok-infinitok/AUDIT.md) |
| **[twitch-adblock](tweaks/twitch-adblock)** | [gunnerkidBT/TwitchAdBlock](https://github.com/gunnerkidBT/TwitchAdBlock) | [`26926da`](https://github.com/gunnerkidBT/TwitchAdBlock/commit/26926da2978216ce21f74bb2ddc6c7917cd5d401) | `ubuntu-24.04` | [audit](tweaks/twitch-adblock/AUDIT.md) |
| **[x-neofreebird](tweaks/x-neofreebird)** | [NeoFreeBird/app](https://github.com/NeoFreeBird/app) | [`af8776e`](https://github.com/NeoFreeBird/app/commit/af8776e07f101bf782a1f4974cbb0889ce4610bb) | `macos-15` | [audit](tweaks/x-neofreebird/AUDIT.md) |
| **[youtube-ytkace](tweaks/youtube-ytkace)** | [itzzace/ytkace](https://github.com/itzzace/ytkace) | [`db24cfd`](https://github.com/itzzace/ytkace/commit/db24cfd9b0786fda69bee848170a029f3a28f0cc) | `ubuntu-24.04` | [audit](tweaks/youtube-ytkace/AUDIT.md) |

## what's in `tweaks/<id>/`

| | |
|---|---|
| `source.json` | pins the upstream repository and the exact commit that is built, the runner (`ubuntu-24.04` or `macos-15`) and the upstream licence |
| `AUDIT.md` | the malware review of that commit (date, commit, findings) |
| `patches/*.patch` | optional, applied with `git apply` on top of the pinned commit |
| `build.sh <source-dir> <out-dir>` | builds the tweak and leaves the files to publish (`.deb`/`.dylib`) in `<out-dir>` |

> [!IMPORTANT]
> A commit is only built after it was reviewed. An update means reviewing the diff.

## build

Builds run only by hand: **Actions** → **build-tweak** → **Run workflow**, input `tweak`.

The workflow checks out the pinned commit, verifies it, applies the patches, sets up a pinned Theos
(`tools/setup-theos.sh`), runs `build.sh` and publishes a release `<id>-v<version>-r<revision>-<commit>` whose assets
carry GitHub's SHA-256 `digest`. Recipes pin those digests.

## licence

Upstream projects keep their own licences; patches here are under the licence of the project they modify.
