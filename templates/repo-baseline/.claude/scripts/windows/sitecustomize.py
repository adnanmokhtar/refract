"""Loaded by the `python3` beside it, on Windows only: lines end with LF and paths are written with `/`."""
import ntpath
import os
import sys

if os.name == "nt":
    for _stream in (sys.stdout, sys.stderr):
        if _stream is not None:
            _stream.reconfigure(newline="\n")

    def _slashed(made):
        def path(*args, **kw):
            out = made(*args, **kw)
            return out.replace("\\", "/") if isinstance(out, str) else out
        return path

    for _name in ("join", "normpath", "abspath", "realpath", "relpath", "commonpath", "expanduser"):
        setattr(ntpath, _name, _slashed(getattr(ntpath, _name)))
    os.getcwd = _slashed(os.getcwd)
    os.sep = "/"
