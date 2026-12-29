"""Loaded by the `python3` beside it, on Windows only: lines end with LF and paths are written with `/`."""
import builtins
import io
import ntpath
import os
import sys
import types

if os.name == "nt":
    for _stream in (sys.stdout, sys.stderr):
        if _stream is not None:
            _stream.reconfigure(newline="\n")

    _open = io.open

    def _lf(file, mode="r", buffering=-1, encoding=None, errors=None, newline=None, closefd=True, opener=None):
        if newline is None and "b" not in mode and "r" not in mode:
            newline = "\n"
        return _open(file, mode, buffering, encoding, errors, newline, closefd, opener)

    builtins.open = io.open = _lf

    def _slashed(made):
        def path(*args, **kw):
            out = made(*args, **kw)
            return out.replace("\\", "/") if isinstance(out, str) else out
        return path

    # A copy: ntpath's own functions call each other and split on `\`.
    os.path = sys.modules["os.path"] = types.ModuleType("os.path", ntpath.__doc__)
    vars(os.path).update({k: v for k, v in vars(ntpath).items() if k != "__name__"})
    for _name in ("join", "normpath", "abspath", "realpath", "relpath", "commonpath", "expanduser"):
        setattr(os.path, _name, _slashed(getattr(ntpath, _name)))
    os.getcwd = _slashed(os.getcwd)
    os.sep = "/"
    # Git's bash widens `*` and `[]` in what a Windows program hands it, and breaks on `.[].x`.
    os.environ["MSYS"] = (os.environ.get("MSYS", "") + " noglob").strip()
