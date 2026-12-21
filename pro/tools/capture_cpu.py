"""Record one Windows process and total CPU alongside newly logged RydeMe events."""
import argparse
import csv
import ctypes as ct
from ctypes import wintypes as win
from datetime import datetime
from pathlib import Path
import re
import sys
import time


EVENT = re.compile(
    r"\[RdyeMe\] \[([\d.]+)\] "
    r"(perf \w+|shift started|accepted #\d+|spawn #\d+ \w+ rider=\d+|"
    r"group #\d+ boarding starts|journey start|settled #\d+|signed out|driver cancelled #\d+|cancel #\d+)"
)


def markers(log):
    """Return only event labels and game times. Leave an incomplete line for the next poll."""
    events = []
    while True:
        offset = log.tell()
        line = log.readline()
        if not line.endswith(b"\n"):
            log.seek(offset)
            return " | ".join(events)
        match = EVENT.search(line.decode("utf-8", errors="replace"))
        if match:
            events.append(" ".join(match.groups()))


def record(pid, log, seconds, output):
    kernel = ct.WinDLL("kernel32", use_last_error=True)
    stamp = ct.POINTER(win.FILETIME)
    kernel.OpenProcess.argtypes = [win.DWORD, win.BOOL, win.DWORD]
    kernel.OpenProcess.restype = win.HANDLE
    kernel.GetSystemTimes.argtypes = [stamp, stamp, stamp]
    kernel.GetProcessTimes.argtypes = [win.HANDLE, stamp, stamp, stamp, stamp]
    kernel.GetExitCodeProcess.argtypes = [win.HANDLE, ct.POINTER(win.DWORD)]
    kernel.CloseHandle.argtypes = [win.HANDLE]

    def checked(value):
        if not value:
            raise ct.WinError(ct.get_last_error())
        return value

    def ticks(value):
        return (value.dwHighDateTime << 32) | value.dwLowDateTime

    def read():
        idle, system, user = win.FILETIME(), win.FILETIME(), win.FILETIME()
        created, exited, core, app = win.FILETIME(), win.FILETIME(), win.FILETIME(), win.FILETIME()
        checked(kernel.GetSystemTimes(idle, system, user))
        checked(kernel.GetProcessTimes(handle, created, exited, core, app))
        # Windows includes idle time in the system kernel counter.
        return ticks(system) + ticks(user), ticks(idle), ticks(core) + ticks(app)

    handle = checked(kernel.OpenProcess(0x1000, False, pid))  # PROCESS_QUERY_LIMITED_INFORMATION
    try:
        log.seek(0, 2)
        total, idle, process = read()
        started = time.monotonic()
        status = win.DWORD()
        with output.open("x", encoding="utf-8", newline="") as stream:
            writer = csv.writer(stream)
            writer.writerow(["elapsed_s", "whole_pc_pct", "process_pct", "events_observed"])
            for _ in range(seconds):
                time.sleep(1)
                checked(kernel.GetExitCodeProcess(handle, status))
                if status.value != 259:  # STILL_ACTIVE
                    break
                new_total, new_idle, new_process = read()
                span = new_total - total
                if span <= 0:
                    continue
                busy = 100 * (1 - (new_idle - idle) / span)
                share = 100 * (new_process - process) / span
                writer.writerow([round(time.monotonic() - started, 2), round(busy, 2),
                                 round(share, 2), markers(log)])
                stream.flush()
                total, idle, process = new_total, new_idle, new_process
    finally:
        kernel.CloseHandle(handle)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pid", type=int, help="game process ID from Task Manager")
    parser.add_argument("log", type=Path, help="path to the running session's vise.log")
    parser.add_argument("--seconds", type=int, default=180)
    parser.add_argument("--output", type=Path, default=Path(datetime.now().strftime("rydeme-cpu-%Y%m%d-%H%M%S.csv")))
    args = parser.parse_args()
    if sys.platform != "win32" or not 0 < args.pid < 2**32 or args.seconds <= 0:
        parser.error("Use Windows with a valid game PID and a positive duration.")
    try:
        with args.log.open("rb") as log:
            print(f"Recording to {args.output} (Ctrl+C to stop)")
            record(args.pid, log, args.seconds, args.output)
    except KeyboardInterrupt:
        print("Recording stopped.")
    except OSError as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
