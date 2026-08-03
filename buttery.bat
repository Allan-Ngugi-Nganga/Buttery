@echo off
setlocal enabledelayedexpansion
title Buttery v1.3

rem ---- config (edit these) ----
rem ENCODER: amf = AMD hardware (fastest on Radeon laptops), x264 = CPU (max compatibility)
set "ENCODER=amf"
rem x264 only: preset (ultrafast..veryslow) + CRF (18-20 recommended)
set "PRESET=medium"
set "CRF=19"
rem amf only: quality offset 18-24 (lower = better quality, bigger file; 22 = good default)
set "QP=22"
rem STRETCH: 1 = 2x duration trick (EXPERIMENTAL - auto-2x playback failed our device test; verify on yours)
rem           0 = normal speed (recommended) - 4K upscale still unlocks the bitrate tier
set "STRETCH=0"

rem ============================================================
rem  Buttery v1.3 - TikTok smooth upload tool
rem
rem  Mechanism: stretch duration 2x (setpts), slow audio 2x
rem  (atempo=0.5), upscale to 4K (Lanczos) to grab a higher
rem  bitrate tier, cap fps at source fps (max 60). Upload the
rem  result via TikTok WEB on desktop with NO in-app edits.
rem  TikTok plays it back at 2x on mobile = normal speed,
rem  full 60fps smoothness, higher served bitrate.
rem
rem  Drag one or more video files onto this script.
rem  Requires ffmpeg.exe + ffprobe.exe in PATH or next to
rem  this script.  Download: https://www.gyan.dev/ffmpeg/builds/
rem ============================================================

set "FF=ffmpeg"
set "FP=ffprobe"
if exist "%~dp0ffmpeg.exe" set "FF=%~dp0ffmpeg.exe"
if exist "%~dp0ffprobe.exe" set "FP=%~dp0ffprobe.exe"

if "%FF%"=="ffmpeg" (where ffmpeg >nul 2>&1 || set "FFMISSING=1") else (if not exist "%FF%" set "FFMISSING=1")
if "%FP%"=="ffprobe" (where ffprobe >nul 2>&1 || set "FPMISSING=1") else (if not exist "%FP%" set "FPMISSING=1")

if defined FFMISSING (
    echo [ERROR] ffmpeg not found.
    echo Place ffmpeg.exe ^(and ffprobe.exe^) next to this script, or add FFmpeg to your PATH.
    echo Download: https://www.gyan.dev/ffmpeg/builds/  ^(ffmpeg-release-full.7z^)
    pause
    exit /b 1
)

"%FF%" -version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] ffmpeg found but will not run.
    echo This is often the Windows Store placeholder alias. Install real FFmpeg:
    echo   winget install Gyan.FFmpeg    ^(then reopen this window^)
    echo or drop ffmpeg.exe + ffprobe.exe next to this script.
    pause
    exit /b 1
)

if "%~1"=="" (
    echo [USAGE] Drag one or more video files onto this script.
    pause
    exit /b 1
)

echo.
echo === Buttery v1.3 ===
echo.

:nextfile
if "%~1"=="" goto done

set "INPUT=%~1"
set "OUT=%~dpn1_buttery4k.mp4"
set "RATE="
set "CAP="
set "FPS=60"
set "NUM=0"
set "DEN=1"
set "HASAUDIO="
set "SIZE="
set "SCALE=3840:2160"
set "W=0"
set "H=0"

if not exist "%INPUT%" (
    echo [SKIP] File not found: "%INPUT%"
    shift
    goto nextfile
)

rem ---- detect source framerate ----
for /f "usebackq delims=" %%R in (`cmd /c ""%FP%" -v error -select_streams v:0 -show_entries stream=r_frame_rate -of csv=p=0 "%INPUT%""`) do set "RATE=%%R"
if defined RATE (
    for /f "tokens=1,2 delims=/" %%A in ("!RATE!") do set "NUM=%%A" & set "DEN=%%B"
    if not defined DEN set "DEN=1"
    set /a FPS=NUM/DEN 2>nul
    if not defined FPS set "FPS=60"
    if !FPS! gtr 60 set "FPS=60"
    if !FPS! geq 55 set "FPS=60"
    if !FPS! lss 1 set "FPS=60"
    set "CAP=!FPS!"
)

rem ---- detect audio stream ----
for /f "usebackq delims=" %%A in (`cmd /c ""%FP%" -v error -select_streams a -show_entries stream=index -of csv=p=0 "%INPUT%""`) do set "HASAUDIO=1"

rem ---- detect orientation (landscape 3840x2160 / portrait 2160x3840) ----
for /f "usebackq delims=" %%S in (`cmd /c ""%FP%" -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "%INPUT%""`) do set "SIZE=%%S"
if defined SIZE (
    for /f "tokens=1,2 delims=," %%A in ("!SIZE!") do set "W=%%A" & set "H=%%B"
    if !H! gtr !W! set "SCALE=2160:3840"
)

echo Processing: "%INPUT%"
if defined CAP (echo   Source fps: !CAP! ^(cap for this file^)) else (set "CAP=60" & echo   Source fps: could not detect, assuming 60)
if defined HASAUDIO (echo   Audio: yes) else (echo   Audio: none ^(video-only mode^))
echo   Encoder: %ENCODER%
echo   Scale: !SCALE!
if "%STRETCH%"=="1" (echo   Mode: 2x stretch ^(experimental^)) else (echo   Mode: normal speed)
echo.

rem ---- build filters: 4K Lanczos upscale + fps cap (+ optional 2x stretch) ----
set "VFILT=[0:v]scale=!SCALE!:flags=lanczos,fps=!CAP![v]"
set "AFILT=[0:a]anull[a]"
if "%STRETCH%"=="1" (
    set "VFILT=[0:v]scale=!SCALE!:flags=lanczos,setpts=2.0*PTS,fps=!CAP![v]"
    set "AFILT=[0:a]atempo=0.5[a]"
)

rem ---- encode ----
if /i "%ENCODER%"=="amf" (
    if defined HASAUDIO (
        "%FF%" -y -i "%INPUT%" -filter_complex "!VFILT!;!AFILT!" -map "[v]" -map "[a]" -c:v h264_amf -quality quality -rc cqp -qp_i !QP! -qp_p !QP! -c:a aac -b:a 192k -movflags +faststart "%OUT%"
    ) else (
        "%FF%" -y -i "%INPUT%" -filter_complex "!VFILT!" -map "[v]" -c:v h264_amf -quality quality -rc cqp -qp_i !QP! -qp_p !QP! -movflags +faststart "%OUT%"
    )
) else (
    if defined HASAUDIO (
        "%FF%" -y -i "%INPUT%" -filter_complex "!VFILT!;!AFILT!" -map "[v]" -map "[a]" -c:v libx264 -preset %PRESET% -crf %CRF% -c:a aac -b:a 192k -movflags +faststart "%OUT%"
    ) else (
        "%FF%" -y -i "%INPUT%" -filter_complex "!VFILT!" -map "[v]" -c:v libx264 -preset %PRESET% -crf %CRF% -movflags +faststart "%OUT%"
    )
)
if errorlevel 1 (
    echo [ERROR] FFmpeg failed on "%INPUT%". See output above.
    pause
    exit /b 1
)

rem ---- verify ----
echo.
echo Done: "%OUT%"
for /f "usebackq delims=" %%S in (`cmd /c ""%FP%" -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate -of csv=p=0 "%OUT%""`) do echo   Video: %%S
for /f "usebackq delims=" %%D in (`cmd /c ""%FP%" -v error -show_entries format=duration -of csv=p=0 "%OUT%""`) do if "%STRETCH%"=="1" (echo   Duration: %%D s ^(plays at 2x on mobile, so ~half that^)) else (echo   Duration: %%D s)
echo.
if "%STRETCH%"=="1" (
    echo [REMINDER - stretch mode]
    echo   - Upload via TikTok WEB on a DESKTOP browser only
    echo   - Do NOT add text / filters / TikTok sounds inside TikTok
    echo   - Desktop web view may look slow-mo; the MOBILE app is correct
) else (
    echo [REMINDER]
    echo   - Enable Upload HD in TikTok app Settings so the higher quality is served
    echo   - Upload via TikTok web or app - normal speed, no tricks needed
)
echo.

shift
goto nextfile

:done
echo === All files processed ===
pause
