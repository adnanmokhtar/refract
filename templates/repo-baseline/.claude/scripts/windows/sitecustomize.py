"""Loaded by the `python3` beside it, on Windows only: lines end with LF and paths are written with `/`."""
import builtins
import io
import ntpath
import os
import sys
import types


def _ours():
    """A typed line, or a script under .claude/ or in Refract. A project's own program, or a module it
    runs, may be started by one of ours and get this folder with the environment: it is left alone."""
    given = iter(getattr(sys, "orig_argv", [""])[1:])  # before 3.10: taken as ours
    for arg in given:
        if arg in ("-X", "-W"):
            next(given, None)
        elif arg == "-" or arg.startswith("-c"):
            return True
        elif arg.startswith("-m"):
            return False
        elif not arg.startswith("-"):
            program = os.path.abspath(arg).replace("\\", "/").lower().rpartition("/.claude/worktrees/")[2]
            refract = os.path.abspath(__file__).replace("\\", "/").lower().rpartition("/templates/repo-baseline/")[0]
            return "/.claude/" in program or bool(refract) and refract.rpartition("/.claude/worktrees/")[2] + "/" in program
    return True


if os.name == "nt":
    # Said for this start only: a program this one starts gets its paths as Git Bash gives them.
    os.environ.pop("MSYS2_ARG_CONV_EXCL", None)

if os.name == "nt" and _ours():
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

    # Git's bash widens `*`, `{}`, `~` and `[]` in what a Windows program hands it, unless they are in quotes.
    import subprocess

    _joined = subprocess.list2cmdline

    def _quoted(args):
        out = []
        for arg in map(os.fsdecode, args):
            one = _joined([arg])
            if not one.startswith('"') and any(c in arg for c in "*?[]{}()~'"):
                one = '"' + one + "\\" * (len(arg) - len(arg.rstrip("\\"))) + '"'
            out.append(one)
        return " ".join(out)

    subprocess.list2cmdline = _quoted
