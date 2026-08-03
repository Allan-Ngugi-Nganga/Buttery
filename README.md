<h1 align="center">buttery</h1>
<p align="center">
  <em>Your gaming clips, served at the bitrate tier they deserve.</em>
  <br>
  <br>
  <a href="#quick-start">Quick Start</a> ·
  <a href="#how-it-works">How It Works</a> ·
  <a href="#configuration">Configuration</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#faq">FAQ</a>
  <br>
  <img src="https://img.shields.io/badge/version-1.3.0-fbbf24" alt="Version 1.3.0">
  <img src="https://img.shields.io/badge/license-MIT-fbbf24" alt="MIT License">
  <img src="https://img.shields.io/badge/platform-windows%20%7C%20macos-fbbf24" alt="Windows | macOS">
</p>

---

Every gaming clip you upload gets crushed. TikTok re-encodes aggressively — downscaled resolution, macroblocked motion, framerate stripped to 30fps. Creators respond by downloading unverified `.bat` files from random Discord servers. That's how you get malware.

buttery is a local utility that reclaims the quality. A 4K upscale unlocks TikTok's **high-bitrate tier** (and 4K serve where your account supports it), while your source framerate is preserved up to 60fps. Two auditable scripts, zero cloud, zero accounts, zero sketchy downloads.

**What it actually does (no marketing fluff):**
- Upscales your footage to 4K (Lanczos, orientation-aware — 3840x2160 landscape / 2160x3840 portrait). This grabs a higher **bitrate tier** from TikTok's encoder, and where your account supports it, 4K is served directly.
- Caps framerate at your source fps (max 60) — 60fps in, 60fps out.
- Optional experimental **2x stretch mode** (`STRETCH=1`): doubles duration and slows audio 50%, intended to trick players into 2x playback. **This failed our device test — the video played in slow motion on mobile.** Kept as an experiment for creators who can verify it on their own device; default mode needs no tricks.

**The result:** a cleaner, higher-bitrate upload at your source framerate. Turn on **Upload HD** in TikTok's settings so the quality is actually served.

---

## Quick Start

**Windows**

```bat
winget install Gyan.FFmpeg
rem then drag any .mp4 onto buttery.bat
```

**macOS (Apple Silicon)**

```bash
brew install ffmpeg
chmod +x buttery.sh
./buttery.sh myclip.mp4
```

Output is written next to each source as `*_buttery4k.mp4`. Upload via TikTok (app or web) and enable **Upload HD** in TikTok's settings.

## How It Works

1. **Pre-process.** buttery upscales your footage to 4K (Lanczos, matching source orientation) and caps framerate at your source fps (max 60). Optional stretch mode doubles duration and halves audio instead.
2. **Upload.** Upload the 4K file — and enable **Upload HD** in TikTok's app settings. No editing in the app.
3. **Serve.** TikTok's encoder allocates bitrate by resolution tier: a 4K upload receives a much larger bit budget than 1080p, so the served video is visibly cleaner. Accounts on the 4K rollout get the upscale served as 4K directly.

> ⚠️ The 2x stretch trick (`STRETCH=1`) is **experimental**: it relies on the player auto-playing at 2x, which did **not** happen in our device test — the video played in slow motion on mobile. Default mode is normal speed, which depends on no platform behavior at all.

## Configuration

Edit the config block at the top of the script:

| Variable | Default | Meaning |
|----------|---------|---------|
| `STRETCH` | `0` | `1` = experimental 2x duration trick · `0` = normal speed (recommended) |
| `ENCODER` | `amf` | `amf` = AMD hardware encode (Radeon VCN) · `x264` = CPU encode |
| `PRESET` | `medium` | x264 only: `ultrafast` … `veryslow` |
| `CRF` | `19` | x264 only: 18-20 recommended |
| `QP` | `22` | AMF only: 18-24, lower = better quality / bigger file |
| `QTAG` | `65` | macOS only: VideoToolbox quality 1-100, lower = better |

## Architecture

buttery employs a two-stage pipeline between your render and the platform:

**Render Layer.** A Lanczos upscale to 4K, orientation-aware. This is not about faking detail — an upscale from a 1080p source adds no real information. It's about the *bitrate ladder*: TikTok's encoder allocates budget by resolution tier, so a 4K upload receives 2-3x the bits of a 1080p one. The served video is a downscale of that high-bitrate encode, which is visibly cleaner than a direct 1080p upload.

**Delivery Layer.** The file is uploaded unedited, with TikTok's Upload HD setting enabled. No platform tricks, no fragile player behavior — the quality win comes entirely from the bitrate allocation.

(Experimental stretch mode inserts a time-remap stage — duration doubled, audio halved — intended to force 2x playback. It did not survive our device test; use at your own risk.)

## Why buttery

- **Locally yours.** Footage never leaves your machine. No cloud upload of raw clips, no accounts, no telemetry.
- **Auditable by construction.** One `.bat` and one `.sh`, MIT licensed. Read every line before you run it — that's the whole point.
- **Hardware-accelerated.** AMF on AMD, VideoToolbox on Apple Silicon. A minute of footage encodes in roughly a minute on M1; ~2 minutes on a mid-range laptop.
- **Honest engineering.** No fake-4K marketing, no 120fps snake oil, no "AI upscaling" claims. The tool preserves what your source already has and unlocks the bitrate the platform otherwise withholds.

## FAQ

**Q: Why upscale to 4K if TikTok serves 1080p?**
A: TikTok has rolled out 4K upload support, but availability varies by account and region. Either way, the upscale wins: if your account serves 4K, the upscaled file is delivered at 4K; if it caps at 1080p, the 4K upload still unlocks the higher bitrate tier and the served 1080p is a downscale of a high-bitrate 4K encode. Resolution is a lever, not a promise — an upscale from a 1080p source adds no real detail.

**Q: Why not 120fps?**
A: TikTok's encoder caps at 60fps and discards interpolated frames. Optical-flow interpolation (`minterpolate`) also ghosts on fast FPS footage and costs 10-100x encode time. Zero upside. "Real 4K120 from 1080p60" is an information problem — the missing pixels and frames don't exist in the source, and no algorithm creates information.

**Q: My video played in slow motion on mobile. What now?**
A: You used stretch mode (`STRETCH=1`) and the auto-2x playback didn't fire — that's the experimental risk. Set `STRETCH=0`, re-encode at normal speed, and re-upload. The normal path needs no platform behavior to work.

**Q: Why does my 30fps clip still look 30fps?**
A: The tool caps at your source fps — it preserves, it doesn't create. For 60fps output, capture at 60fps (OBS/console, not a 30fps capture stick or the game's built-in recorder), then TikTok serves 60fps natively with Upload HD enabled.

**Q: Is this against TikTok's ToS?**
A: The normal mode manipulates upload parameters for better encoding treatment — grey-area, realistic worst case is takedowns or account flags, not legal action. Fine for personal use; don't sell it as a product.

## License

MIT

---

*Butter is a verb.*
