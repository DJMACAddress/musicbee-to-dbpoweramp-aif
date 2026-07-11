@echo off
setlocal

REM ====================================================================
REM  MusicBee -> dBpoweramp: Convert to 16-bit / 44.1kHz AIFF
REM ====================================================================
REM
REM  WHAT THIS DOES
REM  --------------
REM  Converts any audio file to a standard 16-bit / 44.1kHz stereo AIFF
REM  using dBpoweramp's CoreConverter, triggered from MusicBee's
REM  "Send To" external application feature.
REM
REM  - Backs up the original source file to an archive folder FIRST,
REM    before anything else happens (safety net in case anything fails).
REM  - Converts using dBpoweramp DSP effects so that:
REM      * Sample rate is only resampled if it isn't already 44.1kHz.
REM      * Bit depth is only reduced (with proper TPDF dither) if the
REM        source is higher than 16-bit (e.g. 24-bit or 32-bit).
REM        16-bit sources pass through untouched - no unnecessary
REM        dithering is applied. (Confirmed behaviour from dBpoweramp's
REM        own developers: "if the source is 16 and you use bit depth
REM        at 16, then nothing is done.")
REM  - dBpoweramp deletes the original source file itself, but only
REM    once IT has confirmed the conversion succeeded.
REM  - All output/errors are logged to a text file instead of relying
REM    on a console window (which closes too fast to read when launched
REM    by MusicBee).
REM
REM  SETUP INSTRUCTIONS
REM  -------------------
REM  1. Edit the three paths below (CORECONVERTER_PATH, ARCHIVE_FOLDER,
REM     LOG) to match your own system.
REM  2. Save this file somewhere permanent, e.g. C:\Scripts\
REM  3. In MusicBee: Preferences -> Tools -> "external application"
REM       - application path: the full path to THIS .bat file
REM       - parameters:       "<URL>"
REM       - wait:             leave unticked (each file is fast and
REM                            independent; dBpoweramp handles the
REM                            source file deletion internally so
REM                            there's no race condition to worry about)
REM  4. Right-click any track in MusicBee -> Send To -> [the name you
REM     gave this tool] to convert it.
REM
REM  REQUIREMENTS
REM  ------------
REM  - dBpoweramp Music Converter (Reference/paid tier is required for
REM    the dither option on the Bit Depth DSP effect).
REM  - Windows / MusicBee (this uses Windows batch scripting).
REM
REM ====================================================================

REM ---- EDIT THESE THREE PATHS FOR YOUR OWN SYSTEM ----
set "CORECONVERTER_PATH=C:\Program Files\dBpoweramp\CoreConverter.exe"
set "ARCHIVE_FOLDER=C:\Path\To\Your\Converted_Originals_Backup"
set "LOG=C:\Path\To\Your\conversion_log.txt"
REM ------------------------------------------------------

set "INFILE=%~1"
set "OUTFILE=%~dpn1.aif"

echo ==================================================== >> "%LOG%"
echo [%date% %time%] Starting: "%INFILE%" >> "%LOG%"

REM Make sure the archive/backup folder exists
if not exist "%ARCHIVE_FOLDER%" mkdir "%ARCHIVE_FOLDER%"

REM Step 1: Back up the source file BEFORE touching it (copy, not move)
copy /Y "%INFILE%" "%ARCHIVE_FOLDER%\" >> "%LOG%" 2>&1
if errorlevel 1 (
    echo [%date% %time%] BACKUP FAILED - conversion skipped: "%INFILE%" >> "%LOG%"
    goto :end
)
echo [%date% %time%] Backup OK. >> "%LOG%"

REM Step 2: Convert.
REM   dspeffect1 (Resample)  -> clamps sample rate to exactly 44.1kHz,
REM                              only resamples if the source differs
REM   dspeffect2 (Bit Depth) -> clamps bit depth to exactly 16-bit with
REM                              tpdf dither, only actually reduces (and
REM                              dithers) sources that are higher (24/32-bit)
REM   dspeffect3/4           -> deletes the source on success, or cleans
REM                              up a broken/partial output file on error
"%CORECONVERTER_PATH%" -infile="%INFILE%" -outfile="%OUTFILE%" -convert_to="Aiff" -channels="2" -dspeffect1="Resample=-fmin={qt}44100{qt} -fmax={qt}44100{qt}" -dspeffect2="Bit Depth=-mindepth={qt}16{qt} -maxdepth={qt}16{qt} -dither={qt}tpdf{qt}" -dspeffect3="Delete Source File=" -dspeffect4="Delete Destination File on Error=" >> "%LOG%" 2>&1

set "EXITCODE=%errorlevel%"
echo [%date% %time%] CoreConverter exit code: %EXITCODE% >> "%LOG%"

if not "%EXITCODE%"=="0" (
    echo [%date% %time%] Conversion FAILED - backup is safe in archive folder: "%INFILE%" >> "%LOG%"
    start "" notepad "%LOG%"
) else (
    echo [%date% %time%] Conversion OK. >> "%LOG%"
)

:end
endlocal
