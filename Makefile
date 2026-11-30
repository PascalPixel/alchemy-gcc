# Alchemy's three admitted C generators. See README.md.
.DEFAULT_GOAL := all
ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
include $(ROOT)/config/host.mk
HEADERS := auto-host.h config.h hconfig.h tm_p.h options.h specs.h gencheck.h
CONFIG := $(addprefix build/gcc/,$(HEADERS)) build/gcc/tconfig.h build/gcc/tm.h build/libiberty/config.h
GENERATED := insn-attrtab.c insn-emit.c insn-extract.c insn-opinit.c insn-output.c insn-peep.c insn-recog.c insn-attr.h insn-codes.h insn-config.h insn-flags.h genrtl.c genrtl.h tree-check.h multilib.h
SHA256SUM := $(shell command -v sha256sum >/dev/null 2>&1 && echo sha256sum || echo shasum -a 256)
# The two GNU releases, vendored unpacked and unmodified from
# gcc-2.95.2.tar.gz (SHA-256 064e1cb06ea5d2f4a07ec46c1c64d771f74d04f404b6a6766bca2477f7d72482)
# and binutils-2.10.tar.gz (SHA-256 fd7d227c0dd15cf5448385e56b8ad8313cd491839834b57c0c086ac7b7819a15).
# Each pin is the SHA-256 of the sorted list of the tree's file sums, which
# tree_sha256 prints; source-check refuses a tree that differs from it.
GCC2952_SHA256 := 6d21215da27c37a7dc6940f0673bfa63563159ab22416ab9556a78f2266cca3c
BINUTILS210_SHA256 := 3974cbbb76b02730f9d7266b52915ccb94a6f5f2879305f9ba8c31301fc175f1
tree_sha256 = $$(cd $(ROOT)/$(1) && find . -type f ! -name .DS_Store | LC_ALL=C sort | xargs $(SHA256SUM) | $(SHA256SUM) | cut -c1-64)
# pret's agbcc, vendored unmodified from github.com/pret/agbcc at commit
# da598c1d918402c42c0c0d7128ba14567f3175e9. It builds in place, so its pin
# sums only the files git tracks under agbcc/, never what the build leaves.
AGBCC_SHA256 := f40f4b985d443e47cbc85ae399a3ec5464a460f00905557d5711264315a919f9
agbcc_sha256 = $$(cd $(ROOT) && git ls-files -z agbcc | LC_ALL=C xargs -0 $(SHA256SUM) | $(SHA256SUM) | cut -c1-64)
.PHONY: all clean gcc libiberty arm old-agbcc source-check generated-check toolchain install
all: gcc arm old-agbcc
arm:
	$(MAKE) -C arm
old-agbcc: source-check
	$(MAKE) -C agbcc/gcc old -j1 CC="$(CC) $(HOST_MODEL)"
# The repository's own Markdown is README.md and CONTRIBUTING.md alone; the .md
# files under gcc/, gcc-2.95.2/ and agbcc/ are GCC machine descriptions.
OWN_MARKDOWN = cd $(ROOT) && git ls-files '*.md' ':!gcc/' ':!gcc-2.95.2/' ':!agbcc/' ':!binutils-2.10/' | tr '\n' ' '
source-check:
	@test "$$($(OWN_MARKDOWN))" = 'CONTRIBUTING.md README.md ' || { printf 'the only Markdown here is README.md and CONTRIBUTING.md: %s\n' "$$($(OWN_MARKDOWN))"; exit 1; }
	@test "$(agbcc_sha256)" = '$(AGBCC_SHA256)' || { printf 'agbcc differs from pret/agbcc at da598c1\n'; exit 1; }
	@test "$(call tree_sha256,gcc-2.95.2)" = '$(GCC2952_SHA256)' || { printf 'gcc-2.95.2 differs from the GNU release\n'; exit 1; }
	@test "$(call tree_sha256,binutils-2.10)" = '$(BINUTILS210_SHA256)' || { printf 'binutils-2.10 differs from the GNU release\n'; exit 1; }
libiberty: $(CONFIG)
	$(MAKE) -C build/libiberty -f $(ROOT)/config/libiberty-build.mk
gcc: libiberty
	$(MAKE) -C build/gcc -f $(ROOT)/config/arm-build.mk
build/gcc/tconfig.h: config/arm/tconfig.h
	mkdir -p build/gcc
	cp $< $@
build/gcc/tm.h: config/arm/tm.h
	mkdir -p build/gcc
	cp $< $@
build/gcc/%: config/host/%
	mkdir -p build/gcc
	cp $< $@
build/libiberty/config.h: config/host/libiberty-config.h
	mkdir -p build/libiberty
	cp $< $@
# The tables the host generators write from arm.md, rtl.def and tree.def must
# be the same text on every host: a difference here is a host leaking into
# the compiler before it has compiled anything. They must also name no
# directory of the machine that built them.
generated-check: gcc
	@cd build/gcc && if grep -l -F -e '$(ROOT)' -e '"/' $(GENERATED); then printf 'generated tables name an absolute path\n'; exit 1; fi
	@cd build/gcc && $(SHA256SUM) -c $(ROOT)/config/generated.sha256 >/dev/null || { printf 'generated tables differ from config/generated.sha256\n'; exit 1; }
	@printf 'generated tables match config/generated.sha256\n'

# What Alchemy builds with, staged in build/alchemy-gcc and copied into an
# Alchemy checkout's tools/alchemy-gcc by `make install`, as pret's install.sh
# fills a decompilation's tools/agbcc: the three C generators, GAS 2.10 from
# the GNU release (it assembles their output), and the eight libgcc members the
# games link. ALCHEMY names the checkout; by default it sits beside this folder.
ALCHEMY ?= ../alchemy
STAGE := build/alchemy-gcc
TARGET_AR ?= arm-none-eabi-ar
install: toolchain
	@test -f '$(ALCHEMY)/rom.sha1' || { printf 'no Alchemy checkout at %s: clone it beside this folder, or name it with ALCHEMY=\n' '$(ALCHEMY)' >&2; exit 1; }
	rm -rf '$(ALCHEMY)/tools/alchemy-gcc'
	@mkdir -p '$(ALCHEMY)/tools'
	cp -R $(STAGE) '$(ALCHEMY)/tools/alchemy-gcc'
toolchain: all generated-check
	$(MAKE) -C arm probe
	@mkdir -p $(STAGE)
	cp build/gcc/xgcc build/gcc/cpp0 build/gcc/tradcpp0 build/gcc/cc1 $(STAGE)/
	cp arm/build/gcc/cc1 $(STAGE)/gcc2952_arm
	cp agbcc/gcc/old_agbcc $(STAGE)/old_agbcc
	$(MAKE) $(STAGE)/as
	$(MAKE) $(STAGE)/libgcc.a

# tc-arm.c's rotate_left shifts a 32-bit value by 32 when n is 0, which is
# undefined; Apple clang at -O2 then rejects every ARM immediate. Masking the
# count gives the rotation the macro means and changes no output. The fix is
# made to a copy, so binutils-2.10 stays as GNU released it.
# Git keeps no file times, so every file of the copy is given the release's
# date: with no file newer than another, make regenerates nothing.
# The arm-elf assembler builds no lexer, but its configure stops unless
# running lex leaves a lex.yy.c: `touch` is the stand-in its own Makefile uses.
GAS_CFLAGS := -O2 -std=gnu89 -D_POSIX_C_SOURCE=200809L -DNSIG=32 -Wno-implicit-int \
              -Wno-implicit-function-declaration -Wno-int-conversion -Wno-incompatible-pointer-types -fcommon
$(STAGE)/as: | source-check
	rm -rf build/binutils-2.10 build/gas
	@mkdir -p build
	cp -R binutils-2.10 build/
	find build/binutils-2.10 -exec touch -t 200006130000 {} +
	sed -i.orig 's/v >> (32 - n))/v >> ((32 - n) \& 31))/' build/binutils-2.10/gas/config/tc-arm.c
	grep -q 'v >> ((32 - n) & 31))' build/binutils-2.10/gas/config/tc-arm.c
	mkdir -p build/gas
	cd build/gas && LEX='touch lex.yy.c' CC='$(CC) $(HOST_MODEL)' CFLAGS='$(GAS_CFLAGS)' \
	    ../binutils-2.10/configure --target=arm-elf --build=i686-unknown-linux-gnu \
	    --host=i686-unknown-linux-gnu --disable-nls --disable-shared
	env -u MAKEFLAGS -u MFLAGS $(MAKE) -C build/gas MAKEINFO=true all-gas
	@mkdir -p $(@D)
	cp build/gas/gas/as-new $@

# libgcc: Thumb, no interworking, each member from the source and the
# -DL<member> switch GCC's own library rules (gcc/config/arm/t-arm-elf) give it.
LIBGCC_WORK := build/libgcc
LIBGCC_MEMBERS := _call_via_rX _addsub_df _si_to_df _df_to_si _pack_df _unpack_df _thenan_df _lshrdi3
LIBGCC_CFLAGS := -O2 -mthumb -mcpu=arm7tdmi -nostdinc -DCROSS_COMPILE -DIN_GCC -DIN_LIBGCC2 \
                 -D__GCC_FLOAT_NOT_NEEDED -Dinhibit_libc -fno-inline -isystem $(ROOT)/gcc/ginclude
LIBGCC_INCLUDES := -I$(ROOT)/gcc -I$(ROOT)/gcc/config -I$(ROOT)/include
LIBGCC_CC := $(ROOT)/$(STAGE)/xgcc -B$(ROOT)/$(STAGE)/ $(LIBGCC_CFLAGS)
LIBGCC_TOOLS := | $(STAGE)/xgcc $(STAGE)/as

$(STAGE)/libgcc.a: $(addprefix $(LIBGCC_WORK)/,$(addsuffix .o,$(LIBGCC_MEMBERS)))
	@mkdir -p $(@D)
	rm -f $@
	cd $(LIBGCC_WORK) && $(TARGET_AR) crsD $(ROOT)/$@ $(notdir $^)

$(LIBGCC_WORK)/_call_via_rX.o: gcc/config/arm/lib1funcs.asm $(LIBGCC_TOOLS)
	@mkdir -p $(@D)
	cp $< $(@D)/lib1funcs.asm
	cd $(@D) && $(LIBGCC_CC) $(LIBGCC_INCLUDES) -DL_call_via_rX -xassembler-with-cpp lib1funcs.asm -c -o $(@F)

$(LIBGCC_WORK)/dp-bit.c: gcc/config/fp-bit.c
	@mkdir -p $(@D)
	printf '#ifndef __ARMEB__\n#define FLOAT_BIT_ORDER_MISMATCH\n#define FLOAT_WORD_ORDER_MISMATCH\n#endif\n' > $@
	cat $< >> $@

LIBGCC_DPBIT := _addsub_df _si_to_df _df_to_si _pack_df _unpack_df _thenan_df
$(addprefix $(LIBGCC_WORK)/,$(addsuffix .o,$(LIBGCC_DPBIT))): $(LIBGCC_WORK)/%.o: $(LIBGCC_WORK)/dp-bit.c $(LIBGCC_TOOLS)
	cd $(@D) && $(LIBGCC_CC) $(LIBGCC_INCLUDES) -DFINE_GRAINED_LIBRARIES -DL$* $(ROOT)/$< -c -o $(@F)

$(LIBGCC_WORK)/_lshrdi3.o: gcc/libgcc2.c $(LIBGCC_TOOLS)
	@mkdir -p $(@D)
	cp config/arm/tconfig.h config/arm/tm.h $(@D)/
	cd $(@D) && $(LIBGCC_CC) -I. $(LIBGCC_INCLUDES) -DL_lshrdi3 $(ROOT)/$< -c -o $(@F)

clean:
	rm -rf build
	$(MAKE) -C arm clean
	$(MAKE) -C agbcc/gcc clean
