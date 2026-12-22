#!/bin/bash -eux

# Simple script for setting up all toolchain dependencies for building Helium on macOS

if ! command -v zstd >/dev/null 2>&1; then
  HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_UPGRADE=1 brew install zstd --overwrite
fi

# Avoid building coreutils and its dependencies from source on Intel runners where
# Homebrew no longer provides bottles; provide lightweight shims for the handful
# of GNU utilities used by the CI scripts.
if ! command -v greadlink >/dev/null 2>&1; then
  sudo tee /usr/local/bin/greadlink >/dev/null <<'SHIM'
#!/bin/sh
exec /usr/bin/readlink "$@"
SHIM
  sudo chmod +x /usr/local/bin/greadlink
fi
if ! command -v gsync >/dev/null 2>&1; then
  sudo tee /usr/local/bin/gsync >/dev/null <<'SHIM'
#!/bin/sh
exec /bin/sync
SHIM
  sudo chmod +x /usr/local/bin/gsync
fi
if ! command -v sha256sum >/dev/null 2>&1; then
  sudo tee /usr/local/bin/sha256sum >/dev/null <<'SHIM'
#!/bin/sh
exec /usr/bin/shasum -a 256 "$@"
SHIM
  sudo chmod +x /usr/local/bin/sha256sum
fi
if ! command -v sha1sum >/dev/null 2>&1; then
  sudo tee /usr/local/bin/sha1sum >/dev/null <<'SHIM'
#!/bin/sh
exec /usr/bin/shasum -a 1 "$@"
SHIM
  sudo chmod +x /usr/local/bin/sha1sum
fi
if ! command -v md5sum >/dev/null 2>&1; then
  sudo tee /usr/local/bin/md5sum >/dev/null <<'SHIM'
#!/bin/sh
exec /sbin/md5 -r "$@"
SHIM
  sudo chmod +x /usr/local/bin/md5sum
fi
if ! command -v timeout >/dev/null 2>&1; then
  sudo tee /usr/local/bin/timeout >/dev/null <<'SHIM'
#!/usr/bin/env python3
import os, signal, subprocess, sys

def parse_dur(s):
    if s.endswith("ms"): return float(s[:-2]) / 1000.0
    if s.endswith("s"): return float(s[:-1])
    if s.endswith("m"): return float(s[:-1]) * 60.0
    if s.endswith("h"): return float(s[:-1]) * 3600.0
    if s.endswith("d"): return float(s[:-1]) * 86400.0
    return float(s)

args = sys.argv[1:]
kill_after = None
sig = signal.SIGTERM
i = 0
while i < len(args) and args[i].startswith("-"):
    a = args[i]
    if a == "-k":
        kill_after = parse_dur(args[i + 1]); i += 2
    elif a.startswith("-k"):
        kill_after = parse_dur(a[2:]); i += 1
    elif a == "-s":
        name = args[i + 1].upper()
        sig = getattr(signal, name if name.startswith("SIG") else "SIG" + name)
        i += 2
    elif a.startswith("-s"):
        name = a[2:].upper()
        sig = getattr(signal, name if name.startswith("SIG") else "SIG" + name)
        i += 1
    elif a == "--":
        i += 1; break
    else:
        i += 1

dur = parse_dur(args[i])
cmd = args[i + 1:]
proc = subprocess.Popen(cmd, start_new_session=True)
try:
    sys.exit(proc.wait(timeout=dur))
except subprocess.TimeoutExpired:
    try:
        os.killpg(proc.pid, sig)
    except ProcessLookupError:
        pass
    try:
        proc.wait(timeout=kill_after if kill_after is not None else 5.0)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        proc.wait()
    sys.exit(124)
SHIM
  sudo chmod +x /usr/local/bin/timeout
fi

# Install Python dependencies from PyPI
pip3 install requests pillow --break-system-packages
