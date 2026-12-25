"""Build and smoke-test the standalone Windows release and package clean source."""
import argparse
import re
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT if (ROOT / "project.godot").is_file() else ROOT / "game"
BUILD = ROOT / "build" / "HD"

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--godot", type=Path, required=True)
parser.add_argument("--separate",action="store_true",help="Build alongside an active executable")
parser.add_argument("--version",help="Create a separate version directory under build/HD")
args = parser.parse_args()
if args.version:
    if args.separate or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]{0,63}",args.version):
        parser.error("--version requires a safe directory name and cannot be combined with --separate")
    BUILD = BUILD / args.version
elif args.separate:
    BUILD = BUILD / "Records"
godot = args.godot.resolve(strict=True)
BUILD.mkdir(parents=True,exist_ok=True)

readme = """Magic Jewelry
Remake by Shine Zhong · 2026

Windows x64: extract the archive and launch Magic Jewelry.exe.
In Godot 4.5.1, import project.godot and press F5.

Ten interface languages: Simplified Chinese, English, Japanese, Korean, Spanish, French, German, Portuguese, Traditional Chinese and Russian.
Classic: every 70 cleared gems awards a magic column. Play until the board overflows.
Expedition: complete five magic columns.

Arrows: move, accelerate, and cycle. Z / X: cycle. Hold Shift to reverse.
Space: drop. P: pause. R: restart. Esc: pause, then Esc again for title. M: audio on/off.
Gamepad (XInput labels): D-pad / left stick move and accelerate; A/B rotate in opposite directions; X drop; Y restart; Start pause/resume; Back/Select pause, then return to title. Menu: A confirm, B back. L/R also rotate.
Controller rumble: chain clears, sustained consecutive scoring and magic rewards only; normal landing and navigation do not vibrate.
Earned score flies as translucent, glowing digits from the matched gems to the score panel before the original scoring tick. Retry uses a dedicated top-to-bottom cover and bottom-to-top reveal on keyboard, controller and touch; title transitions retain their original direction. Pause and game-over hints follow the most recent input device.
Five or more chains launch staggered fireworks from the distant city skyline, behind the game field. Existing meteor effects are unchanged.
Landmark scenes crossfade in 0.85 seconds with the existing BGM track: China tracks use the Great Wall with a preening crane; other original tracks use New York or Paris with two walking/pecking pigeons. Original 16-track order, audio assets and playback rules are unchanged. Native 16:9 Great Wall and Paris artwork is selected in wide/fullscreen layouts without stretching or mirroring the landmarks; a shared static palette recolors the buildings, terrain, water and clouds. Animated animals, torch flames, moon and stars retain their own colors.
All music pauses when the app loses focus or is minimized. Music room resumes at its previous position on focus return; gameplay stays paused until resumed.
Settings: music volume, effects volume, virtual controls (Auto / On / Off), and display mode (Windowed / Fullscreen). F11 or Alt+Enter toggles fullscreen.
"""


def godot_run(flags, logfile, executable=godot, cwd=None, engine_log=None):
    result = subprocess.run([str(executable), *map(str, flags)], cwd=cwd or stage,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90, creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
    output = result.stdout.decode("utf-8", errors="replace")
    if engine_log is not None:
        output += engine_log.read_text(encoding="utf-8",errors="replace")
    logfile.write_text(output,encoding="utf-8")
    errors = [line.lstrip() for line in output.splitlines()
              if line.lstrip().startswith(("ERROR:", "SCRIPT ERROR:"))]
    # The editor can complete a CLI import without writing its global preferences.
    editor_errors = [line for line in errors if "editor_settings-4.5.tres" in line and
                     line.startswith(("ERROR: Cannot save file", "ERROR: Error saving editor settings"))]
    if editor_errors:
        errors = [line for line in errors if line not in editor_errors]
        save_errors = [line for line in errors if line.startswith("ERROR: Safe save failed.")]
        if len(save_errors) == 1:
            errors.remove(save_errors[0])
    # Godot 4.5.1 can emit this editor-settings teardown warning after a successful
    # CLI import/export. Never suppress runtime errors or nonzero process exits.
    if result.returncode == 0 and ("--editor" in flags or "--export-release" in flags):
        errors = [line for line in errors if line != 'ERROR: Condition "!EditorSettings::get_singleton() || !EditorSettings::get_singleton()->has_setting(p_setting)" is true. Returning: Variant()']
    if result.returncode != 0 or errors:
        raise RuntimeError(f"Godot returned {result.returncode}. See {logfile}\n{output[-1800:]}")


with tempfile.TemporaryDirectory(prefix="magic-jewelry-export-", dir=BUILD) as temp:
    stage = Path(temp)
    files = ["magic_jewelry.tscn", "magic_jewelry.gd", "magic_jewelry.gd.uid",
             "core/jewel_rules.gd", "core/jewel_rules.gd.uid", "export_presets.cfg"]
    files += ["assets/generated/sfx/"+name+".wav" for name in ("rotate","contact","clear","fill")]
    files += ["harbor.tscn","harbor.gd","harbor.gd.uid","harbor.gdshader",
              "harbor.gdshader.uid","meteor.gd","meteor.gd.uid","firework_burst.gdshader","firework_burst.gdshader.uid","board_frame.gdshader","board_frame.gdshader.uid"]
    files += ["title.tscn","title.gd","title.gd.uid","jewel_ui.gd","jewel_ui.gd.uid"]
    files += ["jewel_gate.gdshader","jewel_gate.gdshader.uid"]
    files += [str(p.relative_to(GAME)) for p in sorted((GAME/"assets/generated/ui").glob("*.png"))]
    files += [str(p.relative_to(GAME)) for p in sorted((GAME/"assets/generated/harbor").glob("*.png"))]
    files += ["assets/generated/ost/Magic Jewelry %02d.ogg" % i for i in range(1,17)]
    files += [str(p.relative_to(GAME)) for p in sorted((GAME/"assets/branding").glob("*")) if p.suffix in (".png",".ico")]
    for relative in files:
        if relative.endswith((".ogg",".wav")) and (ROOT/"asserts/audios").is_dir():
            original=ROOT/"asserts/audios"/("ogg" if relative.endswith(".ogg") else "sfx")/Path(relative).name
            if original.read_bytes() != (GAME/relative).read_bytes():
                raise ValueError("Audio copy differs: "+relative)
    for relative in files:
        dest = stage / relative
        dest.parent.mkdir(exist_ok=True,parents=True)
        shutil.copy2(GAME / relative,dest)
    (stage / "project.godot").write_text("""config_version=5

[application]
config/name="宝石方块重制版 Magic Jewelry"
run/main_scene="res://magic_jewelry.tscn"
config/features=PackedStringArray("4.5", "GL Compatibility")
config/icon="res://assets/branding/icon.png"
config/windows_native_icon="res://assets/branding/icon.ico"
boot_splash/show_image=false
boot_splash/bg_color=Color(0, 0, 0, 1)

[display]
window/size/viewport_width=256
window/size/viewport_height=240
window/size/window_width_override=1024
window/size/window_height_override=960
window/stretch/mode="canvas_items"
window/stretch/scale_mode="fractional"
window/handheld/orientation=6

[rendering]
renderer/rendering_method="gl_compatibility"
textures/canvas_textures/default_texture_filter=0
textures/vram_compression/import_etc2_astc=true
renderer/rendering_method.mobile="gl_compatibility"
""",encoding="utf-8")
    (stage/"README.txt").write_text(readme,encoding="utf-8")
    godot_run(["--headless","--editor","--import","--log-file",str(BUILD/"magic-jewelry-import-engine.log")],
              BUILD/"magic-jewelry-import.log")
    staged_exe = stage/"Magic Jewelry.exe"
    godot_run(["--headless","--export-release","Windows x64",staged_exe],
              BUILD/"magic-jewelry-export.log")
    if not staged_exe.is_file():
        raise RuntimeError("Expected Windows executable is missing")
    with staged_exe.open("rb") as file:
        if file.read(2) != b"MZ":
            raise RuntimeError("Export is not a Windows executable")
    with tempfile.TemporaryDirectory(prefix="magic-jewelry-smoke-",dir=BUILD) as smoke:
        runtime_dir = Path(smoke)
        standalone_exe = runtime_dir/staged_exe.name
        shutil.copy2(staged_exe,standalone_exe)
        engine_log = runtime_dir/"engine.log"
        godot_run(["--headless","--quit-after","30","--log-file",engine_log,"--audio-driver","Dummy","--","--qa-profile"],
                  BUILD/"magic-jewelry-release.log",executable=standalone_exe,cwd=runtime_dir,
                  engine_log=engine_log)
        shutil.copy2(engine_log,BUILD/"magic-jewelry-release-engine.log")
    shipped = BUILD/"Magic Jewelry.exe"
    shutil.copy2(staged_exe,shipped)
    with zipfile.ZipFile(BUILD/"Magic Jewelry - Windows x64.zip","w",zipfile.ZIP_DEFLATED) as archive:
        archive.write(shipped,shipped.name)
        archive.write(stage/"README.txt","README.txt")
    with zipfile.ZipFile(BUILD/"Magic Jewelry - Godot Source.zip","w",zipfile.ZIP_DEFLATED) as archive:
        for relative in files+["project.godot","README.txt"]:
            archive.write(stage/relative,relative)
        archive.write(ROOT/"tools/build_magic_jewelry.py","tools/build_magic_jewelry.py")
        archive.write(ROOT/"tools/harbor_foreground_mask.py","tools/harbor_foreground_mask.py")
        for tool in ["ui.tsv","interface.cjs","render_locale_atlases.py"]:
            archive.write(ROOT/"tools"/tool,"tools/"+tool)
        archive.write(GAME/"tests/jewel_runtime.gd","tests/jewel_runtime.gd")
        for test in ["meteor_runtime.gd","fireworks_runtime.gd","harbor_runtime.gd","level_loop.gd","audio_runtime.gd","title_runtime.gd","preferences_runtime.gd","track_cycle.gd","ui_regression.gd","stage_transition.gd","fullscreen_runtime.gd","score_feedback_runtime.gd","background_audio_runtime.gd","type7_runtime.gd","landmark_runtime.gd","locales_runtime.gd","hidden_continue_runtime.gd","branding_runtime.gd"]:
            archive.write(GAME/"tests"/test,"tests/"+test)
print("Windows release and source packages built and executable smoke test passed.")


