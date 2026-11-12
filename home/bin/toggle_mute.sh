#!/usr/bin/env python3
"""Toggle the local TeamSpeak 3 client's microphone through ClientQuery."""

import os
import re
import socket
import sys
from pathlib import Path


HOST = os.environ.get("TS3_CLIENTQUERY_HOST", "127.0.0.1")
PORT = int(os.environ.get("TS3_CLIENTQUERY_PORT", "25639"))
INI = Path(os.environ.get("TS3_CLIENTQUERY_INI", str(Path.home() / ".ts3client/clientquery.ini")))


def fail(message):
    print(f"toggle_mute: {message}", file=sys.stderr)
    raise SystemExit(1)


def read_api_key(path):
    try:
        for line in path.read_text(encoding="utf-8").splitlines():
            name, sep, value = line.partition("=")
            if sep and name.strip().lower() in {"api_key", "apikey"}:
                key = value.strip()
                if key:
                    return key
    except OSError as exc:
        fail(f"can't read ClientQuery settings at {path}: {exc}")
    fail(f"no api_key found in {path}; check ClientQuery add-on settings")


def response(stream):
    lines = []
    while True:
        line = stream.readline()
        if not line:
            fail("ClientQuery closed the connection unexpectedly")
        text = line.decode("utf-8", errors="replace").strip()
        lines.append(text)
        if text.startswith("error id="):
            return " ".join(lines)


def run():
    key = read_api_key(INI)
    try:
        sock = socket.create_connection((HOST, PORT), timeout=2)
    except OSError as exc:
        fail(f"can't connect to ClientQuery at {HOST}:{PORT}: {exc}")

    with sock:
        sock.settimeout(2)
        stream = sock.makefile("rwb", buffering=0)
        # Consume ClientQuery's four-line greeting before sending commands.
        for _ in range(4):
            if not stream.readline():
                fail("ClientQuery closed before sending its greeting")

        def command(cmd):
            stream.write((cmd + "\r\n").encode("utf-8"))
            result = response(stream)
            if "error id=0 " not in result:
                fail(f"ClientQuery command failed: {result}")
            return result

        command("auth apikey=" + key)
        command("use")
        whoami = command("whoami")
        match = re.search(r"\bclid=(\d+)\b", whoami)
        if not match:
            fail(f"couldn't find your client ID in ClientQuery response: {whoami}")
        clid = match.group(1)

        state = command(f"clientvariable clid={clid} client_input_muted")
        mute = re.search(r"\bclient_input_muted=([01])\b", state)
        if not mute:
            fail(f"couldn't read your microphone mute state: {state}")
        new_state = "0" if mute.group(1) == "1" else "1"
        command(f"clientupdate client_input_muted={new_state}")
        print("TeamSpeak microphone " + ("unmuted" if new_state == "0" else "muted"))


if __name__ == "__main__":
    try:
        run()
    except (OSError, socket.timeout) as exc:
        fail(f"ClientQuery communication failed: {exc}")
