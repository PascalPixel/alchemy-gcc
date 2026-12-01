# Contributing

Issues and pull requests are welcome. If a compiler here won't build on your
system, or something is hard to follow,
[open an issue](https://github.com/PascalPixel/alchemy-gcc/issues); if you know
the fix, send a PR.

These are the compilers that build
[Alchemy](https://github.com/PascalPixel/alchemy), the reconstructed source of
Camelot's two Golden Sun games, in twelve editions checked against the original
cartridges. Every matched function rests on these compilers producing tomorrow
the code they produce today, so they are frozen: most changes here are host
fixes, and a change to what a compiler produces needs evidence first. The
letters in brackets, such as (K1), are how Alchemy's tools and commits refer to
these rules.

## Host fixes

A host fix lets a compiler build and run on a current system without changing
anything it produces.

- The GCC 2.96 snapshot in `gcc/` carries its host fixes in place.
- GCC 2.95.2, pret's agbcc and binutils 2.10 stay exactly as their sources ship
  them, and `make source-check` checks each against its SHA-256 pin. The ARM
  compiler (`make -C arm`) is built from a patched copy of GCC 2.95.2: its host
  fixes go in `arm/host.patch`, one headed section per change, each saying why
  it can't change the output. The assembler is built from a copy of binutils
  2.10 with its one host fix, in the Makefile.
- Every recipe takes the host compiler and the host model from `config/host.mk`:
  GCC's 32-bit integer model, signed `char`, wrapping arithmetic, no type-based
  aliasing and no fused multiply-add, whatever the host. On i386, pass
  `CC='cc -msse2 -mfpmath=sse'`.

Run `make generated-check`, which checks that the build's generated tables come
out the same on every host, and `make -C arm probe`, which compiles small C
files that reach the places where a host could change GCC 2.95.2's output and
compares them with the output of a 32-bit Linux build.

Then show that your fix changes nothing Alchemy builds: run `make install` into
an Alchemy checkout beside this folder, then `make clean` and `make` there.
`make` must report `OK` for all twelve editions; without the clean it would
only relink what the old compilers built.

## Which compiler builds what

The [README](README.md) lists the three compilers and what each builds, and
Alchemy's Makefile holds their options. The games' Thumb C goes through the GCC
2.96 snapshot; only `SOUND_C` and `FLASH_C` (the sound and save libraries) and
`ARM_C` (code written as ARM instructions) lead anywhere else. A file takes a
route as a whole, never function by function, and The Lost Age may route a file
the way The Broken Seal does. The Lost Age's C linked only into overlays is
built with `-Os`, chosen by the file's place in the build (K1).

## Changing what a compiler produces

Reconstructing Camelot's compiler from habits seen across a whole game is fair;
fitting a compiler, an option or a route to particular functions is cheating.
Open an issue first:

- A change to the code a compiler generates needs evidence from the hardware or
  the ROM itself, never from how much C it makes match. It lands as its own
  commit, with its evidence written down here, and only with the maintainer's
  approval (K3).
- A change to an option needs one set of options that explains most of a game's
  code, its evidence written down, and the maintainer's approval (K3).
- An instruction-order mismatch alone is no reason to change compilers. Matching
  shows that these compilers produce the games' code, not that they are the ones
  Camelot ran, and object matches alone never admit a compiler: Alchemy's full
  ROM comparison and the maintainer's decision are separate gates.

## Why the compilers are what they are

**The Lost Age's tune (K2).** The Lost Age is built with The Broken Seal's
options without interworking, plus `-mtune=gba`, an ARM7TDMI tuned from GBATEK
alone, as one engineer could have done it in a weekend in 2001; it's kept as
Camelot's, not improved. It times loads and stores as ready after 3 cycles,
holding the unit for 2, and multiplies at 3 and 3; it calls through a register
with `mov lr, rN` and the second half of a Thumb `bl`; and it builds a constant
too large for one `mov` in its register, as a shifted byte plus 255 or plus its
low byte, instead of loading it from the cartridge's slow ROM. The Lost Age's
6,725 `pop {pc}` returns rule out interworking. With the tune, 805 functions of
the C matched in November 2026 differed from the ROM, against 4,265 with stock
ARM7 tuning, while The Broken Seal's C under it differed in 3,314 of 7,715, so
its compiler had none of it. The store timing and the order that tries 255 first
were read from the ROM; the multiply timing is our reading of GBATEK.

**GCC 2.95.2 for the ARM C.** Stock GCC 2.95.2, with one setting for all the
game's ARM C (`-O2 -mthumb-interwork -fomit-frame-pointer -fcall-used-r4`),
matched the game's compiled ARM routines when it was chosen in October 2026,
where agbcc's ARM compiler lacks a scheduling rule they need. GCC 2.95 to
2.95.2.1 all match alike, so 2.95.2 stands for that family, not for the release
Camelot used; the 2.96 snapshot's ARM backend changes the same routines.
