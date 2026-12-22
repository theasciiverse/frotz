#!/bin/sh
# Builds Frotz's curses interface (frotz) without sound. Linux: run inside
# alpine:3.22 for a fully static binary with ncurses linked in. macOS: run
# on the runner with CC_ARCH set to x86_64 or arm64; it links the system's
# own ncurses (wide-character capable) instead of Homebrew's, through
# asciiverse/macos-curses-config, so the binary needs nothing beyond macOS.
#   docker run --rm -v "$PWD":/src -w /src alpine:3.22 sh asciiverse/build.sh
# Leaves ./frotz.
set -eu
if [ -n "${MSYSTEM:-}" ]; then
  # Windows (MSYS2): Frotz's Makefile refuses it, so the curses front end
  # is compiled here against PDCurses (asciiverse/win-pdcurses.sh), with
  # asciiverse/win-compat.h for the POSIX calls MinGW lacks; the Makefile
  # only writes its two headers. Linked statically.
  sh asciiverse/win-pdcurses.sh
  pdc=$(cygpath -m "$PWD/build/pdcurses"); hw=$(cygpath -m "$PWD/asciiverse")
  make SOUND_TYPE=none OS=msys src/common/defs.h src/common/hash.h
  printf '#ifndef UX_CURSES_DEFINES_H\n#define UX_CURSES_DEFINES_H\n#define USE_CURSES_H\n#define CONFIG_DIR ""\n#define NO_SOUND\n#endif\n' > src/curses/ux_defines.h
  rm -rf build/win-obj && mkdir -p build/win-obj
  for c in src/common/*.c src/blorb/*.c src/curses/ux_*.c; do
    case $c in *ux_audio.c|*ux_audio_oss.c) continue ;; esac
    "${CC:-cc}" -std=gnu11 -O2 -Werror=implicit-function-declaration -DPDC_WIDE -DPDC_FORCE_UTF8 \
      -I"$pdc" -Isrc/common -Isrc/blorb -Isrc/curses -include "$hw/win-compat.h" \
      -c "$c" -o "build/win-obj/$(basename "$c" .c).o"
  done
  "${CC:-cc}" -static -o frotz.exe build/win-obj/*.o "$pdc/pdcurses.a"
  strip frotz.exe
  exit 0
elif [ -f /etc/alpine-release ]; then
  apk add --no-cache build-base ncurses-dev ncurses-static pkgconf git >/dev/null
  make clean >/dev/null 2>&1 || true
  make SOUND_TYPE=none LDFLAGS=-static frotz
else
  make clean >/dev/null 2>&1 || true
  make SOUND_TYPE=none CC="cc -arch $CC_ARCH" HOMEBREW_PREFIX=/nonexistent \
    CURSES_CONFIG="$PWD/asciiverse/macos-curses-config" frotz
  otool -L frotz
  if otool -L frotz | tail -n +2 | grep -v -E "^\s*/(usr/lib|System/Library)/"; then
    echo "frotz links a library outside the system" >&2; exit 1
  fi
fi
strip frotz
