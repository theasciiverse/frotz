# Changes from upstream

This is the Asciiverse packaging of [Frotz](https://gitlab.com/DavidGriffith/frotz),
the Z-machine interpreter by David Griffith and contributors
(GPL-2.0-or-later), built from upstream's 2.55 tag (February 2025).
Upstream is the `upstream` remote; the `asciiverse` branch carries the
changes below.

## Code

Frotz is built from the release with the curses interface and sound off
(`SOUND_TYPE=none`; only a few Infocom games used sound), plus one fix:

- `src/curses/ux_blorb.c`: when a story is a bare Z-code file, Frotz builds
  the name of a companion Blorb file by copying the story's file name with
  `memcpy` of the longer, extended length, reading past the end of the name
  and leaving the copy without its terminating zero. With a long enough path
  this corrupted the heap, and the static musl build stopped with "Illegal
  instruction" before the first screen (found with Curses, installed by av
  under ~/.local/share/asciiverse/adventures/curses/; AddressSanitizer
  reports a heap-buffer-overflow at line 100). Now a plain `strcpy` and
  `strcat`. Still present on upstream master as of 2026-10-12.

For Windows (x64 and ARM64, since v2.55-av.2), against PDCurses in the
Windows console, three files of the curses interface changed; each change
is under `_WIN32` or a test for the signal it needs, so Unix builds are
as before:

- `src/curses/ux_init.c`: the handlers for `SIGWINCH`, `SIGTTIN` and
  `SIGTTOU` are set only where those signals exist.
- `src/curses/ux_input.c`: Windows has no `select()` on the console, so
  there the key wait is curses' own: `get_wch()` with a timeout of the
  time left when the game set one, else no timeout. A resized console
  arrives as `KEY_RESIZE`; then `resize_term(0, 0)` and Frotz's own
  resize flag, which redraws as `SIGWINCH` does on Unix.
- `src/curses/ux_screen.c`: no suspending (`SIGTSTP`) on Windows.

## Packaging (new files)

- `asciiverse/build.sh`: a fully static Linux build in Alpine, and macOS
  builds that link only the system's ncurses (the script fails otherwise).
- `asciiverse/macos-curses-config`: stands in for Homebrew's
  ncurses6-config so the macOS build uses /usr/lib/libncurses.
- `asciiverse/nfpm.yaml`: .deb, .rpm, .apk and Arch packages named
  `frotz-asciiverse` (they conflict with a distribution's own frotz).
- `asciiverse/win-pdcurses.sh`: PDCurses 3.9 (public domain), pinned by
  its commit, built for the Windows build and linked in statically.
- `asciiverse/win-compat.h`: what Frotz needs from POSIX that MinGW's C
  library lacks (`strndup`, `setenv`, `wcwidth` and a few more), included
  before every file in the Windows build.
- `.github/workflows/release.yml`: builds all of it on a tag; Windows in
  MSYS2 (UCRT64 with gcc for x64, CLANGARM64 with clang for ARM64), where
  `asciiverse/build.sh` compiles the curses interface itself, since
  Frotz's Makefile refuses Windows.

## Not built

- dfrotz and sfrotz (the dumb and SDL interfaces).

## Ours

- **How to play it, at the top of README.md.** A short note on installing and
  starting it with av, or from a release archive; the original text follows
  unchanged.
