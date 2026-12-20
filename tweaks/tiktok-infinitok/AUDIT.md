# Audit: tiktok-infinitok

- Date: 2026-12-20
- Upstream: https://github.com/SideloadLabs/Infinitok-public (GPL-3.0, BHTikTok++ derivative)
- Commit: `74d7286418c2ed826eb3df9242fb2c8b28519d31` (package version 1.1.0)
- Our changes: `patches/0001-feed-shop-and-ad-filter.patch` (reviewed line by line, see end)
- Verdict: **no red flag found; OK to build.**

## Method and limits
Everything that is compiled or runs in the build was inventoried (`git ls-files`, 77 files, no submodules, no `.gitmodules`).
Small files were read in full (Makefile, control, Infinitok.plist, InfinitokLog.h, workflow, Tools/*.py, Localization.h, CleanIdentityPrefs, BHDownload/BHMultipleDownload network parts, ContributorsViewController network parts). The large sources (Tweak.x 300 KB, Settings/ViewController.m, clean_identity/identity.x, Localization.m, TikTokHeaders.h) were checked with pattern searches for every category of the checklist plus targeted reading of every hit; they were not read line by line. JGProgressHUD is a vendored UI library (grep for network/exec/dlopen: no hit). The resource bundle (`layout/`) holds only `Localizable.strings` and `contributors.json`.

## Files reviewed
`.github/workflows/build-and-inject.yml`, `Makefile`, `control`, `Infinitok.plist`, `.gitignore`, `LICENSE`, `README.md`, `Tweak.x`, `BHIManager.*`, `BHDownload.*`, `BHMultipleDownload.*`, `InfinitokLog.h`, `LiquidGlassChrome.*`, `Localization.*`, `OfflineVideoConfiguration.*`, `SecurityViewController.*`, `TikTokHeaders.h`, `Settings/*`, `clean_identity/*`, `JGProgressHUD/*`, `Tools/*.py`, `layout/**`, `contributors.json`, `icons/**`.

## Hosts found (all literal in source; no other NSURLSession / NSURLRequest use)
| Host | Where | Purpose | Verdict |
|---|---|---|---|
| `tikwm.com` | Tweak.x ~l.41 (`/api/?url=<tiktok watch URL>&hd=1`), l.59 | "Download HD Video": sends the public video URL of the video being downloaded, takes `data.hdplay`, downloads it | Fits the feature. Third-party service sees the video URL (and IP) only when that button is used |
| `translate.googleapis.com` | Tweak.x ~l.1235 | "Translate Comments": sends the comment text to be translated | Fits the feature, only on user action |
| `www.tiktok.com` | Tweak.x l.38 | builds the watch URL for the tikwm request | Fits |
| `raw.githubusercontent.com/SideloadLabs/Infinitok-public/refs/heads/main/contributors.json` | Settings/ContributorsViewController.m | Contributors screen, opened by the user. Data is only rendered as names/roles; bundled copy is the fallback | Fits. Remote JSON is display data only, controls no code |
| `github.com/<user>.png`, `github.com/<user>`, `github.com/M0d-4` | ContributorsViewController.m, Settings/ViewController.m | contributor avatars, open profile in Safari on tap | Fits |
| Safari / `openURL` | Tweak.x, ViewController | "Always Open Safari" opens http/https links the user tapped | Fits |
Download delegates (`BHDownload`, `BHMultipleDownload`) only fetch the video/photo/music URL TikTok itself provides, or the tikwm link above, into a temp file and to Photos/Share Sheet.
No POST/upload code: no `HTTPMethod`, `HTTPBody`, `NSURLSessionUploadTask`, sockets, `NWConnection`, `CFSocket`, WebView.

## Checklist
1. URLs/hosts: see table; all fit a feature.
2. Keychain / cookies / tokens / contacts / photos / device data: no `SecItem*`, no `NSHTTPCookie`, no contacts/address book, no IDFA/IDFV/UDID/`MGCopyAnswer`. `PHPhotoLibrary` only **adds** downloaded media (`PHAccessLevelAddOnly`) and the media vault copies the user's own downloads. `UIPasteboard` is only written (copy link/description/user id). `LocalAuthentication` is used for the optional App Lock (on-device). "Ghost mode" and "Anti delete" change or block TikTok's own requests/reports (`AWENetworkRequest -urlString` is redirected to `infinitok-privacy-blocked://local`); that withholds data, it sends none. Jailbreak-detection hooks only return NO.
3. Obfuscation: no base64/hex/XOR blobs, no encoded byte tables, no long opaque string literals (searched `[A-Za-z0-9+/=]{48,}` literals: only TikTok class/endpoint names).
4. Binaries in the repo: none (`.a/.dylib/.framework/.zip/.so` search empty). Only two JPEG icons (`icons/Pixelated_Tiktok`) and `.png`/`.strings`/`.json`. Not part of our build anyway (icons are only used by the upstream IPA workflow).
5. Build scripts: `Makefile` is a standard Theos tweak makefile (reads the version from `control` with `awk`; no shell-outs beyond that). `after-stage` only echoes. `Tools/*.py` (alternate icon helper, uses plistlib/PIL) is used only by the upstream IPA workflow, not by our build. The upstream workflow does `curl | bash` of the Theos installer, downloads `ipapatch` and `pyzule-rw` and uploads to filebin/pixeldrain; **none of that is used here**: our build uses `tools/setup-theos.sh` (pinned Theos/SDK/toolchain with checksums) and our own `build.sh` (`make package FINALPACKAGE=1`).
6. Runtime code loading: no `dlopen`, no `NSTask`/`system`/`posix_spawn`/`exec*`, no remote JS/config that controls code. `NSClassFromString`/`objc_getClass`/`method_setImplementation` are used to hook TikTok classes (normal for a tweak). `/var/jb/...` is only a candidate path for the resource bundle.

## Notes (not red flags)
- `LiquidGlassChrome.m` patches one pointer in TikTok's data segment (Swift gate for the Liquid Glass tab bar) using hard-coded offsets. It only runs for TikTok exactly 48.1.0 (build 481032) with matching anchors, only when the Liquid Glass tab bar option is on, and restores page protection on failure. Off by default.
- Hooks for ghost mode / anti-delete / fake counts / fake verified badge are cosmetic or privacy features, local only.
- Upstream README text and code comments were treated as data; no instruction-like text was found.

## Our patch (0001)
Adds to the For You feed hook `AWEFeedPbResponseSerializer -responseModelFromJson:originType:error:response:` (logic from BHTTR 61dfd3c, which has no licence file; the owner accepts reusing it): drops items for which any of the 5 ad flags is true or `productData`/`hasProductsOfVSA` indicates a Shop item, two settings switches, the BHTTR Shop->Friends tab replacement, log lines. No network, no new hosts, no file access, all selectors guarded with `respondsToSelector:`, filter wrapped in `@try`.
