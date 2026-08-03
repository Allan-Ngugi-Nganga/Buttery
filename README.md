# Buttery

Buttery-smooth, high-bitrate gaming uploads for TikTok.

Local utility that gets gaming clips onto TikTok with higher served bitrate and full 60fps smoothness, by exploiting how TikTok's encoder allocates bitrate by resolution and re-times playback.

**What it actually does (no marketing fluff):**
- Upscales your footage to 4K (Lanczos) — this grabs a higher **bitrate tier** from TikTok's encoder. TikTok still *serves* 1080p, but the served 1080p is a downscale of a high-bitrate 4K encode = visibly cleaner than a direct 1080p upload.
- Stretches duration to 200% (`setpts=2.0*PTS`) and slows audio 50% (`atempo=0.5`).
- Caps framerate at your source fps (max 60).

**What it does NOT do:**
- ❌ It does not deliver 4K to viewers. TikTok serves 1080p max.
- ❌ It does not deliver 120fps. TikTok re-encodes to 60fps max; the 2x playback mechanism caps perceived smoothness at 60. (120fps interpolation is pure wasted compute — the platform deletes those frames, and optical-flow interpolation artifacts look terrible on fast FPS footage.)

**The result:** on the TikTok **mobile app**, your clip plays at normal speed, at 60fps smoothness, with a higher bitrate than a normal upload.

---

## How the trick works

1. The stretched file (2x duration, slowed audio) is uploaded via TikTok **web** on desktop.
2. TikTok's encoder assigns bitrate based on the file's resolution (4K = high tier) and re-encodes to its fps cap.
3. TikTok's mobile player plays the file back at **2x speed** — restoring the original duration, pitch, and motion speed, while the served file retains its high bitrate and 60fps.

> ⚠️ The load-bearing assumption is TikTok's auto-2x playback on mobile. It is **not** guaranteed behavior — it varies by app version, device, and region. When it doesn't trigger, your video stays in slow motion. Test with dummy clips first (see Test Matrix).

---

## Requirements

- Windows
- FFmpeg (`ffmpeg.exe` + `ffprobe.exe`) — either:
  - in your system PATH, or
  - placed in the same folder as `buttery.bat`
- Source footage: **H.264/AAC**, exported at **60fps or higher** (OBS / Premiere / DaVinci / CapCut render)

Install FFmpeg quickly:
```
winget install Gyan.FFmpeg
```

---

## macOS (Apple Silicon — M1/M2/M3)

The M1's VideoToolbox encoder handles 4K60 much faster than the AMD laptop path (roughly 1 min vs 5 min per minute of footage). Use `buttery.sh`:

```bash
brew install ffmpeg
chmod +x buttery.sh
./buttery.sh myclip.mp4          # or drop multiple files
```

Output is written next to each source as `*_buttery4k.mp4`, then upload via TikTok web on any desktop browser (Safari/Chrome both fine). The script auto-detects fps + audio, prefers the Apple hardware encoder, and falls back to x264 if VideoToolbox is missing.

---

## Usage

1. Drop `buttery.bat` + `ffmpeg.exe` + `ffprobe.exe` in a folder (any folder).
2. **Drag one or more video files onto `buttery.bat`**.
3. Wait for the encode. Output is written next to each source as `*_buttery4k.mp4`.
4. Upload the output file via **TikTok web on a desktop browser**.

The script auto-detects source fps (and whether audio exists), caps at 60, and prints a verification summary (resolution / fps / duration) after each encode.

---

## Recommended capture pipeline (iPad + capture card)

Target setup: **COD Mobile on iPad → capture card → this PC → OBS → buttery.bat → TikTok web**

1. **iPad → HDMI**: Lightning/USB-C Digital AV adapter → HDMI → capture card → USB to PC
2. **OBS recording settings** (this is where most quality is won or lost):
   - Base/output resolution: **1920x1080**, 60fps — match the card. Never record 720p
   - Recording quality: **CQP 16-18** (quality-based) or CBR 25-30 Mbps — OBS defaults are too low
   - Encoder: **AMD HW (AMF) H.264** on this laptop (Radeon VCN) — or NVENC on Nvidia rigs. Hardware, no dropped frames
   - Container: MKV (or MP4 if you prefer)
3. **Edit** (CapCut / Premiere / DaVinci) → export **1080p60, H.264, high bitrate, AAC**
4. **Drop the export on `buttery.bat`** → 4K upscale + 2x stretch + 60fps cap
5. **Upload via TikTok web**, zero in-app edits

> Note: 1080p60 capture is the **ideal** source for this trick. TikTok serves 60fps max, so 120fps capture would gain nothing. What matters is **bitrate at capture time**, not fps.
>
> ⚠️ **Cheap HDMI-USB capture sticks often cap at 1080p30** (the common MS2109 chipset is USB 2.0, 30fps max). Check what your card actually delivers: in OBS, open the Video Capture Device source → Configure — it shows the negotiated resolution/fps. Or record 5s and run `ffprobe` on the file. If it's 30fps, the **bitrate boost still fully applies** (the 4K upscale works at any fps) — you just won't get 60fps smoothness until you upgrade the card (Elgato HD60 S+ is the standard 1080p60 option).

---

## Performance & encoder config

Edit the config block at the top of `buttery.bat`:

| Variable | Default | Meaning |
|---|---|---|
| `ENCODER` | `amf` | `amf` = AMD hardware encode (Radeon VCN) · `x264` = CPU encode |
| `PRESET` | `medium` | x264 only: `ultrafast` … `veryslow` |
| `CRF` | `19` | x264 only: 18-20 recommended |
| `QP` | `20` | AMF only: 16-22, lower = better quality / bigger file |

Measured on this laptop (Ryzen 5 7530U, 16GB) — 3s source → 6s 4K60 output:

| Encoder | Wall time |
|---|---|
| AMF (`h264_amf`) | ~14s |
| x264 medium | ~17s |
| x264 slow | ~21s |

For a 60s clip that's ~4.6 min (AMF) vs ~7 min (x264 slow). AMF also keeps the CPU free. If AMF ever errors (driver issue), set `ENCODER=x264` and update the AMD driver from amd.com.

---

## ⚠️ Strict upload rules (the exploit breaks if you violate these)

1. **Desktop web upload only.** The patched file must be uploaded via the TikTok web interface on a desktop browser.
2. **Zero in-app modifications.** Do **not** add text, filters, captions, or TikTok library sounds during the upload flow. Any in-app edit triggers server-side re-encoding, which destroys the exploit and leaves the video **permanently in slow motion**.
3. **Expect slow-mo on desktop web.** The video may play in slow motion when viewed on TikTok's desktop web player. The mobile app is where it renders correctly.
4. **Source must be ≥60fps.** A 30fps source yields a 30fps result — the trick can't invent smoothness the source never had.
5. **Keep source ≤ 5 minutes.** The 2x stretch must stay under TikTok's upload duration cap.

---

## Test matrix (do this before relying on it)

| Test | Expected |
|---|---|
| iPhone — TikTok iOS app | Correct speed, smooth 60fps, high bitrate |
| Android — TikTok app | Correct speed, smooth 60fps, high bitrate |
| Desktop web player | Slow motion (expected — ignore) |
| Audio sync check (mobile) | In sync, correct pitch |
| Old app version / tablet | May show slow motion — platform-dependent |

If the mobile app shows slow motion: the 2x playback didn't trigger on that device/version. Document it, don't fight it.

---

## FAQ

**Why upscale to 4K if TikTok serves 1080p?**
Bitrate allocation is resolution-tiered. A 4K upload gets a much larger bit budget; the served 1080p is a downscale of that, so it's cleaner than encoding 1080p directly. This is the real "hack" — resolution is a side effect, not the point.

**Why not 120fps?**
TikTok's encoder caps at 60fps and will discard the interpolated frames. `minterpolate` also produces ghosting/warping on fast-moving FPS footage and costs 10-100x encode time. Zero upside.

**Why does it look slow-mo on my PC but fine on my phone?**
The 2x correction is a mobile-player behavior. Desktop web doesn't apply it. This is expected — check on the app.

**Is this against TikTok's ToS?**
It's grey-area: you're manipulating upload parameters to get better encoding treatment. Realistic worst case is video takedowns or account flags — not legal action. Fine for personal use; don't sell it as a product.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `[ERROR] ffmpeg not found` | Install FFmpeg (`winget install Gyan.FFmpeg`) or drop `ffmpeg.exe` + `ffprobe.exe` next to the script |
| `ffmpeg found but will not run` | You hit the Windows Store placeholder alias. Install real FFmpeg via winget |
| `[ERROR] FFmpeg failed` on an MP4 | Source likely isn't H.264/AAC. Re-export from your editor as H.264 + AAC, then retry |
| Output has no audio | Source had no audio stream — script auto-switches to video-only mode |
| Result still looks low quality on mobile | Check the source is really ≥60fps and high bitrate. The trick preserves, it doesn't create |

---

## Roadmap

- [ ] GUI wrapper (Python/Tkinter) — drag-drop window, progress bar, preset picker
- [ ] Auto-download FFmpeg if missing (setup script)
- [x] macOS `.sh` port
- [x] Encoder/preset tuning (config block at top of script)
