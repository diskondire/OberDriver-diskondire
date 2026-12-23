"""Offline companion. Run from source after build.py, pointing at the selected scripts folder."""
import argparse
import configparser
import re
import hashlib
import json
from pathlib import Path
import runpy
import time
import build

# Change only the fingerprint comment to reload this VM. User text never becomes code.
SOURCE = b'''-- RydeME managed settings
local config = vise.storage.get("config")
local function send()
    if config then vise.events.emit("rdyeme.config.v1",config) end
end
vise.events.on("rdyeme.reload.v1",send)
send()
-- '''


def unique(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise ValueError("Duplicate key")
    return result


MESSAGE_FIELDS = {
    "passenger_title": "",
    "second_passenger_title": "",
    "booking_title": "",
    "booking": "{offer}",
    "second_pickup_title": "",
    "second_pickup": "{pickup}",
    "rider_waiting_title": "",
    "rider_waiting": "{seconds}",
    "dispatch_suspended_title": "",
    "wanted": "",
    "cooldown": "{time}",
    "suspension_ended_title": "",
    "suspension_ended": "",
    "ride_complete_title": "",
    "payment": "",
    "payment_bonus": "{bonus}",
    "payment_incentive": "{incentive}",
    "payment_deductions": "{fees}",
    "test_fare": "{fare}",
    "waiting": "",
    "door": "",
    "group": "",
    "walking": ""
}


def messages(raw):
    data = json.loads(raw.decode("utf-8-sig"), object_pairs_hook=unique)
    if type(data) is not dict:
        raise ValueError("Expected messages object")
    for key in ("_instructions", "_example"):
        data.pop(key, None)
    for key, lines in data.items():
        if key not in MESSAGE_FIELDS or type(lines) is not list or not 1 <= len(lines) <= 12:
            raise ValueError("Invalid category or count")
        for line in lines:
            if type(line) is not str or not line.strip() or not line.isascii() or not line.isprintable():
                raise ValueError("Invalid passenger text")
            expanded = line.replace("{driver}", "Developer")
            token = MESSAGE_FIELDS[key]
            limit = 32 if key.endswith("_title") else 96
            if token and expanded.count(token) != 1:
                raise ValueError("Missing or repeated notification field")
            if len(expanded)>limit or "{" in expanded.replace(token,"") or "}" in expanded.replace(token,""):
                raise ValueError("Invalid passenger text")
        if len(set(lines)) != len(lines):
            raise ValueError("Duplicate variant")
    return data


class Sync:
    def __init__(self, folder, installer):
        self.folder, self.api = folder, installer
        self.cache, self.seen = {}, {}
        self.revision = None

    def poll(self, pause=time.sleep):
        metadata = self.api["BASELINE"]
        paths = {key:self.api["config_path"](self.folder,key) for key in ("RydeME.ini","messages.json")}
        paths[metadata] = (self.api["config_path"](self.folder,self.api["BASELINE_NAME"])
                           if "BASELINE_NAME" in self.api else self.folder/metadata)
        self.api["inspect"](self.folder/".data")
        def sample():
            result = {}
            for key,path in paths.items():
                if self.api["inspect"](path):
                    with path.open("rb") as f:
                        result[key] = f.read(65537)
            return result
        files = sample()
        # A fresh watcher must not replay a stale cache after both sources disappeared.
        stale = self.revision is None and (self.folder/"rdyeme_sync.luau").exists()
        if files == self.seen and not stale:
            return False
        pause(.5)
        if files != sample():
            return False
        for key in self.seen.keys() - files.keys():
            print(key, "missing, retaining cache")
        for key, raw in files.items():
            if key == metadata:
                continue
            if raw == self.seen.get(key) and (key != "RydeME.ini" or files.get(metadata)==self.seen.get(metadata)):
                continue
            try:
                if len(raw)>65536:
                    raise ValueError("Too large")
                self.cache[key] = messages(raw) if key=="messages.json" else self.api["parse_ini"](raw, True, files.get(metadata))
            except (ValueError, RecursionError, SyntaxError, configparser.Error):
                print(key, "invalid, retaining cache")
        config = dict(settings=self.cache.get("RydeME.ini",{}), messages=self.cache.get("messages.json",{}))
        payload = json.dumps({"config":config},sort_keys=True,separators=(",",":")).encode()
        revision = hashlib.sha256(payload).hexdigest().encode()
        if revision != self.revision:
            self.publish(payload, revision)
        self.seen, self.revision = files, revision
        return True

    def publish(self, payload, revision):
        entry = self.folder/"rdyeme_sync.luau"
        folder = self.folder/".data"
        folder.mkdir(exist_ok=True)
        self.api["inspect"](folder)
        target = folder/"rdyeme_sync.json"
        read, replace = self.api["read"], self.api["replace"]
        old, previous = read(entry), read(target)
        if old is not None and not re.fullmatch(re.escape(SOURCE)+b"[a-f0-9]{64}",old):
            raise ValueError("Companion file conflict")
        if previous is not None and old != SOURCE+hashlib.sha256(previous).hexdigest().encode():
            raise ValueError("Companion cache conflict")
        if previous != payload:
            replace(target,previous,payload)
        try:
            if old != SOURCE+revision:
                replace(entry,old,SOURCE+revision)
        except BaseException:
            if previous != payload:
                replace(target,payload,previous)
            raise


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scripts",type=Path)
    parser.add_argument("--watch",action="store_true")
    args = parser.parse_args()
    app = runpy.run_path(str(build.ROOT/"dist"/f"RydeME-Partner-{build.VERSION}.py"))
    sync = Sync(args.scripts,app)
    last_error = None
    while True:
        try:
            sync.poll()
            last_error = None
        except (ValueError, OSError) as error:
            if not args.watch:
                raise
            if last_error != str(error):
                last_error = str(error)
                print("Sync paused until the conflict clears:", last_error)
        if not args.watch:
            break
        time.sleep(5)
