# Copyright 2024 Politecnico di Milano.
# Solderpad Hardware License, Version 0.51, see LICENSE for details.
#
# Alveo u55c projects
#   make snitch | cva | veer | mini | vex | vex2 | vex2_linux   create the Vivado project in build/<core> [FREQ_CORE= FREQ_CLUSTER= FREQ_PERIPH=<MHz>, default 50]
#               [TAG=<name>]  run folder build/<core>-<name> instead: several runs of a core side by side,
#               give the same CORE and TAG to bitgen / bitstream
#               [CPUS=<n>]    vex2_linux: harts of the complex (--cpu-count, default 2)
#   make bitgen [CORE=<core>] [TAG=<name>]  synthesis + implementation + bitstream (default: last created core)
#               [SYNTH_STRATEGY=<name>] [IMPL_STRATEGY=<name>]  Vivado strategies (default: Vivado defaults)
#               .bit, .ltx (debug probes) and .mcs/.prm (u55c flash) in build/<core>/bitstream
#   make bitstream [CORE=<core>] [TAG=<name>]  only the last step of bitgen, on an implemented project
#   make sim-snitch | sim-cva6 | sim-veer | sim-mini | sim-vex | sim-vex2 | sim-vex2_linux   xcelium simulation of a top (sim/<core>)
#
# Every run folder (build/<core>[-<tag>], build/sim-<core>) holds its generated sources:
#   bootrom/       bootrom_<core>.elf/.bin/.img/.dump/.sv (bootrom_u55)
#   veer_snapshot/ VeeR-EL2 configuration (VEER_CONFIG), veer runs
#   riscv_mini/    riscv-mini Tile.sv generated from chisel (sbt), mini runs
#   vexriscv/      VexRiscvU55.v generated from SpinalHDL (sbt), vex runs
#   vexiiriscv/    VexiiRiscvU55.v generated from SpinalHDL (sbt), vex2 runs
#   vexiiriscv_linux/ VexiiRiscvU55Linux.v generated from SpinalHDL (sbt), vex2_linux runs
# The Vivado IP cache (IP_CACHE, default build/ip_cache) is shared by all the projects, also the
# ones in another BUILD_DIR: the IPs whose configuration does not change (qdma, hbm, ...) are
# synthesized once. Delete it to force their regeneration

VIVADO      ?= vivado
PYTHON      ?= python3
JOBS        ?= 4
BUILD_DIR   ?= $(CURDIR)/build
IP_CACHE    ?= $(CURDIR)/build/ip_cache
# clocks in MHz: cores, cluster crossbars (and hbm channels), peripherals
FREQ_CORE    ?= 50
FREQ_CLUSTER ?= 50
FREQ_PERIPH  ?= 50
# Vivado run strategies for make bitgen, e.g. Flow_PerfOptimized_high / Performance_Explore
SYNTH_STRATEGY ?=
IMPL_STRATEGY  ?=

CORE        ?= $(shell cat $(BUILD_DIR)/.core 2>/dev/null)
# run folder of a project: build/<core>, or build/<core>-<TAG> with TAG=<name>
TAG         ?=
RUN_SFX      = $(if $(TAG),-$(TAG))
RUN_DIR      = $(BUILD_DIR)/$(CORE)$(RUN_SFX)

VIVADO_BATCH = $(VIVADO) -mode batch -nojournal -notrace

# VeeR-EL2 configuration, see hw/cores/veer/Cores-VeeR-EL2/configs/veer.config
VEER_ROOT     = $(CURDIR)/hw/cores/veer/Cores-VeeR-EL2
VEER_CONFIG   = -target=default -set=reset_vec=0x0 -set=nmi_vec=0x0 -set=iccm_enable=0 -set=icache_waypack=0 -set=dma_bus_tag=8 -fpga_optimize=1
MINI_ROOT     = $(CURDIR)/hw/cores/riscv-mini
MINI_SRCS     = $(wildcard $(MINI_ROOT)/src/main/scala/*/*.scala)
# VexRiscv: GenFullNoMmuMaxPerf configuration with AXI4 buses, see hw/cores/vex/GenVexRiscvU55.scala
VEX_ROOT      = $(CURDIR)/hw/cores/vex/VexRiscv
VEX_GEN       = $(CURDIR)/hw/cores/vex/GenVexRiscvU55.scala
VEX_SRCS      = $(VEX_GEN) $(shell find $(VEX_ROOT)/src/main/scala -name '*.scala' 2>/dev/null)
# VexiiRiscv: RV32IM with I$/D$ and AXI4 buses, see hw/cores/vex2/GenVexiiRiscvU55.scala
VEX2_ROOT     = $(CURDIR)/hw/cores/vex2/VexiiRiscv
VEX2_GEN      = $(CURDIR)/hw/cores/vex2/GenVexiiRiscvU55.scala
VEX2_SRCS     = $(VEX2_GEN) $(shell find $(VEX2_ROOT)/src/main/scala -name '*.scala' 2>/dev/null)
# VexiiRiscv options over the u55 configuration (ParamSimple), default: dual issue, 250 MHz
# (hw/cores/vex2/DSE.md). VEX2_ARGS= builds the single issue configuration of the .scala.
# The core is regenerated when they change (vexiiriscv/args of the run)
VEX2_ARGS    ?= --decoders 2 --lanes 2 --with-late-alu --regfile-async --allow-bypass-from 0 --dispatcher-at 2 --relaxed-branch
# VexiiRiscv Linux cluster: coherent RV32IMA harts with MMU, L2, CLINT and PLIC (TileLink), AXI4 to the
# HBM, see hw/cores/vex2/GenVexiiRiscvU55Linux.scala. Options: --cpu-count, --l2-bytes, --l2-ways, --with-jtag
# and --with-probes (debug module and hart status, required by vex2_linux_cd_wrapper), --debug-triggers and the
# VexiiRiscv ones (ParamSimple) over the .scala configuration. Regenerated when they change
VEX2_LINUX_GEN   = $(CURDIR)/hw/cores/vex2/GenVexiiRiscvU55Linux.scala
VEX2_LINUX_SRCS  = $(VEX2_LINUX_GEN) $(shell find $(VEX2_ROOT)/src/main/scala -name '*.scala' 2>/dev/null)
CPUS            ?= 2
VEX2_LINUX_ARGS ?= --cpu-count $(CPUS) --l2-bytes 65536 --l2-ways 4 --with-jtag --debug-triggers 2 --with-probes
BOOTROM_SRCS  = $(wildcard bootrom_u55/*.S bootrom_u55/*.lds bootrom_u55/src/*.c bootrom_u55/src/*.h) bootrom_u55/Makefile bootrom_u55/gen_rom.py

# per core: bootrom (bootrom_u55 CORE=) and generated sources of the run
BOOTROM_snitch = snitch
BOOTROM_cva6   = cva
BOOTROM_veer   = veer
BOOTROM_mini   = mini
BOOTROM_vex    = vex
# VexiiRiscv: same rv32im bootrom as VexRiscv
BOOTROM_vex2   = vex
BOOTROM_vex2_linux = vex2_linux
GEN_veer       = veer_snapshot/common_defines.vh
GEN_mini       = riscv_mini/Tile.sv
GEN_vex        = vexriscv/VexRiscvU55.v
GEN_vex2       = vexiiriscv/VexiiRiscvU55.v
GEN_vex2_linux = vexiiriscv_linux/VexiiRiscvU55Linux.v

.PHONY: all snitch cva veer mini vex vex2 vex2_linux bitgen bitstream sim-snitch sim-cva6 sim-veer sim-mini sim-vex sim-vex2 sim-vex2_linux clean FORCE
# the generated sources are built by pattern rules: never delete them as intermediate files
.SECONDARY:
FORCE:

all:
	@echo "usage: make snitch | cva | veer | mini | vex | vex2 | vex2_linux | bitgen | bitstream [CORE=snitch|cva6|veer|mini|vex|vex2|vex2_linux] | sim-snitch | sim-cva6 | sim-veer | sim-mini | sim-vex | sim-vex2 | sim-vex2_linux | clean"

# -----------------
# Vivado projects
# -----------------
snitch: project-snitch
cva:    project-cva6
veer:   project-veer
mini:   project-mini
vex:    project-vex
vex2:   project-vex2
vex2_linux: project-vex2_linux

.SECONDEXPANSION:
project-%: $$(BUILD_DIR)/$$*$$(RUN_SFX)/bootrom/bootrom_$$(BOOTROM_$$*).sv $$(addprefix $$(BUILD_DIR)/$$*$$(RUN_SFX)/,$$(GEN_$$*))
	$(PYTHON) -I tcl_scripts/filelists/gen_filelist.py $* --bootrom $< \
		--veer-snapshot $(BUILD_DIR)/$*$(RUN_SFX)/veer_snapshot --mini-rtl $(BUILD_DIR)/$*$(RUN_SFX)/riscv_mini/Tile.sv \
		--vex-rtl $(BUILD_DIR)/$*$(RUN_SFX)/vexriscv/VexRiscvU55.v --vex2-rtl $(BUILD_DIR)/$*$(RUN_SFX)/vexiiriscv/VexiiRiscvU55.v \
		--vex2-linux-rtl $(BUILD_DIR)/$*$(RUN_SFX)/vexiiriscv_linux/VexiiRiscvU55Linux.v > $(BUILD_DIR)/$*$(RUN_SFX)/$*.f
	cd $(BUILD_DIR)/$*$(RUN_SFX) && $(VIVADO_BATCH) -log create_project.log \
		-source $(CURDIR)/tcl_scripts/create_project.tcl -tclargs $* $(BUILD_DIR)/$*$(RUN_SFX) $(BUILD_DIR)/$*$(RUN_SFX)/$*.f $(FREQ_CORE) $(FREQ_CLUSTER) $(FREQ_PERIPH) $(IP_CACHE)
	echo $* > $(BUILD_DIR)/.core

bitgen:
	@test -n "$(CORE)" || (echo "no project: run make snitch | cva | veer | mini | vex | vex2 | vex2_linux first" && exit 1)
	@test -f $(RUN_DIR)/u55_$(CORE).xpr || (echo "missing $(RUN_DIR)/u55_$(CORE).xpr, run make first" && exit 1)
	cd $(RUN_DIR) && $(VIVADO_BATCH) -log run_impl.log \
		-source $(CURDIR)/tcl_scripts/run_impl.tcl -tclargs $(RUN_DIR)/u55_$(CORE).xpr $(JOBS) "$(SYNTH_STRATEGY)" "$(IMPL_STRATEGY)"

bitstream:
	@test -n "$(CORE)" || (echo "no project: run make snitch | cva | veer | mini | vex | vex2 | vex2_linux first" && exit 1)
	@ls $(RUN_DIR)/u55_$(CORE).runs/impl_1/*.bit >/dev/null 2>&1 || (echo "no bitstream in $(RUN_DIR), run make bitgen first" && exit 1)
	cd $(RUN_DIR) && $(VIVADO_BATCH) -log export_bitstream.log \
		-source $(CURDIR)/tcl_scripts/export_bitstream.tcl -tclargs $(RUN_DIR)/u55_$(CORE).runs/impl_1 $(RUN_DIR)/bitstream u55_$(CORE)

# -----------------
# Generated sources of a run: build/<run>/...
# -----------------
# bootrom_u55, one rule per bootrom core
define BOOTROM_RULE
$$(BUILD_DIR)/%/bootrom/bootrom_$(1).sv: $$(BOOTROM_SRCS)
	$$(MAKE) -C bootrom_u55 CORE=$(1) BUILD_DIR=$$(dir $$@) all
endef
$(foreach c,snitch cva veer mini vex vex2_linux,$(eval $(call BOOTROM_RULE,$(c))))

# VeeR-EL2 snapshot (VEER_CONFIG is in this Makefile)
$(BUILD_DIR)/%/veer_snapshot/common_defines.vh: Makefile
	rm -rf $(dir $@) && mkdir -p $(dir $@)
	cd $(VEER_ROOT) && RV_ROOT=$(VEER_ROOT) BUILD_PATH=$(dir $@) perl configs/veer.config $(VEER_CONFIG) > $(dir $@)/veer.config.log

# riscv-mini: chisel -> systemverilog with sbt (hw/cores/riscv-mini/Makefile), sbt caches stay in the submodule.
# Runs in parallel share the sbt project of the submodule: serialize them with a lock in its
# (git ignored) target directory
MINI_SBT_LOCK = $(MINI_ROOT)/target/.sbt.lock
$(BUILD_DIR)/%/riscv_mini/Tile.sv: $(MINI_SRCS)
	mkdir -p $(dir $@) $(dir $(MINI_SBT_LOCK))
	flock $(MINI_SBT_LOCK) $(MAKE) -C $(MINI_ROOT) compile gen_dir=$(dir $@) > $(dir $@)/sbt.log 2>&1 || (tail -20 $(dir $@)/sbt.log; exit 1)

# VexRiscv: SpinalHDL -> verilog with sbt, the generator (VEX_GEN) is compiled with the
# VexRiscv sources without copying it in the submodule (a single file: sbt source directories are
# recursive and hw/cores/vex holds the submodule). Serialized like riscv-mini
VEX_SBT_LOCK = $(VEX_ROOT)/target/.sbt.lock
$(BUILD_DIR)/%/vexriscv/VexRiscvU55.v: $(VEX_SRCS)
	mkdir -p $(dir $@) $(dir $(VEX_SBT_LOCK))
	cd $(VEX_ROOT) && flock $(VEX_SBT_LOCK) sbt -batch 'set Compile / unmanagedSources += file("$(VEX_GEN)")' \
		"runMain vexriscv.u55.GenVexRiscvU55 $(dir $@)" > $(dir $@)/sbt.log 2>&1 || (tail -20 $(dir $@)/sbt.log; exit 1)

# VexiiRiscv: same flow as VexRiscv. Its build compiles SpinalHDL from the ext/SpinalHDL submodule
# of VexiiRiscv (git submodule update --init ext/SpinalHDL ext/rvls in hw/cores/vex2/VexiiRiscv).
# tester/TestbenchServer.scala (simulation server, unused here) needs JDK 16+: not compiled
VEX2_SBT_LOCK = $(VEX2_ROOT)/target/.sbt.lock
$(BUILD_DIR)/%/vexiiriscv/args: FORCE
	@mkdir -p $(dir $@)
	@echo '$(VEX2_ARGS)' | cmp -s - $@ || echo '$(VEX2_ARGS)' > $@
$(BUILD_DIR)/%/vexiiriscv/VexiiRiscvU55.v: $(VEX2_SRCS) $(BUILD_DIR)/%/vexiiriscv/args
	mkdir -p $(dir $@) $(dir $(VEX2_SBT_LOCK))
	cd $(VEX2_ROOT) && flock $(VEX2_SBT_LOCK) sbt -batch 'set Compile / unmanagedSources += file("$(VEX2_GEN)")' \
		'set Compile / unmanagedSources / excludeFilter := HiddenFileFilter || "TestbenchServer.scala"' \
		"runMain vexiiriscv.u55.GenVexiiRiscvU55 $(dir $@) $(VEX2_ARGS)" > $(dir $@)/sbt.log 2>&1 || (tail -20 $(dir $@)/sbt.log; exit 1)

# VexiiRiscv Linux cluster: same flow, VEX2_LINUX_GEN and VEX2_LINUX_ARGS
$(BUILD_DIR)/%/vexiiriscv_linux/args: FORCE
	@mkdir -p $(dir $@)
	@echo '$(VEX2_LINUX_ARGS)' | cmp -s - $@ || echo '$(VEX2_LINUX_ARGS)' > $@
$(BUILD_DIR)/%/vexiiriscv_linux/VexiiRiscvU55Linux.v: $(VEX2_LINUX_SRCS) $(BUILD_DIR)/%/vexiiriscv_linux/args
	mkdir -p $(dir $@) $(dir $(VEX2_SBT_LOCK))
	cd $(VEX2_ROOT) && flock $(VEX2_SBT_LOCK) sbt -batch 'set Compile / unmanagedSources += file("$(VEX2_LINUX_GEN)")' \
		'set Compile / unmanagedSources / excludeFilter := HiddenFileFilter || "TestbenchServer.scala"' \
		"runMain vexiiriscv.u55.GenVexiiRiscvU55Linux $(dir $@) $(VEX2_LINUX_ARGS)" > $(dir $@)/sbt.log 2>&1 || (tail -20 $(dir $@)/sbt.log; exit 1)

# -----------------
# Simulations
# -----------------
sim-snitch: $(BUILD_DIR)/sim-snitch/bootrom/bootrom_snitch.sv
	$(MAKE) -C sim/snitch BUILD_DIR=$(BUILD_DIR)/sim-snitch BOOTROM=$<

sim-cva6: $(BUILD_DIR)/sim-cva6/bootrom/bootrom_cva.sv
	$(MAKE) -C sim/cva6 BUILD_DIR=$(BUILD_DIR)/sim-cva6 BOOTROM=$<

sim-veer: $(BUILD_DIR)/sim-veer/bootrom/bootrom_veer.sv $(BUILD_DIR)/sim-veer/veer_snapshot/common_defines.vh
	$(MAKE) -C sim/veer BUILD_DIR=$(BUILD_DIR)/sim-veer BOOTROM=$< VEER_SNAPSHOT=$(BUILD_DIR)/sim-veer/veer_snapshot

sim-mini: $(BUILD_DIR)/sim-mini/bootrom/bootrom_mini.sv $(BUILD_DIR)/sim-mini/riscv_mini/Tile.sv
	$(MAKE) -C sim/mini BUILD_DIR=$(BUILD_DIR)/sim-mini BOOTROM=$< MINI_RTL=$(BUILD_DIR)/sim-mini/riscv_mini/Tile.sv

sim-vex: $(BUILD_DIR)/sim-vex/bootrom/bootrom_vex.sv $(BUILD_DIR)/sim-vex/vexriscv/VexRiscvU55.v
	$(MAKE) -C sim/vex BUILD_DIR=$(BUILD_DIR)/sim-vex BOOTROM=$< VEX_RTL=$(BUILD_DIR)/sim-vex/vexriscv/VexRiscvU55.v

sim-vex2: $(BUILD_DIR)/sim-vex2/bootrom/bootrom_vex.sv $(BUILD_DIR)/sim-vex2/vexiiriscv/VexiiRiscvU55.v
	$(MAKE) -C sim/vex2 BUILD_DIR=$(BUILD_DIR)/sim-vex2 BOOTROM=$< VEX2_RTL=$(BUILD_DIR)/sim-vex2/vexiiriscv/VexiiRiscvU55.v

sim-vex2_linux: $(BUILD_DIR)/sim-vex2_linux/bootrom/bootrom_vex2_linux.sv $(BUILD_DIR)/sim-vex2_linux/vexiiriscv_linux/VexiiRiscvU55Linux.v
	$(MAKE) -C sim/vex2_linux BUILD_DIR=$(BUILD_DIR)/sim-vex2_linux BOOTROM=$< VEX2_LINUX_RTL=$(BUILD_DIR)/sim-vex2_linux/vexiiriscv_linux/VexiiRiscvU55Linux.v

clean:
	rm -rf $(BUILD_DIR)
