# Contributing

Issues and pull requests are welcome. If a compiler here won't build on your
system, or something is hard to follow,
[open an issue](https://github.com/PascalPixel/alchemy-gcc/issues); if you know
the fix, send a PR.

These are the compilers that build
[Alchemy](https://github.com/PascalPixel/alchemy), the reconstructed source of
Camelot's two Golden Sun games for the Game Boy Advance. Alchemy builds twelve
editions, both games in six languages, and checks each against the original
cartridge. Every function it matches rests on these compilers producing tomorrow
the code they produce today, so they are frozen: most changes here are host
fixes, and a change to what a compiler produces needs evidence first. The
letters in brackets, such as (K1), are how Alchemy's tools and commits refer to
these rules.

## Host fixes

A host fix lets a compiler build and run on a current system without changing
anything it produces.

- The GCC 2.96 snapshot in `gcc/` carries its host fixes in place.
- GCC 2.95.2, pret's agbcc and binutils 2.10 are kept exactly as their sources
  ship them, and `make source-check` checks each against its SHA-256 pin. The
  ARM compiler is built from a patched copy: its host fixes go in
  `arm/host.patch`, one headed section per change, as
  [`arm/README.md`](arm/README.md) describes.
- `make generated-check` checks that the tables the build generates come out as
  the same text on every host, and `make -C arm probe` runs the ARM compiler's
  probes. Run both.

Then show that your fix changes nothing Alchemy builds. In an Alchemy checkout,
point the `alchemy-gcc` submodule at your change, delete `tools/out/compilers`
so that Alchemy builds the compilers again (it builds them only when they're
missing), and run `make`: it must report `OK` for all twelve editions.

## Which compiler builds what

The [README](README.md) lists the three compilers and what each builds.
Alchemy's Makefile holds their options. The games' Thumb C goes through the GCC
2.96 snapshot, and only three routes lead anywhere else: `SOUND_C` and `FLASH_C`
for the sound and save libraries, and `ARM_C` for code written as ARM
instructions. A file takes a route as a whole, never function by function, and
what The Broken Seal routes one way, The Lost Age may route the same way. The
Lost Age's C that is linked only into overlays is built with `-Os` instead of
`-O2`, chosen the same way, by the file's place in the build (K1).

## Changing what a compiler produces

Reconstructing Camelot's compiler from habits seen across a whole game is fair;
fitting a compiler, an option or a route to particular functions is cheating.

- A change to the code a compiler generates needs evidence from the hardware or
  from the ROM itself, never from how much C it makes match. Open an issue
  first: it lands as its own commit, with its evidence written down here, and
  only with the maintainer's approval (K3).
- A change to an option needs one set of options that explains most of a game's
  code, with its evidence written down, and the maintainer's approval (K3).
- An instruction-order mismatch alone is no reason to change compilers. Matching
  shows that these compilers produce the games' code, not that they are the
  exact ones Camelot ran.

## The Lost Age's tune

The Lost Age is built with The Broken Seal's options without interworking, plus
`-mtune=gba`, an ARM7TDMI tuned from GBATEK alone, as one engineer could have
done it in a weekend in 2001. Both were chosen from what the ROM and the
hardware show, never from how much code they make match, and the tune is kept as
Camelot's, not improved (K2).

### What the tune does

- **Timings.** In `arm.md`'s scheduling units, a load or a store is ready after
  3 cycles and holds the unit for 2 (`3 2`), from GBATEK's LDR timing of
  1S+1N+1I, and a multiply after 3 and for 3 (`3 3`), from MUL's 1S+mI with m =
  2 for an operand within 16 bits.
- **Calls through a register.** Without interworking, the target goes into `lr`
  and the second half of a Thumb `bl` runs on its own (`mov lr, rN` then
  `.2byte 0xf800`), as GBATEK describes, instead of a call through a
  `_call_via_rN` veneer.
- **Constants.** A constant that one `mov` can't hold is built in its register
  instead of loaded from the cartridge, whose 16-bit bus makes a literal-pool
  load slow: as a shifted byte plus 255 when that works, otherwise as a shifted
  byte plus its low byte (a `mov`, an `lsl` if needed, and an `add`).
  `gba_split_const` in `gcc/config/arm/arm.c` does this.

### The evidence

- **No interworking.** The Lost Age returns with `pop {pc}` 6,725 times, which
  interworking code can't do, and The Broken Seal never returns that way.
- **The tune as a whole**, measured on tla-en on 8 November 2026. Compiling the
  C matched at the time, 805 functions came out different from the ROM with the
  tune, against 4,265 with stock ARM7 tuning. The Broken Seal's C under the tune
  came out different in 3,314 functions of 7,715, so its compiler had none of
  it.
- **Store timing.** GBATEK's STR, 2N, on its own gives stores `2 2`. The `3 2`
  was read from the ROM: 568 functions both games share by name and size were
  compiled from The Broken Seal's C with The Lost Age's options and compared in
  shape with The Lost Age's ROM. `3 2` beats `2 2`, `2 1`, `3 1`, `3 3` and
  `4 2`, with 245 functions exact against 236, and against `2 2` it brings 53
  closer and 8 further.
- **Multiply timing.** Those shared functions have too few multiplies to tell
  timings apart, so `3 3` is our reading of GBATEK.
- **255 first.** Of the 13,828 constants the ROM builds in two steps, all 4,017
  where the two orders differ use 255 first.
- **Building each constant once.** The tune builds a constant at one moment, in
  the pass that splits constants after reload, and leaves a constant that first
  appears later to the literal pool, as stock GCC does. The ROM shows why at one
  place, and nowhere shows otherwise. `mnTextDrawPrefixedNumberAtOffset`, which
  draws the HP label, stores the label's second tile in both branches in
  Japanese, English and German. GCC's `reload_cse_move2add` turns the tile
  number into `r3 += 1` in one branch and `r3 -= 1` in the other, and after the
  second scheduling pass cross-jumping rewrites both as one load of the constant
  `0xf01e` and merges the branches. The ROM reads that constant from its pool 90
  bytes away, while the two constants before it in the same function are built.
  Of 35 other constants loaded after such a merge, every one existed before the
  split and is built, and no other plain number the tune builds is left in a
  pool within a load's reach. Built at one moment, that routine compiles from
  one source in all six editions of both games, and no other unit of either game
  changes (about 4,490 units an edition, at `-O2` and `-Os`). Building constants
  at two moments, as this compiler once did, was our own doing.

The tune as a whole is thin beside what GBATEK's timings would support, which
fits a weekend's change.
