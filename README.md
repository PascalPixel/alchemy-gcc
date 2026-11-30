# 🌋 Alchemy GCC

The compilers that build [Alchemy](https://github.com/PascalPixel/alchemy), the
reconstructed source of the Golden Sun games for the Game Boy Advance.

| Compiler    | Source                                                                                                                        | Builds                         |
| ----------- | ----------------------------------------------------------------------------------------------------------------------------- | ------------------------------ |
| Alchemy GCC | The GCC 2.96 snapshot of 2000-07-31, with host fixes and `-mtune=gba`, a Game Boy Advance tune from GBATEK's ARM7TDMI timings | Both games' Thumb C and libgcc |
| GCC 2.95.2  | The GNU release, unmodified in `gcc-2.95.2/`                                                                                  | Both games' ARM C              |
| old_agbcc   | [pret/agbcc](https://github.com/pret/agbcc) at commit `da598c1`, vendored unmodified in `agbcc/`                              | The sound and save code        |

`binutils-2.10/` holds GNU's binutils 2.10 release, unmodified, from which its
assembler is built. These are reconstruction choices, not Camelot's or
Nintendo's own tools: matching shows that they produce the games' code, not that
they are the exact compilers Camelot ran.

## Build

Clone this repository beside Alchemy and install the compilers into it, as pret
installs agbcc:

```sh
git clone https://github.com/PascalPixel/alchemy
git clone https://github.com/PascalPixel/alchemy-gcc
make -C alchemy-gcc install
```

`make install` builds the three compilers, the assembler and the eight libgcc
members the games link, checks them, and copies them into
`../alchemy/tools/alchemy-gcc/`; name another checkout with
`ALCHEMY=/path/to/alchemy`. `make` alone builds without installing. It needs a C
compiler, Make, patch and `arm-none-eabi-ar`, and no network.

## Credits

- The GNU Project: the GCC snapshot of 2000-07-31, GCC 2.95.2 and binutils 2.10.
- [pret](https://github.com/pret/agbcc): agbcc at commit `da598c1`, vendored
  unmodified.
- [GBATEK](https://problemkaputt.de/gbatek.htm) by Martin Korth: the ARM7TDMI
  timings `-mtune=gba` is written from.
- Compiler identification: Coaltergeist, Karathan and Tarpman, whose earlier
  public work identified the snapshot and the flag `-fcall-used-r4`.

Alchemy's
[acknowledgements](https://github.com/PascalPixel/alchemy#acknowledgements) have
the rest.

## Licence

Preserve the upstream COPYING and COPYING.LIB notices and provide the
corresponding source when distributing compiler binaries. No game data belongs
in this repository.
