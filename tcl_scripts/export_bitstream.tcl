# Copyright 2026 Politecnico di Milano.
# Solderpad Hardware License, Version 0.51, see LICENSE for details.
#
# Description: collects the bitstream of an implemented project in <out_dir>: <name>.bit, the debug probes
#              <name>.ltx (if the design has debug cores) and the flash image <name>.mcs / <name>.prm for
#              the u55c configuration memory (mt25qu01g, 128 MiB, SPI x1, user image at 0x01002000, as
#              tcl_scripts/build_mcs.tcl programs it). Last step of run_impl.tcl (make bitgen).
# Usage: vivado -mode batch -source tcl_scripts/export_bitstream.tcl -tclargs <impl_run_dir> <out_dir> <name>
#        (make bitstream [CORE=<core>]) or, sourced, export_bitstream <impl_run_dir> <out_dir> <name>
# Author: Andrea Motta

proc export_bitstream {impl_dir out_dir name} {
    set bit [glob -nocomplain $impl_dir/*.bit]
    if {[llength $bit] != 1} {
        error "expected one bitstream in $impl_dir, found [llength $bit]"
    }
    set bit [lindex $bit 0]
    file mkdir $out_dir
    file copy -force $bit $out_dir/$name.bit
    # debug probes: the .ltx named after the top, as the bitstream (debug_nets.ltx is the same file)
    set ltx [file rootname $bit].ltx
    if {[file exists $ltx]} {
        file copy -force $ltx $out_dir/$name.ltx
    } else {
        puts "INFO: no debug probes file ($ltx)"
    }
    write_cfgmem -force -format mcs -size 128 -interface spix1 \
        -loadbit "up 0x01002000 $out_dir/$name.bit" -file $out_dir/$name.mcs
    puts "INFO: bitstream, debug probes and flash image in $out_dir"
}

# run as a script (-tclargs), not when run_impl.tcl sources it for the proc only
if {![info exists export_bitstream_proc_only]} {
    if {[llength $argv] != 3} {
        error "usage: -tclargs <impl_run_dir> <out_dir> <name>"
    }
    export_bitstream {*}$argv
}
