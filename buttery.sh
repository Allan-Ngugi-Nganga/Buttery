#!/usr/bin/env bash
# Buttery v1.2 - TikTok smooth upload tool (macOS version, Apple Silicon / VideoToolbox)
# Same pipeline as bypass.bat: 4K Lanczos upscale + 2x stretch + fps cap.
# Usage: ./bypass.sh video1.mp4 [video2.mp4 ...]
# Requires: ffmpeg  (install once: brew install ffmpeg)

set -u

# ---- config (edit these) ----
QTAG="65"            # videotoolbox quality 1-100, lower = better quality / bigger file
X264_PRESET="medium" # fallback CPU preset if videotoolbox is unavailable
CRF="19"             # fallback x264 quality (18-20 recommended)
# --------------------------------

FF="ffmpeg"
FP="ffprobe"

if ! command -v "$FF" >/dev/null 2>&1; then
  echo "[ERROR] ffmpeg not found. Install with: brew install ffmpeg"
  exit 1
fi

if [ "$#" -eq 0 ]; then
  echo "[USAGE] $0 video1.mp4 [video2.mp4 ...]"
  exit 1
fi

# Prefer Apple hardware encoder if this ffmpeg build has it
ENCODER="h264_videotoolbox"
if ! "$FF" -hide_banner -encoders 2>/dev/null | grep -q h264_videotoolbox; then
  echo "[WARN] h264_videotoolbox not available - falling back to x264 ($X264_PRESET)"
  ENCODER="libx264"
fi

for INPUT in "$@"; do
  [ -f "$INPUT" ] || { echo "[SKIP] not found: $INPUT"; continue; }

  BASE="${INPUT%.*}"
  OUT="${BASE}_buttery4k.mp4"

  # ---- detect source framerate (ffprobe returns e.g. 60000/1001) ----
  FPS=60
  RATE=$( "$FP" -v error -select_streams v:0 -show_entries stream=r_frame_rate -of csv=p=0 "$INPUT" 2>/dev/null | head -n1 )
  NUM="${RATE%%/*}"
  DEN="${RATE##*/}"
  if [ "$DEN" = "$RATE" ]; then DEN=""; fi
  if [ -n "${NUM:-}" ] && [ -n "${DEN:-}" ] && [ "$DEN" -gt 0 ] 2>/dev/null; then
    FPS=$(( NUM / DEN ))
  fi
  [ "$FPS" -gt 60 ] && FPS=60
  [ "$FPS" -ge 55 ] && FPS=60
  [ "$FPS" -lt 1 ] && FPS=60

  # ---- detect orientation (landscape 3840x2160 / portrait 2160x3840) ----
  SCALE="3840:2160"
  SIZE=$( "$FP" -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$INPUT" 2>/dev/null | head -n1 )
  W="${SIZE%%,*}"
  H="${SIZE##*,}"
  if [ -n "${W:-}" ] && [ -n "${H:-}" ] && [ "$H" -gt "$W" ] 2>/dev/null; then
    SCALE="2160:3840"
  fi

  # ---- detect audio stream ----
  if "$FP" -v error -select_streams a -show_entries stream=index -of csv=p=0 "$INPUT" 2>/dev/null | grep -q .; then
    AUDIO="yes"
  else
    AUDIO="no"
  fi

  echo "Processing: $INPUT (source fps: $FPS, audio: $AUDIO, encoder: $ENCODER, scale: $SCALE)"

  if [ "$ENCODER" = "h264_videotoolbox" ]; then
    if [ "$AUDIO" = "yes" ]; then
      "$FF" -y -i "$INPUT" -filter_complex "[0:v]scale=${SCALE}:flags=lanczos,setpts=2.0*PTS,fps=${FPS}[v];[0:a]atempo=0.5[a]" -map "[v]" -map "[a]" -c:v h264_videotoolbox -q:v "$QTAG" -tag:v avc1 -c:a aac -b:a 192k -movflags +faststart "$OUT"
    else
      "$FF" -y -i "$INPUT" -filter_complex "[0:v]scale=${SCALE}:flags=lanczos,setpts=2.0*PTS,fps=${FPS}[v]" -map "[v]" -c:v h264_videotoolbox -q:v "$QTAG" -tag:v avc1 -movflags +faststart "$OUT"
    fi
  else
    if [ "$AUDIO" = "yes" ]; then
      "$FF" -y -i "$INPUT" -filter_complex "[0:v]scale=${SCALE}:flags=lanczos,setpts=2.0*PTS,fps=${FPS}[v];[0:a]atempo=0.5[a]" -map "[v]" -map "[a]" -c:v libx264 -preset "$X264_PRESET" -crf "$CRF" -c:a aac -b:a 192k -movflags +faststart "$OUT"
    else
      "$FF" -y -i "$INPUT" -filter_complex "[0:v]scale=${SCALE}:flags=lanczos,setpts=2.0*PTS,fps=${FPS}[v]" -map "[v]" -c:v libx264 -preset "$X264_PRESET" -crf "$CRF" -movflags +faststart "$OUT"
    fi
  fi

  if [ $? -eq 0 ]; then
    echo "Done: $OUT"
    "$FP" -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate -of csv=p=0 "$OUT" 2>/dev/null | sed 's/^/  Video: /'
  else
    echo "[ERROR] ffmpeg failed on $INPUT"
  fi
done
