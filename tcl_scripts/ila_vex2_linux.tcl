# Arms the stall watchdog ILA of vex2_linux_cd_wrapper (gen_ila.i_ila) and saves the capture.
# Trigger: a hart stalled (ila_trig, no commit/trap/wfi for WdCycles cycles). Stored samples: only the
# cycles with AXI or trap activity (ila_store, capture control); ila_cycle gives their time. Trigger
# position near the end of the 8192 samples: the capture shows the activity before the stall.
# The script waits for the trigger: start it, then boot Linux / run the workload.
# Usage: vivado -mode batch -source tcl_scripts/ila_vex2_linux.tcl -tclargs <ltx> <out prefix> [trap <cause>]
#        e.g. build/vex2_linux/bitstream/u55_vex2_linux.ltx build/vex2_linux/ila/stall
#        trap <cause>: trigger instead on an exception (not an interrupt) of that mcause on any hart
#        (3: ebreak of a kernel WARN/BUG, 2: illegal instruction, 12/13/15: page faults) and store every
#        cycle: the 8000 samples before the trigger are the commit trace (pc) of both harts with their bus
#        traffic (ila_vex2_linux_decode.py --commits)
#        -> <out prefix>.csv and <out prefix>.ila (open_hw_ila_data / display_hw_ila_data in the GUI)
# The JTAG cable is shared with OpenOCD (sw/vex2_linux/openocd): one of the two at a time.

if {$argc < 2} { error "usage: -tclargs <ltx> <out prefix> \[trap <cause>\]" }
set ltx [file normalize [lindex $argv 0]]
set out [file normalize [lindex $argv 1]]
set mode stall
if {$argc >= 4 && [lindex $argv 2] eq "trap"} {
    set mode trap
    set cause [lindex $argv 3]
}
file mkdir [file dirname $out]

open_hw_manager
connect_hw_server
open_hw_target
set dev [lindex [get_hw_devices -filter {PART =~ xcu55c*}] 0]
if {$dev eq ""} { set dev [lindex [get_hw_devices] 0] }
current_hw_device $dev
set_property PROBES.FILE      $ltx $dev
set_property FULL_PROBES.FILE $ltx $dev
refresh_hw_device -update_hw_probes true $dev

set ila [lindex [get_hw_ilas -of_objects $dev -filter {CELL_NAME =~ *gen_ila.i_ila*}] 0]
if {$ila eq ""} { error "no vex2_linux ILA, ILAs: [get_hw_ilas -of_objects $dev]" }
proc probe {ila name} {
    set p [get_hw_probes -of_objects $ila -filter "NAME =~ *$name"]
    if {[llength $p] != 1} { error "probe $name: <$p>, probes: [get_hw_probes -of_objects $ila]" }
    return $p
}

set_property CONTROL.DATA_DEPTH        8192       $ila
set_property CONTROL.TRIGGER_POSITION  8000       $ila
if {$mode eq "stall"} {
    set_property CONTROL.TRIGGER_CONDITION AND        $ila
    set_property CONTROL.CAPTURE_MODE      BASIC      $ila
    set_property CONTROL.CAPTURE_CONDITION AND        $ila
    set_property TRIGGER_COMPARE_VALUE eq1'b1 [probe $ila ila_trig]
    set_property CAPTURE_COMPARE_VALUE eq1'b1 [probe $ila ila_store]
} else {
    # ila_hart<h> (46 bits): pc[45:14] commit wfi trap tint cause[9:6] frozen busy reason[3:0]
    set c [string range [format %032b $cause] end-3 end]
    set v "eq46'b[string repeat X 32]XX10${c}XXXXXX"
    set_property CONTROL.TRIGGER_CONDITION OR         $ila
    set_property CONTROL.CAPTURE_MODE      ALWAYS     $ila
    set_property TRIGGER_COMPARE_VALUE $v [probe $ila ila_hart0]
    set_property TRIGGER_COMPARE_VALUE $v [probe $ila ila_hart1]
    puts "INFO: trigger on an exception with cause $cause ($v)"
}

run_hw_ila $ila
puts "INFO: ILA armed ($ila, $mode), waiting for the trigger..."
wait_on_hw_ila $ila
set data [upload_hw_ila_data $ila]
write_hw_ila_data -force -csv_file $out.csv $data
write_hw_ila_data -force $out.ila $data
puts "INFO: capture saved to $out.csv and $out.ila"
close_hw_target
