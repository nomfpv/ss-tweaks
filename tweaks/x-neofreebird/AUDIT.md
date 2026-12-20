# Audit: NeoFreeBird (x-neofreebird)

- Date: 2026-12-20
- Upstream: https://github.com/NeoFreeBird/app, default branch v7 (GPL-3.0)
- Commit: af8776e07f101bf782a1f4974cbb0889ce4610bb (control: Version 7.5.0)
- Submodules (as recorded by that commit): deps/flex/upstream = FLEXTool/FLEX 63a6f588 (built, libbhFLEX), deps/CallessKit = NeoFreeBird/CallessKit a66b1cef (built), deps/ffmpeg-kit-next/upstream = arthenica/ffmpeg-kit-next 3e223118 (source of the libffmpegkit wrapper, built), deps/zxPluginsInject/upstream d849cd51 (only for SIDELOADED=1, NOT built here), deps/OpenTwitterSafariExtension 95a204d0 (only injected into IPA builds, NOT used here).

## Reviewed
Makefile, control, BHTwitter.plist, build.sh, rebrand.sh, format.sh, .github (workflows and actions), branding/*.py (not run), layout/ (BHTwitter.bundle incl. WebLogin.js and WebXTID.js), resources/, and all 200+ files under src/ (searched for every URL/host, keychain/cookie/token/pasteboard/photos/contacts use, NSURLSession/WKWebView use, dlopen/dlsym/NSTask/system, base64/hex/XOR blobs, long encoded strings; the networking, cookie, web login, transaction-id, location label, Tenor, media download, settings and update-related files read in full or around every hit). deps/CallessKit (read in full), deps/flex/Makefile and the FLEX sources (hosts, dlopen, binaries), deps/ffmpeg-kit-next/build-ffmpeg.sh (read in full) and the apple/src wrapper (hosts, dlopen/exec, binaries). No prebuilt binaries (.a/.dylib/.framework/.appex/archives) are checked in anywhere (checked the repo and every submodule that is built).

## Hosts found
- x.com, api.x.com, twitter.com, api.twitter.com, ton.x.com, twimg.com: X's own services (web-API rewrite of CreateTweet/mutes/account/Grok requests, about-account query for location labels, web login at https://x.com/login, offscreen x.com webview for the transaction id).
- api.tenor.com/v1 with Tenor's public API key (3Z0688EVWYKH, a public key, not an account secret): GIF search in the composer, with the device locale.
- unavatar.io (+ neofreebird.com fallback images): contributor avatars on the credits page of the settings screen, fetched when that page is opened (leaks the IP address to that service only then).
- youtube.com link and github.com / neofreebird.com / stackoverflow.com links in settings and comments: opened in the browser or comments only.
- fxtwitter.com: only an example in a text-field comment (the "share link rewrite" host is user-entered).
- FFmpeg tools (fftools resources in ffmpeg-kit) reference cdn.jsdelivr.net in an HTML graph template for `-print_graphs`; never used by the app.

## Account data handling (feature-related, no red flag)
- The tweak reads X's own web session cookies (auth_token, ct0, twid; only cookies of x.com/twitter.com domains) from the app's cookie jar / its login web view, keeps them in the app's NSUserDefaults, and uses them for (a) re-sending the app's own CreateTweet / mute / account / Grok / TON media requests as web-client requests (needed because AppAttest rejects them on a sideloaded app), (b) the AboutAccountQuery for location labels. These requests go to x.com / api.x.com / ton.x.com only; the app's original request already carried the same account's OAuth credentials to the same hosts. Nothing is sent to a third party. The web bearer strings in HookHelpers.h are X's public web/native client bearer tokens.
- layout/.../WebLogin.js and WebXTID.js are injected only into X's own web views: WebLogin.js reads the signed-in handle from the page (checks origin is x.com/twitter.com), WebXTID.js calls the x.com client's own x-client-transaction-id generator in an offscreen authenticated x.com webview. No external script is loaded.
- No keychain access, no contacts/photos access beyond saving downloads, no dlopen of network paths (dlopen only of the system AudioToolbox, dlsym only of Swift runtime symbols and of X's own restoreTabIdentifiers), no NSTask/system. Pasteboard: copy actions only.

## Build scripts (the issues that need fixing)
- deps/ffmpeg-kit-next/build-ffmpeg.sh clones OpenSSL master unpinned and downloads the FFmpeg tarball from arthenica/FFmpeg without a checksum: RED FLAG CLASS 5 (unpinned downloads), MITIGATED by patches/0001-pin-openssl-and-ffmpeg.patch (OpenSSL 3.5.10 release tarball with SHA-256, FFmpeg fetched by the commit of tag n8.1.2). build.sh runs this patched script; the rest of that script only configures and compiles.
- build.sh (upstream) is not used; our build.sh runs `make package FINALPACKAGE=1` with THEOS_PACKAGE_SCHEME=rootless and retargets the three Makefile TARGET lines to the runner's iPhoneOS SDK (upstream does the same with sed in its workflow). Upstream workflows download an IPA, resource packs from catbox.moe and install pyzule from an unpinned URL; none of that runs here.
- Homebrew installs make, dpkg and ldid (tooling, not pinned).
- No injected instructions found in README, comments or notices.

## Notes
- control: `Depends: mobilesubstrate`, no ElleKit, no libhooker. The code only uses Logos (MSHookMessageEx via %hook and one explicit MSHookMessageEx in WebLinks.x).
- libbhFLEX is kept: Confirmations.m uses FLEXAlert for its confirmation dialogs and Debug settings can open the FLEX explorer.
- CallessKit.dylib (kept like in the upstream package) only acts when LP_HOME_PATH is set (LiveContainer multitask); its filter is com.apple.UIKit, so it is only loaded into the patched app when injected.

## Verdict
No real red flag. Build allowed with the OpenSSL/FFmpeg pins.
