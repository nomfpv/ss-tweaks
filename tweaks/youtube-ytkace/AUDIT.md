# Audit: YTKACE (youtube-ytkace)

- Date: 2026-12-20
- Upstream: https://github.com/itzzace/ytkace (MIT)
- Commit: db24cfd9b0786fda69bee848170a029f3a28f0cc (control: Version 1.2.2)
- Reviewed: Makefile, control, YTKACE.plist, .github/workflows (build-deb.yml, build-ipa.yml, pages.yml), Scripts/*.sh, Tools/*.py (not run in this build), all 161 files under Tweak/ and Vendor/DuoKit (searched for hosts, keychain/cookie/token/photos/pasteboard use, base64/hex blobs, dlopen/system/NSTask, network POSTs; request-building code in the SponsorBlock, AiSList, Return YouTube Dislike, DeArrow, TV/HLS/SABR download, playlist, update-check and sideload files read in full around each hit), Resources/YTKACE.bundle (strings, Info.plist, the two JS files), SafariExtension (not built here). No git submodules.

## Hosts found (all fit a feature)
- youtube.com, youtu.be, i.ytimg.com, youtubei.googleapis.com: YouTube's own API (download stream resolution via TV/iOS/visionOS client, playlist download, visitor id). The signed-in "Bearer" header taken from YouTube's own authorizer is only attached to requests to youtubei.googleapis.com (PlaylistDownloader, TVClient), not to third-party hosts.
- sponsor.ajay.app, dearrow-thumb.ajay.app: SponsorBlock segments, votes (random per-install user id), DeArrow titles/thumbnails.
- returnyoutubedislikeapi.com: Return YouTube Dislike counts and optional votes (video id, vote, random id).
- raw.githubusercontent.com/Override92/AiSList, api.aisloplist.com: AiSList block/warn lists (download only) and the user-initiated "report as AI channel" POST (channel handle, video URL, user-chosen name).
- github.com/itzzace/ytkace: update check (HEAD of releases/latest, default setting "Update Alerts") and links to the project page; t.me/ytkace link. The update alert would point to the upstream repository, not to this build.
- Local-network `http://host:port` in CastDiscovery.mm: Chromecast/DIAL discovery on the LAN.
- googlevideo stream URLs come from YouTube's responses (SABR downloader).

## Other checks
- Keychain: SideloadCompatibility.mm reads/creates one dummy generic-password item only to learn the app's own access group. No other keychain, cookie, contacts access. Photos: only add-only save of downloaded media. Pasteboard: only writes (copy link/comment/transcript) and OpenLink reads it on user action.
- Base64/hex: protobuf continuation tokens, the SABR protocol, the MP4 `ftab` box and the proof-of-work puzzle for Return YouTube Dislike. No obfuscated payloads, no dlopen, no system/NSTask/posix_spawn.
- Runtime code: the bundled yt-dlp/ejs solver (Unlicense, with meriyah and astring) runs in a plain JavaScriptCore context with no native bridge, to solve YouTube's "n" challenge on the player JS. No remote config or JS controls the app.
- Vendored code: Vendor/DuoKit (small Objective-C iPhone Duo helpers, source). Vendor/FFmpeg: headers plus four prebuilt static libraries (libavcodec/libavformat/libavutil/libswscale .a) checked in and linked. Their strings contain only expected FFmpeg URLs (w3.org ttml/smil, aomedia ID3, videolan). RED FLAG CLASS 4 (prebuilt binaries linked), MITIGATED: build.sh deletes them and rebuilds FFmpeg 8.1.2 from the official ffmpeg.org tarball (SHA-256 pinned) with the upstream Scripts/build-ffmpeg.sh (LGPL, minimal configure, no network protocols, no external libs) before linking.
- Build scripts: Scripts/build-ffmpeg.sh downloads the FFmpeg tarball from ffmpeg.org without a checksum; build.sh pins the checksum. The other scripts (IPA repack, signing, Safari extension) and the upstream workflows are not used here. The upstream deb workflow installs roothide's Theos via `curl | bash`; this repository uses its own pinned Theos instead.
- No injected instructions found in README, comments or notices.

## Verdict
No real red flag. Build allowed with the FFmpeg rebuild from source.
