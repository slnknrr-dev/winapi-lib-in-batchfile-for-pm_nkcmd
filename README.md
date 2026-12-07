# win: windows: list, activate, min, max, close, topmost, wait, keys for nkcmd

| field | value |
|---|---|
| kind | package |
| name | win |
| version | 0.1.0 |
| category | desktop |
| builds | ps |
| abi | 1 |

Lists the main windows of running programs and acts on them by handle, pid or a part of the title: brings one to the front, minimizes, maximizes, closes, keeps on top, waits until it appears, sends keys. A package for [nkcmd](https://github.com/slnknrr-dev/nkcmd-cli-in-batchfile), the command set for Windows in one batch file: it does nothing on its own, run it through `nkcmd`. Build: PowerShell.

## Install

```bat
nkcmd pm add win
```

From a local file instead of the index: `nkcmd pm add win.nkpkg` (built by `build.cmd` or downloaded from the releases).

## Use

```
nkcmd win [title text]                  <hwnd> <pid> <title> of main windows; errorlevel = count
nkcmd win <hwnd|pid|title...> <action>  <hwnd> OK|FAIL <ACTION>; errorlevel = failures
    actions: activate min max restore hide show close top untop
nkcmd win wait <title text> [--timeout <sec>]   the matching windows once one appears; errorlevel = count (0 = timeout)
nkcmd win sendkeys <keys>               keys to the active window, WScript SendKeys syntax: OK SENDKEYS

a number is a window handle or a pid; text matches a part of the title, in any case
```

```bat
start notepad
call nkcmd win wait Notepad --timeout 10 && call nkcmd win Notepad max
call nkcmd win sendkeys "hello{ENTER}"
```

Only the main window of each process is listed (as `Get-Process` sees it). `close` asks the window to close, like the close button. Windows wins over `activate` when another program has the focus: the window may only flash in the taskbar. The first action compiles a small helper into `%LOCALAPPDATA%\nkcmd.cli\native` once. The tests that open a window run only with `NKTEST_UI=1`.

From another batch file, call it with `call nkcmd win ...`. `for /f` reads the output but loses the errorlevel; read the errorlevel from a direct `call`. An errorlevel below zero is an error of nkcmd or of the call: -1 bad arguments, -5 not supported by this build or this Windows.

## Build and test

```bat
build.cmd                 :: dist\win.nkpkg from every src\win.<host>.bat; version from the table above
tests\test-win.cmd      :: errorlevel = failed checks
```

Both use `nkcmd.cmd` from the `NKCMD` variable or from the nkcmd repository next to this one.

## Release

`.github/workflows/release.yml` tests and builds on every push to `main`. When the version in the table above has no release yet, it creates `v<version>` with `win.nkpkg` and `SHA256SUMS` and tells the nkcmd index (optional secret `NKCMD_DISPATCH_TOKEN`; without it the index finds the release within 15 minutes). The repository carries the topic `nkcmd-package`.

## License

MIT, see [LICENSE](LICENSE).
