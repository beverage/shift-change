#!/usr/bin/env python3
"""The relay between DevTools' test adapter and the game test-game.sh starts.

The adapter takes one connection and reads it with no time limit. A game that
stops before it connects holds dotnet test for good, and one stopped after it
connected ends the run as though the tests it never reached did not exist. So
test-game.sh starts this first: it connects to the adapter itself, gives the
game a port of its own, and passes the game's lines on. If the game's
connection ends, or the game exits, before DevTools reports the end of the run,
it reports one failed test with the reason and ends the session itself.

    test-relay.py ADAPTER_PORT SESSION SOURCE VERDICT_FILE

Prints the port the game is to connect to, then runs until the session ends.
The process that starts it becomes the game by exec, so its parent going away
is the game exiting. VERDICT_FILE, written by test-game.sh or its watchdog,
holds the reason: a test name, a tab, then the message.
"""
import json
import os
import select
import socket
import sys
import time

# DevTools' MessageType: TestResult 1, SessionComplete 2. Status: Failed 0.
TEST_RESULT = 1
SESSION_COMPLETE = 2
FAILED = 0


def main():
    adapter_port, session, source, verdict_path = sys.argv[1:5]
    game_pid = os.getppid()

    adapter = socket.create_connection(("127.0.0.1", int(adapter_port)), timeout=30)
    adapter.settimeout(None)
    listener = socket.socket()
    listener.bind(("127.0.0.1", 0))
    listener.listen(1)
    print(listener.getsockname()[1], flush=True)

    def game_gone():
        return os.getppid() != game_pid

    def finish(default):
        # The watchdog writes its verdict before it stops the game, and checks
        # every 5 s, so a reason for an exit it saw arrives within this wait.
        deadline = time.time() + 8
        while time.time() < deadline and not os.path.exists(verdict_path):
            time.sleep(0.25)
        name, message = "GameRun", default
        try:
            with open(verdict_path, encoding="utf-8") as f:
                name, message = f.read().split("\t", 1)
        except (OSError, ValueError):
            pass
        lines = [
            {"SessionId": session, "MessageType": TEST_RESULT, "Name": name,
             "FullName": "ShiftChange.Tests." + name, "Status": FAILED, "Duration": 0,
             "Message": message.strip(), "StackTrace": None, "Source": source},
            {"SessionId": session, "MessageType": SESSION_COMPLETE, "Name": None,
             "FullName": None, "Status": FAILED, "Duration": 0, "Message": None,
             "StackTrace": None, "Source": None},
        ]
        adapter.sendall("".join(json.dumps(line) + "\n" for line in lines).encode("utf-8"))
        adapter.close()

    game = None
    while game is None:
        ready, _, _ = select.select([listener], [], [], 1.0)
        if ready:
            game, _ = listener.accept()
        elif game_gone():
            finish("the game exited before it connected to the test adapter")
            return
    listener.close()

    pending = b""
    while True:
        ready, _, _ = select.select([game], [], [], 1.0)
        if not ready:
            continue
        chunk = game.recv(65536)
        if not chunk:
            break
        pending += chunk
        while b"\n" in pending:
            line, pending = pending.split(b"\n", 1)
            adapter.sendall(line + b"\n")
            try:
                complete = json.loads(line).get("MessageType") == SESSION_COMPLETE
            except ValueError:
                complete = False
            if complete:
                adapter.close()
                return
    finish("the game exited before DevTools reported the end of the run")


if __name__ == "__main__":
    main()
