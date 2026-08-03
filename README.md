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
  <img src="https://img.shields.io/badge/version-1.2.0-fbbf24" alt="Version 1.2.0">
  <img src="https://img.shields.io/badge/license-MIT-fbbf24" alt="MIT License">
  <img src="https://img.shields.io/badge/platform-windows%20%7C%20macos-fbbf24" alt="Windows | macOS">
</p>

---

Every gaming clip you upload gets crushed. TikTok re-encodes aggressively — downscaled resolution, macroblocked motion, framerate stripped to 30fps. Creators respond by downloading unverified `.bat` files from random Discord servers. That's how you get malware.

buttery is a local utility that reclaims the quality. A 4K upscale unlocks TikTok's **high-bitrate tier**, and a 2x time-stretch restores **full 60fps smoothness** on playback. Two auditable scripts, zero cloud, zero accounts, zero sketchy downloads.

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

Output is written next to each source as `*_buttery4k.mp4`. Upload it via **TikTok web on a desktop browser** — and nothing else.

## How It Works

1. **Pre-process.** buttery upscales your footage to 4K (Lanczos, matching source orientation — 3840x2160 landscape / 2160x3840 portrait), stretches duration to 200% (`setpts=2.0*PTS`), slows audio 50% (`atempo=0.5`), and caps framerate at your source fps (max 60).
2. **Upload.** The patched file goes up through TikTok's web uploader. No in-app edits, no filters, no TikTok library sounds — any of those triggers a server re-encode that destroys the trick.
3. **Playback.** TikTok's mobile player corrects the stretched file by playing it at 2x — restoring original duration, pitch, and motion speed while the served file keeps its high bitrate and 60fps.

## Configuration

Edit the config block at the top of the script:

| Variable | Default | Meaning |
|----------|---------|---------|
| `ENCODER` | `amf` | `amf` = AMD hardware encode (Radeon VCN) · `x264` = CPU encode |
| `PRESET` | `medium` | x264 only: `ultrafast` … `veryslow` |
| `CRF` | `19` | x264 only: 18-20 recommended |
| `QP` | `22` | AMF only: 18-24, lower = better quality / bigger file |
| `QTAG` | `65` | macOS only: VideoToolbox quality 1-100, lower = better |

## Architecture

buttery employs a three-stage pipeline between your render and the platform:

**Render Layer.** A Lanczos upscale to 3840x2160. This is not about delivering 4K — TikTok serves 1080p at most. It's about the *bitrate ladder*: the encoder allocates budget by resolution tier, so a 4K upload receives 2-3x the bits of a 1080p one. The served 1080p is a downscale of that high-bitrate encode, which is visibly cleaner than a direct 1080p upload.

**Stretch Layer.** Duration is doubled and audio halved while framerate is preserved. The file now carries every source frame at 2x spacing — the raw material the platform will play back at double speed.

**Delivery Layer.** Upload via web, untouched. The mobile player's 2x correction restores timing; the encoder's tier allocation is already spent. Desktop web viewers see slow motion — expected, and irrelevant.

## Why buttery

- **Locally yours.** Footage never leaves your machine. No cloud upload of raw clips, no accounts, no telemetry.
- **Auditable by construction.** One `.bat` and one `.sh`, MIT licensed. Read every line before you run it — that's the whole point.
- **Hardware-accelerated.** AMF on AMD, VideoToolbox on Apple Silicon. A minute of footage encodes in roughly a minute on M1; ~5 minutes on a mid-range laptop.
- **Honest engineering.** No fake-4K marketing, no 120fps snake oil, no "AI upscaling" claims. The trick preserves what your source already has — it doesn't invent detail.

## FAQ

**Q: Why upscale to 4K if TikTok serves 1080p?**
A: TikTok has rolled out 4K upload support, but availability varies by account and region. Either way, the upscale wins: if your account serves 4K, the upscaled file is delivered at 4K; if it caps at 1080p, the 4K upload still unlocks the higher bitrate tier and the served 1080p is a downscale of a high-bitrate 4K encode. Resolution is a lever, not a promise — an upscale from a 1080p source adds no real detail.

**Q: Why not 120fps?**
A: TikTok's encoder caps at 60fps and discards interpolated frames. Optical-flow interpolation (`minterpolate`) also ghosts on fast FPS footage and costs 10-100x encode time. Zero upside.

**Q: Why does it look slow-mo on my PC but fine on my phone?**
A: The 2x correction is a mobile-player behavior. Desktop web doesn't apply it. Check on the app.

**Q: Is this against TikTok's ToS?**
A: It's grey-area — you're manipulating upload parameters for better encoding treatment. Realistic worst case is video takedowns or account flags, not legal action. Fine for personal use; don't sell it as a product.

**Q: My capture card only does 30fps. Is buttery pointless?**
A: No. The bitrate boost applies at any framerate — the 4K upscale works regardless. You just won't get 60fps smoothness until the source is 60fps (upgrade path: Elgato HD60 S+).

## License

MIT

---

*Butter is a verb.*
