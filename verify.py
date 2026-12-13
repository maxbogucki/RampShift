"""Run the project checks serially, failing on engine diagnostics and timeouts."""
import argparse
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
EVIDENCE = ROOT / "evidence"
LOCAL = ROOT / ".tools/Godot.app/Contents/MacOS/Godot"
GODOT = os.environ.get("GODOT", str(LOCAL) if LOCAL.exists() else "godot")


def run(name, command, expected=None, timeout=90):
    print("Checking", name, flush=True)
    log = EVIDENCE / f"{name}.log"
    env = os.environ.copy()
    if GODOT == str(LOCAL):
        env.update(HOME=str(ROOT / ".tools"), TMPDIR=str(ROOT / ".tools"))
    with log.open("w") as output:
        try:
            result = subprocess.run(command, cwd=ROOT, env=env, stdout=output,
                                    stderr=subprocess.STDOUT, timeout=timeout)
        except subprocess.TimeoutExpired:
            raise SystemExit(f"{name} exceeded {timeout}s. See {log}\n{log.read_text()[-950:]}")
    report = log.read_text()
    if (result.returncode or any(s in report for s in ("ERROR:", "WARNING:", "FAIL "))
            or (expected and expected not in report)):
        raise SystemExit(f"{name} failed. See {log}\n{report[-950:]}")
    print("Passed", name)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--render", action="store_true", help="Open the desktop game for input and visual tests")
    parser.add_argument("--web", action="store_true", help="Export and smoke-test the loopback build")
    parser.add_argument("--extended", action="store_true", help="Play each legal custom manifest in both modes")
    args = parser.parse_args()
    EVIDENCE.mkdir(exist_ok=True)
    (EVIDENCE / ".gdignore").touch()
    (ROOT / "build").mkdir(exist_ok=True)
    (ROOT / "build/.gdignore").touch()
    headless = [GODOT, "--headless", "--single-threaded-scene"]
    run("models", [sys.executable, "tests/models.py"], "PASS aircraft mesh bounds")
    run("import", headless + ["--import"])
    for name, receipt in (("aim", "Forecast errors 0"), ("transitions", "moving "), ("gate_operator", "Gate failures 0"), ("mix", "Mix errors 0"), ("resume", "Restores 39 failures 0"), ("docking", "Dock failures 0"), ("handover", "Handover failures 0"), ("record_time", "Reported 205 best 205"), ("dispatch", "Planner failures 0"), ("gamepad", "Input failures 0"), ("career", "Career failures 0"), ("crew", "Crew failures 0"), ("shift", "COMPLETE"), ("cadence", "PASS 8 frame cadences"), ("handling", "PASS Loaded reverse"), ("operator", "Operator complete true"), ("edges", "0 failures"),
                          ("mechanics", "PASS Stationary loader"), ("clearance", "minimum jamb margin"), ("camera", "Warehouse camera obstructions {  }"), ("controls", "PASS Recover resets contact")):
        run(name, headless + ["-s", f"tests/{name}.gd"], receipt, timeout=25)
    for name, receipt in [("road", "Road errors 0"), ("stereo", "Stereo errors 0")]:
        run(name, headless + (["--fixed-fps","30"] if name=="road" else []) + ["--audio-driver", "Dummy", "-s", f"tests/{name}.gd"], receipt, timeout=25)
    run("incoming", headless + ["-s", "tests/incoming.gd"], "Loader arrival cases 30, errors 0", timeout=25)
    run("stays", headless + ["-s", "tests/hatch.gd"], "PASS Door stays", timeout=25)
    run("approach", headless + ["-s", "tests/approach.gd"], "Approach issues 0", timeout=25)
    run("driving", headless + ["-s", "tests/driving.gd"], "Course errors 0", timeout=25)
    run("relay", headless + ["-s","tests/relay.gd"], "Relay errors 0", timeout=45)
    run("sweep", headless + ["-s","tests/sweep.gd"], "Sweep errors 0", timeout=35)
    run("bonus", headless + ["-s","tests/bonus.gd"], "Roller bonus errors 0", timeout=35)
    run("optics", headless + ["-s","tests/optics.gd"], "Optics errors 0", timeout=35)
    run("stress", headless + ["-s","tests/stress.gd"], "Stress errors 0", timeout=35)
    run("pace", headless + ["-s","tests/pace.gd"], "Pace errors 0", timeout=35)
    run("diversion", headless + ["-s","tests/diversion.gd"], "Diversion errors 0", timeout=35)
    run("contracts", headless + ["-s","tests/contracts.gd"], "Contract errors 0", timeout=35)
    run("bend_coach", headless + ["-s","tests/bend_coach.gd"], "Coach errors 0")
    run("realign", headless + ["-s","tests/realign.gd"], "Realign errors 0")
    run("relay_steering", headless + ["-s","tests/relay_steering.gd"], "Steering trials 48 shocks ", timeout=30)
    run("sprint", headless + ["-s","tests/sprint.gd"], "Sprint errors 0", timeout=45)
    run("creep", headless + ["-s","tests/creep.gd"], "PASS Single creep scale", timeout=25)
    run("keys", headless + ["--fixed-fps", "20", "-s", "tests/keys.gd"], "PASS Unsecured dolly", timeout=25)
    if args.extended:
        run("custom_matrix", headless + ["-s", "tests/custom_matrix.gd"], "Manifests 138 shifts 282 missed predictions 0", timeout=180)
    if args.render:
        renderer = [GODOT, "--rendering-method", "gl_compatibility", "--position", "30,40"]
        run("sweep-render", renderer + ["--resolution","800x450","--fixed-fps","30","-s","tests/sweep.gd"], "Sweep errors 0")
        run("bonus-render", renderer + ["--resolution","800x450","--fixed-fps","30","-s","tests/bonus.gd"], "Roller bonus errors 0")
        run("optics-render", renderer + ["--resolution","800x450","--fixed-fps","30","-s","tests/optics.gd"], "Optics errors 0")
        run("stress-render", renderer + ["--resolution","800x450","--fixed-fps","30","-s","tests/stress.gd"], "Stress errors 0")
        run("pace-render", renderer + ["--resolution","800x450","--fixed-fps","30","-s","tests/pace.gd"], "Pace errors 0")
        run("diversion-render", renderer + ["--resolution","800x450","--fixed-fps","30","-s","tests/diversion.gd"], "Diversion errors 0")
        run("contracts-render", renderer + ["--resolution", "800x450", "--fixed-fps", "30", "-s", "tests/contracts.gd"], "Contract errors 0")
        run("bend-coach-render", renderer + ["--resolution", "800x450", "--fixed-fps", "30", "-s", "tests/bend_coach.gd"], "Coach errors 0")
        run("realign-render", renderer + ["--resolution", "800x450", "--fixed-fps", "30", "-s", "tests/realign.gd"], "Realign errors 0")
        run("relay-camera", renderer + ["--resolution", "800x450", "--fixed-fps", "30", "-s", "tests/relay_camera.gd"], "camera errors 0")
        run("relay-render", renderer + ["--resolution", "768x432", "--fixed-fps", "30", "-s", "tests/relay.gd"], "Relay errors 0")
        run("relay-keys", renderer + ["--resolution", "768x432", "--fixed-fps", "30", "--audio-driver", "Dummy", "-s", "tests/relay_keys.gd"], "Retry to career true", timeout=120)
        run("sprint-render", renderer + ["--resolution", "768x432", "--fixed-fps", "30", "-s", "tests/sprint.gd"], "Sprint errors 0")
        run("rush", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/rush.gd"], "Rush errors 0")
        run("rear", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/rear.gd"], "Rear errors 0")
        run("shed", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/shed.gd"], "Shed errors 0")
        run("hatch", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/hatch.gd"], "PASS Hatch sweep")
        run("palette", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/palette.gd"], "Palette errors 0")
        run("signals", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/signals.gd"], "Signal errors 0")
        run("replay", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/replay.gd"], "Replay issues 0")
        run("station", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/station.gd"], "Station errors 0")
        run("loadsheet", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/loadsheet.gd"], "Load sheet errors 0")
        run("deck", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/deck.gd"], "Deck visual errors 0")
        run("horizon", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/horizon.gd"], "Horizon issues 0")
        run("tracks", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/tracks.gd"], "Track issues 0")
        run("arrive_game", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/arrive_game.gd"], "Arrival integration errors 0")
        run("drive_loader", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/drive_loader.gd"], "Loader run errors 0")
        run("follow", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/follow.gd"], "Sightline errors 0")
        run("terminal", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/terminal.gd"], "Terminal verified true")
        run("thumb", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s", "tests/thumb.gd"], "Stick errors 0")
        run("touch", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                 "tests/touch.gd"], "PASS Tap to restore UI")
        run("opening", renderer + ["--resolution", "1120x630", "--fixed-fps", "30", "-s",
                                  "tests/opening.gd"], "Opening errors 0")
        run("underwing", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                    "tests/underwing.gd"], "Underwing issues 0")
        run("livery", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                 "tests/livery.gd"], "Livery errors 0")
        run("latches", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                  "tests/latches.gd"], "Latch errors 0")
        run("workwear", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                   "tests/workwear.gd"], "Workwear errors 0")
        run("cab", renderer + ["--resolution", "1120x630", "--fixed-fps", "30", "-s",
                              "tests/cab.gd"], "Cab errors 0")
        run("focus", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                "tests/focus.gd"], "Focus errors 0")
        run("shafts", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                 "tests/shafts.gd"], "Scatter errors 0")
        run("school", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                 "tests/school.gd"], "School errors 0")
        run("ticket", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                 "tests/ticket.gd"], "Ticket errors 0")
        run("walk", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                               "tests/walk.gd"], "Walk errors 0")
        run("ripples", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                  "tests/ripples.gd"], "Pavement changes")
        run("pads", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                               "tests/pads.gd"], "Support errors 0")
        run("forecast", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                   "tests/forecast.gd"], "Aim UI errors 0")
        run("skyline", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                  "tests/skyline.gd"], "Skyline errors 0")
        run("debrief", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                  "tests/debrief.gd"], "Debrief errors 0")
        run("graphics", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                   "tests/graphics.gd"], "Graphics errors 0")
        run("seats", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                "tests/seats.gd"], "Crew geometry errors 0")
        run("portrait", renderer + ["--resolution", "390x844", "--fixed-fps", "30", "-s",
                                   "tests/portrait.gd"], "Portrait errors 0")
        run("bend", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                "tests/bend.gd"], "Bend warning true stop true reset true")
        run("mirrors", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                   "tests/mirrors.gd"], "Mirror failures 0")
        run("wiper", renderer + ["--resolution", "932x430", "--fixed-fps", "12", "-s",
                                 "tests/wiper.gd"], "Wiper errors 0")
        run("reopen", renderer + ["--resolution", "932x430", "--fixed-fps", "12", "-s",
                                  "tests/reopen.gd"], "Reopen errors 0")
        run("board", renderer + ["--resolution", "932x430", "--fixed-fps", "12", "-s",
                                 "tests/board.gd"], "Flight board failures 0")
        run("partners", renderer + ["--resolution", "932x430", "--fixed-fps", "15", "-s",
                                    "tests/partners.gd"], "Partner failures 0")
        run("planner", renderer + ["--resolution", "932x430", "--fixed-fps", "12", "-s",
                                   "tests/planner.gd"], "Custom UI failures 0")
        run("season", renderer + ["--resolution", "932x430", "--fixed-fps", "15", "-s",
                                  "tests/season.gd"], "Season failures 0", timeout=150)
        run("arrival", renderer + ["--resolution", "932x430", "--fixed-fps", "15", "-s",
                                   "tests/arrival.gd"], "Arrival errors 0")
        run("jog", renderer + ["--resolution", "932x430", "--fixed-fps", "15", "-s",
                               "tests/jog.gd"], "Jog failures 0")
        run("manual", renderer + ["--resolution", "1120x630", "--fixed-fps", "15", "-s",
                                  "tests/manual_play.gd"], "MANUAL true", timeout=240)
        run("daylight", renderer + ["--resolution", "1120x630", "--fixed-fps", "12", "-s",
                                    "tests/daylight.gd"], "Daylight white clipping")
        run("look", renderer + ["--resolution", "1120x630", "--fixed-fps", "12", "-s",
                                "tests/look.gd"], "nose draw calls")
        run("motion", renderer + ["--resolution", "932x430", "-s", "tests/motion.gd"], "Reverse run")
        run("profile", renderer + ["--resolution", "932x430", "--fixed-fps", "30", "-s",
                                   "tests/profile.gd"], "Draw calls")
        run("play", renderer + ["--resolution", "1120x630", "--fixed-fps", "12", "-s",
                                "tests/play.gd"], "FINISHED true", timeout=240)
    if args.web:
        run("export", headless + ["--export-release", "Web", "build/index.html"])
        run("launcher", [sys.executable, "tests/launcher.py"], "PASS source and tools not served")


if __name__ == "__main__":
    main()
