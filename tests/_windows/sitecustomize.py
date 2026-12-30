"""Test runs on Windows only: put this folder on PYTHONPATH.

A test puts a small shell script on PATH in place of `gh` or `claude`. Windows starts no such script from
Python, so it is handed to bash, or to Python when that is what it is written in. Nothing shipped reads this file.
"""
import os
import runpy
import shutil
import subprocess
import sys

# Python loads one sitecustomize: with this one first on the path, the shipped one is run from here.
runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "templates", "repo-baseline",
                            ".claude", "scripts", "windows", "sitecustomize.py"))

if os.name == "nt":
    _start = subprocess.Popen.__init__

    def _script(name, env):
        """The shell script `name` stands for, unless a real program comes first."""
        folders = [""] if os.path.dirname(name) else (env or os.environ).get("PATH", "").split(os.pathsep)
        for folder in folders:
            path = os.path.join(folder, name)
            if os.path.isfile(path):
                with open(path, "rb") as f:
                    return path if f.read(2) == b"#!" else None
            if os.path.isfile(path + ".exe"):
                return None
        return None

    def _through_bash(self, args, *rest, **kw):
        if isinstance(args, (list, tuple)) and args and not kw.get("shell"):
            path = _script(str(args[0]), kw.get("env"))
            if path:
                with open(path, "rb") as f:
                    args = [sys.executable if b"python" in f.readline() else shutil.which("bash"), path, *args[1:]]
        _start(self, args, *rest, **kw)

    subprocess.Popen.__init__ = _through_bash

    # A checker asks for its tool before it starts it: the stand-in is found too.
    _which = shutil.which
    shutil.which = lambda name, *rest, **kw: _which(name, *rest, **kw) or _script(name, None)
