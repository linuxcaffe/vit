#!/usr/bin/env bash
# termux-modules.sh — build the Perl modules vit needs on Termux, which doesn't package them:
# Text::CharWidth, Try::Tiny and Curses, into Termux's own Perl ($PREFIX/lib/perl5/site_perl).
#
# Run it again after `pkg upgrade` brings a new Perl; modules that load are left alone. Curses
# test-compiles each of its functions, which takes several minutes on a phone: keep Termux open.
set -euo pipefail

[[ ${PREFIX:-} == /data/data/com.termux* ]] || { echo "This is for Termux; elsewhere see INSTALL" >&2; exit 1; }
for c in perl:perl make:make cc:clang curl:curl; do
    command -v "${c%:*}" >/dev/null || { echo "Needs ${c%:*}: pkg install ${c#*:}" >&2; exit 1; }
done
[[ -f $PREFIX/include/ncursesw/ncurses.h || -f $PREFIX/include/ncurses.h ]] || { echo "Needs ncurses: pkg install ncurses" >&2; exit 1; }

work=$(mktemp -d "${TMPDIR:-$PREFIX/tmp}/vit-modules.XXXXXX")
trap 'rm -rf "$work"' EXIT

# module MODULE AUTHOR-PATH SHA256
module() {
    local name=$1 file=${2##*/} dir
    if perl -M"$name" -e 1 2>/dev/null; then echo "  ok    $name"; return; fi
    echo "  build $name"
    curl -fsSL "https://cpan.metacpan.org/authors/id/$2" -o "$work/$file"
    echo "$3  $work/$file" | sha256sum -c --status || { echo "$file: wrong checksum, not used" >&2; exit 1; }
    tar xzf "$work/$file" -C "$work"
    dir=$work/${file%.tar.gz}
    if ! (
        set -e
        cd "$dir"
        if [[ $name == Curses ]]; then
            # Curses has no hints for Android; Linux's fit Termux's ncurses
            cp hints/c-linux.ncurses.h c-config.h
            export CURSES_LDFLAGS=-lncursesw CURSES_CFLAGS="-I$PREFIX/include -DNCURSES_WIDECHAR=1"
        fi
        perl Makefile.PL
        make
        make install
    ) >"$work/log" 2>&1 </dev/null; then
        tail -20 "$work/log" >&2
        echo "$name: the build failed (last lines above)" >&2
        exit 1
    fi
    perl -M"$name" -e 1
    echo "  ok    $name"
}

module Text::CharWidth K/KU/KUBOTA/Text-CharWidth-0.04.tar.gz abded5f4fdd9338e89fd2f1d8271c44989dae5bf50aece41b6179d8e230704f8
module Try::Tiny       E/ET/ETHER/Try-Tiny-0.32.tar.gz        ef2d6cab0bad18e3ab1c4e6125cc5f695c7e459899f512451c8fa3ef83fa7fc0
module Curses          G/GI/GIRAFFED/Curses-1.46.tar.gz       9631d6e3e2859c85913d8b8724f61fbebb9e932e9e50aa0493a4e0276660a3f9
echo "vit has the modules it needs"
