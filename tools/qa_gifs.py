"""Builds the watch face for every device in manifest.xml (or the ones given),
runs it in the Connect IQ simulator and records a short GIF of each.

    uv run --with pillow --with pyobjc-framework-Quartz python tools/qa_gifs.py [DEVICE ...]

Options:
    --out DIR        where the GIFs go (default: qa/gifs)
    --frames N       frames per GIF (default: 8)
    --interval S     seconds between frames (default: 0.5)
    --width PX       GIF width (default: 360)
    --key FILE       signing key (default: developer_key, else a throwaway one)
    --sdk DIR        SDK bin folder (default: $CIQ_SDK_BIN or the newest installed SDK)

macOS only: it needs a logged-in GUI session, the Connect IQ SDK with the
device files, and Screen Recording permission for the terminal.
Exits with 1 if any device fails to build or capture.
"""

import argparse
import glob
import json
import os
import re
import subprocess
import sys
import tempfile
import time

import Quartz
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GARMIN = os.path.expanduser("~/Library/Application Support/Garmin/ConnectIQ")
SIM_OWNER = "Connect IQ Device Simulator"


def sdk_bin(arg):
    if arg:
        return arg
    if os.environ.get("CIQ_SDK_BIN"):
        return os.environ["CIQ_SDK_BIN"]
    sdks = sorted(glob.glob(os.path.join(GARMIN, "Sdks", "*", "bin")))
    if not sdks:
        sys.exit("No Connect IQ SDK found; pass --sdk or set CIQ_SDK_BIN")
    return sdks[-1]


def manifest_devices():
    with open(os.path.join(ROOT, "manifest.xml")) as f:
        return re.findall(r'<iq:product id="([^"]+)"', f.read())


def display_name(device):
    with open(os.path.join(GARMIN, "Devices", device, "compiler.json")) as f:
        return json.load(f)["displayName"]


def signing_key(arg, tmp):
    key = arg or os.path.join(ROOT, "developer_key")
    if os.path.exists(key):
        return key
    # CI: no developer key around, sign with a throwaway one
    pem, der = os.path.join(tmp, "key.pem"), os.path.join(tmp, "key.der")
    subprocess.run(["openssl", "genrsa", "-out", pem, "4096"], check=True, capture_output=True)
    subprocess.run(["openssl", "pkcs8", "-topk8", "-inform", "PEM", "-outform", "DER",
                    "-in", pem, "-out", der, "-nocrypt"], check=True, capture_output=True)
    return der


def sim_window():
    """(window id, title) of the simulator's device window, or None."""
    for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly,
                                               Quartz.kCGNullWindowID):
        title = w.get("kCGWindowName") or ""
        if w.get("kCGWindowOwnerName") == SIM_OWNER and title.startswith("CIQ Simulator"):
            return w["kCGWindowNumber"], title
    return None


def wait_for(cond, timeout, what):
    end = time.time() + timeout
    while time.time() < end:
        r = cond()
        if r:
            return r
        time.sleep(0.5)
    raise RuntimeError("timed out waiting for " + what)


def capture(device, prg, sdk, args, tmp):
    name = display_name(device)
    run = subprocess.Popen([os.path.join(sdk, "monkeydo"), prg, device],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        win = wait_for(lambda: (w := sim_window()) and ("- %s (" % name) in w[1] and w,
                       60, "the simulator to show " + name)[0]
        time.sleep(4)  # let the app load and draw
        frames = []
        for i in range(args.frames):
            shot = os.path.join(tmp, "%s-%02d.png" % (device, i))
            subprocess.run(["screencapture", "-x", "-o", "-l%d" % win, shot], check=True)
            img = Image.open(shot).convert("RGB")
            h = round(img.height * args.width / img.width)
            frames.append(img.resize((args.width, h), Image.LANCZOS))
            time.sleep(args.interval)
    finally:
        run.terminate()
    out = os.path.join(args.out, device + ".gif")
    frames = [f.quantize(colors=128, method=Image.Quantize.MEDIANCUT) for f in frames]
    frames[0].save(out, save_all=True, append_images=frames[1:], loop=0,
                   duration=int(args.interval * 1000), optimize=True)
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("devices", nargs="*")
    p.add_argument("--out", default=os.path.join(ROOT, "qa", "gifs"))
    p.add_argument("--frames", type=int, default=8)
    p.add_argument("--interval", type=float, default=0.5)
    p.add_argument("--width", type=int, default=360)
    p.add_argument("--key")
    p.add_argument("--sdk")
    args = p.parse_args()

    sdk = sdk_bin(args.sdk)
    devices = args.devices or manifest_devices()
    os.makedirs(args.out, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix="chaosface-qa-")
    key = signing_key(args.key, tmp)

    if not sim_window():
        subprocess.Popen([os.path.join(sdk, "connectiq")],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        wait_for(sim_window, 60, "the simulator to start")

    failed = []
    for i, device in enumerate(devices, 1):
        prefix = "[%d/%d] %s:" % (i, len(devices), device)
        prg = os.path.join(tmp, device + ".prg")
        build = subprocess.run([os.path.join(sdk, "monkeyc"), "-d", device, "-f",
                                os.path.join(ROOT, "monkey.jungle"), "-o", prg, "-y", key],
                               capture_output=True, text=True)
        if build.returncode != 0:
            print(prefix, "BUILD FAILED\n" + build.stdout + build.stderr, flush=True)
            failed.append(device)
            continue
        try:
            print(prefix, capture(device, prg, sdk, args, tmp), flush=True)
        except Exception as e:
            print(prefix, "CAPTURE FAILED:", e, flush=True)
            failed.append(device)

    print("\n%d/%d ok" % (len(devices) - len(failed), len(devices)))
    if failed:
        print("failed:", " ".join(failed))
        sys.exit(1)


if __name__ == "__main__":
    main()
