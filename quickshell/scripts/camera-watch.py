#!/usr/bin/env python3
"""Qué apps tienen abierta la cámara, por eventos (sin polling).

El kernel avisa (inotify) cada vez que alguien abre o cierra /dev/video*; tras unos ms sin eventos se busca en
/proc quién la tiene abierta y se imprime una línea JSON solo cuando la lista cambia:
    [{"pid": 1234, "name": "firefox"}]
PipeWire y WirePlumber no cuentan: cuando sirven la cámara a una app, la shell ve esa app en los enlaces de
PipeWire. También se vigila /dev para las cámaras que se conectan o se quitan.

Uso: camera-watch.py [debounce_ms]
"""
import ctypes
import json
import os
import re
import select
import signal
import struct
import sys

IN_OPEN = 0x20
IN_CLOSE_WRITE = 0x08
IN_CLOSE_NOWRITE = 0x10
IN_CREATE = 0x100
IN_DELETE = 0x200
DEVICE_MASK = IN_OPEN | IN_CLOSE_WRITE | IN_CLOSE_NOWRITE
VIDEO = re.compile(r"^video\d+$")
IGNORED = {"pipewire", "wireplumber"}

libc = ctypes.CDLL(None, use_errno=True)


def exe(pid):
    try:
        return os.readlink(f"/proc/{pid}/exe")
    except OSError:
        return None


def parent(pid):
    try:
        with open(f"/proc/{pid}/stat") as f:
            return int(f.read().rsplit(")", 1)[1].split()[1])
    except (OSError, IndexError, ValueError):
        return 0


def app_of(pid):
    """El proceso principal de la app: sube mientras el padre sea el mismo programa (Firefox y Chrome abren la
    cámara desde un proceso hijo, que se llama «Isolated Web Co» o similar)."""
    binary = exe(pid)
    top = pid
    up = parent(pid)
    while binary and up > 1 and exe(up) == binary:
        top = up
        up = parent(up)
    return top


def holders():
    """Los procesos (de este usuario) con una cámara abierta."""
    found = {}
    for pid in os.listdir("/proc"):
        if not pid.isdigit():
            continue
        fd_dir = f"/proc/{pid}/fd"
        try:
            fds = os.listdir(fd_dir)
        except OSError:
            continue
        for fd in fds:
            try:
                target = os.readlink(f"{fd_dir}/{fd}")
            except OSError:
                continue
            if target.startswith("/dev/video"):
                app = app_of(int(pid))
                try:
                    with open(f"/proc/{app}/comm") as f:
                        name = f.read().strip()
                except OSError:
                    name = ""
                if name and name not in IGNORED:
                    found[app] = name
                break
    return [{"pid": p, "name": n} for p, n in sorted(found.items())]


def main():
    debounce = (int(sys.argv[1]) if len(sys.argv) > 1 else 300) / 1000
    # Si la shell se cae, este proceso se va con ella (no queda huérfano)
    PR_SET_PDEATHSIG = 1
    libc.prctl(PR_SET_PDEATHSIG, signal.SIGTERM)
    if os.getppid() == 1:
        return
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    fd = libc.inotify_init1(os.O_CLOEXEC)
    if fd < 0:
        sys.exit("inotify no disponible")
    watches = {}

    def watch(path):
        wd = libc.inotify_add_watch(fd, path.encode(), DEVICE_MASK)
        if wd >= 0:
            watches[wd] = path

    for name in os.listdir("/dev"):
        if VIDEO.match(name):
            watch(f"/dev/{name}")
    # Solo crear y borrar: abrir /dev/null y compañía no despierta este proceso
    dev_wd = libc.inotify_add_watch(fd, b"/dev", IN_CREATE | IN_DELETE)

    last = None
    while True:
        current = holders()
        if current != last:
            print(json.dumps(current), flush=True)
            last = current
        # Espera un evento y junta los que lleguen seguidos (una app abre y cierra la cámara varias veces al empezar)
        select.select([fd], [], [])
        while True:
            buf = os.read(fd, 4096)
            i = 0
            while i < len(buf):
                wd, mask, _cookie, length = struct.unpack_from("iIII", buf, i)
                name = buf[i + 16:i + 16 + length].rstrip(b"\0").decode(errors="replace")
                i += 16 + length
                if wd == dev_wd and VIDEO.match(name) and mask & IN_CREATE:
                    watch(f"/dev/{name}")
            ready, _, _ = select.select([fd], [], [], debounce)
            if not ready:
                break


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, BrokenPipeError):
        pass
