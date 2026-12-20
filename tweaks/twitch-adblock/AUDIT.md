# Audit: TwitchAdBlock (TwitchMods)

- Date: 2026-12-20
- Upstream: https://github.com/gunnerkidBT/TwitchAdBlock (MIT), branch `master`, an unofficial fork of level3tjg/TwitchAdBlock
- Commit: `26926da2978216ce21f74bb2ddc6c7917cd5d401` (tweak 0.1.37, release tag `v32.5-0.1.37`)
- Submodule: `fishhook` aadc161a (facebook/fishhook, source only)
- Scope: all 124 tracked files were inventoried. Read in full: `Makefile`, `control`, `TwitchAdBlock.plist`, `build.sh`, `Sideloaded.x`, `SocialLogin.x`, `Config.h`, `SettingsKeys.m` (proxy part), `TWABRemoteProxies.m`, `NSURL+TwitchAdBlock.m`, `proxies.json`, the proxy/GQL/playlist hook parts of `Tweak.x`, `VodRecovery.x` (hosts, session, replay) and `TWABGqlProtocol.m` (start); `make_proxies.py` header. Systematic searches over every `*.x`, `*.m`, `*.h`, `*.py`, `*.sh`, `*.json`, `*.strings` for URLs/hosts, auth headers, keychain/pasteboard/contacts/photos, base64/hex blobs, `dlopen`/`NSTask`/JS execution, then the hits read. `gen_hooklist.py` (the only script `make` runs) was checked for network/subprocess use (none). `SafariExtension/`, `tools/ios-monitor`, `inject_ipa.py`, `make_source.py`, `apps.json` are not part of the deb build and were only grepped. This is not a line-by-line read of the 20k lines of Objective-C.
- Prompt-injection check: README/CHANGELOG contain no instructions aimed at an agent (README mentions that the fork was made with an AI assistant: ignored).

## Build inputs
- `make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless` (what `./build.sh --debs` does). Compiled: `*.x` except `Sideloaded.x`, all `*.m`/`*.mm`, `fishhook/fishhook.c`. `before-all` runs `gen_hooklist.py` (reads the source files, writes `TWABHookList.h`; no network, no subprocess).
- `Sideloaded.x` is only compiled with `SIDELOADED=1` (jailed IPA build) and is NOT part of the deb. It is a fix for sideloaded builds: it spoofs `bundleIdentifier`/`CFBundleName` to `tv.twitch`/`Twitch` for callers inside the app bundle (so the low-latency player works), faked app-group container paths in `Documents/FakeGroupContainers`, and rewrites keychain access groups to the app's own group (the IGSideloadFix technique). Local only, no hosts, no network.
- `Secrets.h` is absent from the repository by design (`.gitignore`); `__has_include("Secrets.h")` is false, so the build contains no built-in proxy servers and no decryption keys.

## Hosts contacted at runtime, with purpose
- `gql.twitch.tv`, `*.twitch.tv`, `*.ttvnw.net` (usher/playlists), `static-cdn.jtvnw.net`, Twitch VOD CDN hosts (`*.cloudfront.net` list in `VodRecovery.x`, `vod-*.twitch.tv`): Twitch itself. The user's Twitch headers (`Authorization`, `Client-Id`, `X-Device-Id`) are copied only onto requests to `https://gql.twitch.tv/gql` (stream-rewind lookup, VOD owner lookup, VOD recovery replay).
- `7tv.io`, `cdn.7tv.app`, `api.betterttv.net`, `cdn.betterttv.net`, `api.frankerfacez.com`, `cdn.frankerfacez.com`: emote sets (7TV, BTTV, FFZ). No Twitch auth is sent; they receive channel ids / emote ids (and, only if the user turns on "7TV Name Paints", the chatter ids).
- `api.vodvod.top`: public third-party VOD index used by "Recover VODs" (experimental, off unless enabled). Receives the channel login. Requests use an ephemeral session without cookies.
- `raw.githubusercontent.com/gunnerkidBT/TwitchAdBlock/master/proxies.json`: fetched at launch when ad block + proxy are enabled (`TWABRemoteProxies.m`). Contents are described below.
- User-entered Custom Proxy (optional setting): playlist requests are rewritten to it / sent through it.
- Social sign-in (`SocialLogin.x`): when iOS refuses the https return link of a re-signed app, the same sign-in page the app asked for (twitch.tv, Google, Amazon) is shown in an in-app `WKWebView`; the callback URL `https://www.twitch.tv/auth/callback` is handed to Twitch's own handler. Logs host + path only.

## Findings
1. **Encrypted proxy list (the only obfuscation).** `proxies.json` holds four AES-256-CBC + HMAC blobs (Portugal, Belarus, Albania, Serbia) that decode to `user:pass@host:port` of the author's private ad-free-country proxy servers; the decryption key is derived from pieces in `Secrets.h`, which is generated locally by `make_proxies.py` and is NOT in the repository. Without it `twab_decryptAddr` returns nil, the whole list is rejected, and `twab_builtinProxyEntries` is empty. So in this build the blobs are inert and the app has no default servers. In the author's own release the app would route Twitch playlist requests (and GQL player-token queries, via `TWABGqlProtocol`) through those third-party servers by default; here that only happens if the user enters a Custom Proxy. Playlist rewriting to a "Luminous" proxy strips `token`/`sig`/`play_session_id` for live streams; the CONNECT-proxy path tunnels TLS (the proxy sees the destination host, not the content).
2. Consequence for features: client-side ad blocking (ad host blocking, ad-segment stripping in the HLS playlist via `NSData+TwitchAdBlock.m` and the asset resource loader, hiding upsells) still works; the "ad-free country proxy" mode needs the user's own proxy.
3. No contacts/photos/location/advertising-id/pasteboard access. Keychain code exists only in `Sideloaded.x` (not built).
4. `dlopen` only for `/System/Library/Frameworks/OSLog.framework` (log export, `TWABLogExport.m`, tokens redacted in exported logs). No `NSTask`, `system`, `posix_spawn`, no `WKUserScript`/`evaluateJavaScript`, no remote JS. The only base64 uses are the HTTP Basic auth header for a proxy and the proxy-list decryption above.
5. No prebuilt binaries are linked: `fishhook` is source; the tree has only PNGs, the `.strings` files and `SafariExtension` resources (not part of the deb).
6. Makefile uses `-Wl,-undefined,dynamic_lookup` (the tweak resolves Twitch classes at runtime); `Depends: mobilesubstrate`.
7. Tweak filter (`TwitchAdBlock.plist`): `{ Filter = { Bundles = ( "tv.twitch" ); }; }`, so the app bundle id is `tv.twitch`.

## Verdict
No malware indicators. The only notable item is the encrypted proxy list, which is inert without the author's private `Secrets.h`. **Approved to build** (no patches). Residual risks: it is a heavy tweak that hooks Twitch's networking and reads the user's Twitch auth headers by design (only forwarded to gql.twitch.tv); built for Twitch 32.5 and untested here.
