
################################################################
# This is a generated script based on design: hbm_interface
#
# Though there are limitations about the generated script,
# the main purpose of this utility is to make learning
# IP Integrator Tcl commands easier.
################################################################

namespace eval _tcl {
proc get_script_folder {} {
   set script_path [file normalize [info script]]
   set script_folder [file dirname $script_path]
   return $script_folder
}
}
variable script_folder
set script_folder [_tcl::get_script_folder]

################################################################
# Check if script is running in correct Vivado version.
################################################################
set scripts_vivado_version 2024.2
set current_vivado_version [version -short]

if { [string first $scripts_vivado_version $current_vivado_version] == -1 } {
   puts ""
   if { [string compare $scripts_vivado_version $current_vivado_version] > 0 } {
      catch {common::send_gid_msg -ssname BD::TCL -id 2042 -severity "ERROR" " This script was generated using Vivado <$scripts_vivado_version> and is being run in <$current_vivado_version> of Vivado. Sourcing the script failed since it was created with a future version of Vivado."}

   } else {
     catch {common::send_gid_msg -ssname BD::TCL -id 2041 -severity "ERROR" "This script was generated using Vivado <$scripts_vivado_version> and is being run in <$current_vivado_version> of Vivado. Please run the script in Vivado <$scripts_vivado_version> then open the design in Vivado <$current_vivado_version>. Upgrade the design by running \"Tools => Report => Report IP Status...\", then run write_bd_tcl to create an updated script."}

   }

   return 1
}

################################################################
# START
################################################################

# To test this script, run the following commands from Vivado Tcl console:
# source hbm_interface_script.tcl


# The design that will be created by this Tcl script contains the following 
# module references:
# axi4_boot_check

# Please add the sources of those modules before sourcing this Tcl script.

# If there is no project opened, this script will create a
# project, but make sure you do not have an existing project
# <./myproj/project_1.xpr> in the current working folder.

set list_projs [get_projects -quiet]
if { $list_projs eq "" } {
   create_project project_1 myproj -part xcu55c-fsvh2892-2L-e
   set_property BOARD_PART xilinx.com:au55c:part0:1.0 [current_project]
}


# CHANGE DESIGN NAME HERE
variable design_name
set design_name hbm_interface

# If you do not already have an existing IP Integrator design open,
# you can create a design using the following command:
#    create_bd_design $design_name

# Creating design if needed
set errMsg ""
set nRet 0

set cur_design [current_bd_design -quiet]
set list_cells [get_bd_cells -quiet]

if { ${design_name} eq "" } {
   # USE CASES:
   #    1) Design_name not set

   set errMsg "Please set the variable <design_name> to a non-empty value."
   set nRet 1

} elseif { ${cur_design} ne "" && ${list_cells} eq "" } {
   # USE CASES:
   #    2): Current design opened AND is empty AND names same.
   #    3): Current design opened AND is empty AND names diff; design_name NOT in project.
   #    4): Current design opened AND is empty AND names diff; design_name exists in project.

   if { $cur_design ne $design_name } {
      common::send_gid_msg -ssname BD::TCL -id 2001 -severity "INFO" "Changing value of <design_name> from <$design_name> to <$cur_design> since current design is empty."
      set design_name [get_property NAME $cur_design]
   }
   common::send_gid_msg -ssname BD::TCL -id 2002 -severity "INFO" "Constructing design in IPI design <$cur_design>..."

} elseif { ${cur_design} ne "" && $list_cells ne "" && $cur_design eq $design_name } {
   # USE CASES:
   #    5) Current design opened AND has components AND same names.

   set errMsg "Design <$design_name> already exists in your project, please set the variable <design_name> to another value."
   set nRet 1
} elseif { [get_files -quiet ${design_name}.bd] ne "" } {
   # USE CASES: 
   #    6) Current opened design, has components, but diff names, design_name exists in project.
   #    7) No opened design, design_name exists in project.

   set errMsg "Design <$design_name> already exists in your project, please set the variable <design_name> to another value."
   set nRet 2

} else {
   # USE CASES:
   #    8) No opened design, design_name not in project.
   #    9) Current opened design, has components, but diff names, design_name not in project.

   common::send_gid_msg -ssname BD::TCL -id 2003 -severity "INFO" "Currently there is no design <$design_name> in project, so creating one..."

   create_bd_design $design_name

   common::send_gid_msg -ssname BD::TCL -id 2004 -severity "INFO" "Making design <$design_name> as current_bd_design."
   current_bd_design $design_name

}

common::send_gid_msg -ssname BD::TCL -id 2005 -severity "INFO" "Currently the variable <design_name> is equal to \"$design_name\"."

if { $nRet != 0 } {
   catch {common::send_gid_msg -ssname BD::TCL -id 2006 -severity "ERROR" $errMsg}
   return $nRet
}

set bCheckIPsPassed 1
##################################################################
# CHECK IPs
##################################################################
set bCheckIPs 1
if { $bCheckIPs == 1 } {
   set list_check_ips "\ 
xilinx.com:ip:hbm:1.0\
xilinx.com:ip:smartconnect:1.0\
xilinx.com:ip:system_ila:1.1\
xilinx.com:ip:clk_wiz:6.0\
xilinx.com:ip:proc_sys_reset:5.0\
xilinx.com:ip:qdma:5.0\
xilinx.com:ip:xlconstant:1.1\
xilinx.com:ip:axi_bram_ctrl:4.1\
xilinx.com:ip:blk_mem_gen:8.4\
"

   set list_ips_missing ""
   common::send_gid_msg -ssname BD::TCL -id 2011 -severity "INFO" "Checking if the following IPs exist in the project's IP catalog: $list_check_ips ."

   foreach ip_vlnv $list_check_ips {
      set ip_obj [get_ipdefs -all $ip_vlnv]
      if { $ip_obj eq "" } {
         lappend list_ips_missing $ip_vlnv
      }
   }

   if { $list_ips_missing ne "" } {
      catch {common::send_gid_msg -ssname BD::TCL -id 2012 -severity "ERROR" "The following IPs are not found in the IP Catalog:\n  $list_ips_missing\n\nResolution: Please add the repository containing the IP(s) to the project." }
      set bCheckIPsPassed 0
   }

}

##################################################################
# CHECK Modules
##################################################################
set bCheckModules 1
if { $bCheckModules == 1 } {
   set list_check_mods "\ 
axi4_boot_check\
"

   set list_mods_missing ""
   common::send_gid_msg -ssname BD::TCL -id 2020 -severity "INFO" "Checking if the following modules exist in the project's sources: $list_check_mods ."

   foreach mod_vlnv $list_check_mods {
      if { [can_resolve_reference $mod_vlnv] == 0 } {
         lappend list_mods_missing $mod_vlnv
      }
   }

   if { $list_mods_missing ne "" } {
      catch {common::send_gid_msg -ssname BD::TCL -id 2021 -severity "ERROR" "The following module(s) are not found in the project: $list_mods_missing" }
      common::send_gid_msg -ssname BD::TCL -id 2022 -severity "INFO" "Please add source files for the missing module(s) above."
      set bCheckIPsPassed 0
   }
}

if { $bCheckIPsPassed != 1 } {
  common::send_gid_msg -ssname BD::TCL -id 2023 -severity "WARNING" "Will not continue with creation of design due to the error(s) above."
  return 3
}

##################################################################
# DESIGN PROCs
##################################################################



# Procedure to create entire design; Provide argument to make
# procedure reusable. If parentCell is "", will use root.
proc create_root_design { parentCell } {

  variable script_folder
  variable design_name

  if { $parentCell eq "" } {
     set parentCell [get_bd_cells /]
  }

  # Get object for parentCell
  set parentObj [get_bd_cells $parentCell]
  if { $parentObj == "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2090 -severity "ERROR" "Unable to find parent cell <$parentCell>!"}
     return
  }

  # Make sure parentObj is hier blk
  set parentType [get_property TYPE $parentObj]
  if { $parentType ne "hier" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2091 -severity "ERROR" "Parent <$parentObj> has TYPE = <$parentType>. Expected to be <hier>."}
     return
  }

  # Save current instance; Restore later
  set oldCurInst [current_bd_instance .]

  # Set parent object as current
  current_bd_instance $parentObj


  # Create interface ports
  # S*_AXI_0 masters (cluster mem ports) issue bursts with several AXI IDs
  # outstanding: declare them as multi-thread burst masters (max 16 threads,
  # 256 beats) so the SmartConnect transaction regulator does not treat them
  # as single-thread single-beat (MAX_BURST_LENGTH/NUM_*_THREADS were {1}).
  set S00_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S00_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S00_AXI_0

  set S01_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S01_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S01_AXI_0

  set S02_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S02_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S02_AXI_0

  set S03_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S03_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S03_AXI_0

  set S04_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S04_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S04_AXI_0

  set S05_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S05_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S05_AXI_0

  set S06_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S06_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S06_AXI_0

  set S07_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S07_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S07_AXI_0

  set S08_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S08_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S08_AXI_0

  set S09_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S09_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S09_AXI_0

  set S10_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S10_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S10_AXI_0

  set S11_AXI_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S11_AXI_0 ]
  set_property -dict [ list \
   CONFIG.ADDR_WIDTH {34} \
   CONFIG.ARUSER_WIDTH {0} \
   CONFIG.AWUSER_WIDTH {0} \
   CONFIG.BUSER_WIDTH {0} \
   CONFIG.DATA_WIDTH {64} \
   CONFIG.FREQ_HZ {50000000} \
   CONFIG.HAS_BRESP {1} \
   CONFIG.HAS_BURST {1} \
   CONFIG.HAS_CACHE {1} \
   CONFIG.HAS_LOCK {1} \
   CONFIG.HAS_PROT {1} \
   CONFIG.HAS_QOS {1} \
   CONFIG.HAS_REGION {1} \
   CONFIG.HAS_RRESP {1} \
   CONFIG.HAS_WSTRB {1} \
   CONFIG.ID_WIDTH {12} \
   CONFIG.MAX_BURST_LENGTH {256} \
   CONFIG.NUM_READ_OUTSTANDING {16} \
   CONFIG.NUM_READ_THREADS {16} \
   CONFIG.NUM_WRITE_OUTSTANDING {16} \
   CONFIG.NUM_WRITE_THREADS {16} \
   CONFIG.PROTOCOL {AXI4} \
   CONFIG.READ_WRITE_MODE {READ_WRITE} \
   CONFIG.RUSER_BITS_PER_BYTE {0} \
   CONFIG.RUSER_WIDTH {0} \
   CONFIG.SUPPORTS_NARROW_BURST {1} \
   CONFIG.WUSER_BITS_PER_BYTE {0} \
   CONFIG.WUSER_WIDTH {0} \
   ] $S11_AXI_0

  set pcie_mgt_0 [ create_bd_intf_port -mode Master -vlnv xilinx.com:interface:pcie_7x_mgt_rtl:1.0 pcie_mgt_0 ]


  # Create ports
  set HBM_REF_CLK_0_0 [ create_bd_port -dir I -type clk HBM_REF_CLK_0_0 ]
  # one clock per channel, driven by the crossbar of the cluster connected to the channel
  for {set c 0} {$c < 12} {incr c} {
    set ch [format "S%02d" $c]
    set axi_clk_cluster [ create_bd_port -dir I -type clk -freq_hz 50000000 axi_clk_cluster_$ch ]
    set_property -dict [ list \
     CONFIG.ASSOCIATED_BUSIF ${ch}_AXI_0 \
   ] $axi_clk_cluster
  }
  set master_areset_o_0 [ create_bd_port -dir O master_areset_o_0 ]
  set sys_clk_0 [ create_bd_port -dir I -type clk sys_clk_0 ]
  set_property -dict [ list \
   CONFIG.ASSOCIATED_RESET {sys_rst_n_0} \
 ] $sys_clk_0
  set sys_clk_gt_0 [ create_bd_port -dir I -type clk sys_clk_gt_0 ]
  set usr_irq_req_0 [ create_bd_port -dir I -from 0 -to 0 usr_irq_req_0 ]
  set sys_rst_n_0 [ create_bd_port -dir I -type rst sys_rst_n_0 ]
  set_property -dict [ list \
   CONFIG.POLARITY {ACTIVE_LOW} \
 ] $sys_rst_n_0

  # Create instance: hbm_0, and set properties
  set hbm_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:hbm:1.0 hbm_0 ]
  set_property -dict [list \
    CONFIG.USER_APB_EN {false} \
    CONFIG.USER_AXI_CLK_FREQ {250} \
    CONFIG.USER_AXI_INPUT_CLK_FREQ {250} \
    CONFIG.USER_AXI_INPUT_CLK_NS {4.000} \
    CONFIG.USER_AXI_INPUT_CLK_PS {4000} \
    CONFIG.USER_AXI_INPUT_CLK_XDC {4.000} \
    CONFIG.USER_CLK_SEL_LIST0 {AXI_15_ACLK} \
    CONFIG.USER_CLK_SEL_LIST1 {AXI_16_ACLK} \
    CONFIG.USER_HBM_CP_1 {6} \
    CONFIG.USER_HBM_DENSITY {16GB} \
    CONFIG.USER_HBM_FBDIV_1 {36} \
    CONFIG.USER_HBM_HEX_CP_RES_1 {0x0000A600} \
    CONFIG.USER_HBM_HEX_FBDIV_CLKOUTDIV_1 {0x00000902} \
    CONFIG.USER_HBM_HEX_LOCK_FB_REF_DLY_1 {0x00001f1f} \
    CONFIG.USER_HBM_LOCK_FB_DLY_1 {31} \
    CONFIG.USER_HBM_LOCK_REF_DLY_1 {31} \
    CONFIG.USER_HBM_RES_1 {10} \
    CONFIG.USER_HBM_STACK {2} \
    CONFIG.USER_MC0_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC0_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC0_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC0_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC10_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC10_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC10_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC10_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC11_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC11_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC11_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC11_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC12_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC12_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC12_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC12_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC13_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC13_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC13_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC13_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC14_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC14_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC14_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC14_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC15_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC15_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC15_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC15_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC1_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC1_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC1_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC1_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC2_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC2_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC2_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC2_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC3_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC3_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC3_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC3_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC4_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC4_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC4_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC4_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC5_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC5_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC5_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC5_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC6_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC6_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC6_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC6_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC7_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC7_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC7_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC7_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC8_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC8_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC8_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC8_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC9_Q_AGE_LIMIT {0x7F} \
    CONFIG.USER_MC9_REORDER_QUEUE_EN {true} \
    CONFIG.USER_MC9_TEMP_CTRL_SELF_REF_INTVL {false} \
    CONFIG.USER_MC9_TRAFFIC_OPTION {Random} \
    CONFIG.USER_MC_ENABLE_01 {TRUE} \
    CONFIG.USER_MC_ENABLE_02 {TRUE} \
    CONFIG.USER_MC_ENABLE_03 {TRUE} \
    CONFIG.USER_MC_ENABLE_04 {TRUE} \
    CONFIG.USER_MC_ENABLE_05 {TRUE} \
    CONFIG.USER_MC_ENABLE_06 {TRUE} \
    CONFIG.USER_MC_ENABLE_07 {TRUE} \
    CONFIG.USER_MC_ENABLE_08 {TRUE} \
    CONFIG.USER_MC_ENABLE_09 {TRUE} \
    CONFIG.USER_MC_ENABLE_10 {TRUE} \
    CONFIG.USER_MC_ENABLE_11 {TRUE} \
    CONFIG.USER_MC_ENABLE_12 {TRUE} \
    CONFIG.USER_MC_ENABLE_13 {TRUE} \
    CONFIG.USER_MC_ENABLE_14 {TRUE} \
    CONFIG.USER_MC_ENABLE_15 {TRUE} \
    CONFIG.USER_MC_ENABLE_APB_01 {TRUE} \
    CONFIG.USER_PHY_ENABLE_08 {TRUE} \
    CONFIG.USER_PHY_ENABLE_09 {TRUE} \
    CONFIG.USER_PHY_ENABLE_10 {TRUE} \
    CONFIG.USER_PHY_ENABLE_11 {TRUE} \
    CONFIG.USER_PHY_ENABLE_12 {TRUE} \
    CONFIG.USER_PHY_ENABLE_13 {TRUE} \
    CONFIG.USER_PHY_ENABLE_14 {TRUE} \
    CONFIG.USER_PHY_ENABLE_15 {TRUE} \
    CONFIG.USER_SAXI_00 {false} \
    CONFIG.USER_SAXI_01 {false} \
    CONFIG.USER_SAXI_02 {false} \
    CONFIG.USER_SAXI_03 {false} \
    CONFIG.USER_SAXI_04 {false} \
    CONFIG.USER_SAXI_05 {false} \
    CONFIG.USER_SAXI_06 {false} \
    CONFIG.USER_SAXI_07 {false} \
    CONFIG.USER_SAXI_08 {false} \
    CONFIG.USER_SAXI_09 {false} \
    CONFIG.USER_SAXI_10 {false} \
    CONFIG.USER_SAXI_11 {false} \
    CONFIG.USER_SAXI_12 {false} \
    CONFIG.USER_SAXI_13 {false} \
    CONFIG.USER_SAXI_14 {false} \
    CONFIG.USER_SAXI_15 {true} \
    CONFIG.USER_SAXI_16 {true} \
    CONFIG.USER_SAXI_17 {false} \
    CONFIG.USER_SAXI_18 {false} \
    CONFIG.USER_SAXI_19 {false} \
    CONFIG.USER_SAXI_20 {false} \
    CONFIG.USER_SAXI_21 {false} \
    CONFIG.USER_SAXI_22 {false} \
    CONFIG.USER_SAXI_23 {false} \
    CONFIG.USER_SAXI_24 {false} \
    CONFIG.USER_SAXI_25 {false} \
    CONFIG.USER_SAXI_26 {false} \
    CONFIG.USER_SAXI_27 {false} \
    CONFIG.USER_SAXI_28 {false} \
    CONFIG.USER_SAXI_29 {false} \
    CONFIG.USER_SAXI_30 {false} \
    CONFIG.USER_SAXI_31 {false} \
    CONFIG.USER_SWITCH_ENABLE_00 {TRUE} \
    CONFIG.USER_SWITCH_ENABLE_01 {TRUE} \
    CONFIG.USER_XSDB_INTF_EN {TRUE} \
  ] $hbm_0


  # Create instance: smartconnect_0, and set properties
  set smartconnect_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 smartconnect_0 ]
  set_property -dict [list \
    CONFIG.ADVANCED_PROPERTIES {   __view__ { clocking { SW0 { ASSOCIATED_CLK aclk1 } } }  } \
    CONFIG.NUM_CLKS {14} \
    CONFIG.NUM_MI {2} \
    CONFIG.NUM_SI {13} \
  ] $smartconnect_0


  # Create instance: system_ila_0, and set properties
  set system_ila_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:system_ila:1.1 system_ila_0 ]
  set_property -dict [list \
    CONFIG.C_MON_TYPE {INTERFACE} \
    CONFIG.C_NUM_MONITOR_SLOTS {1} \
  ] $system_ila_0


  # Create instance: axi4_boot_check_0, and set properties
  set block_name axi4_boot_check
  set block_cell_name axi4_boot_check_0
  if { [catch {set axi4_boot_check_0 [create_bd_cell -type module -reference $block_name $block_cell_name] } errmsg] } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2095 -severity "ERROR" "Unable to add referenced block <$block_name>. Please add the files for ${block_name}'s definition into the project."}
     return 1
   } elseif { $axi4_boot_check_0 eq "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2096 -severity "ERROR" "Unable to referenced block <$block_name>. Please add the files for ${block_name}'s definition into the project."}
     return 1
   }
    set_property CONFIG.DATA_WIDTH {512} $axi4_boot_check_0


  # Create instance: system_ila_1, and set properties
  set system_ila_1 [ create_bd_cell -type ip -vlnv xilinx.com:ip:system_ila:1.1 system_ila_1 ]
  set_property -dict [list \
    CONFIG.C_MON_TYPE {NATIVE} \
    CONFIG.C_NUM_OF_PROBES {10} \
  ] $system_ila_1


  # Create instance: clk_wiz_0, and set properties
  set clk_wiz_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_0 ]
  set_property -dict [list \
    CONFIG.AUTO_PRIMITIVE {PLL} \
    CONFIG.CLKIN1_JITTER_PS {100.0} \
    CONFIG.CLKOUT1_DRIVES {Buffer} \
    CONFIG.CLKOUT1_JITTER {137.681} \
    CONFIG.CLKOUT1_PHASE_ERROR {105.461} \
    CONFIG.CLKOUT2_DRIVES {Buffer} \
    CONFIG.CLKOUT2_JITTER {103.830} \
    CONFIG.CLKOUT2_PHASE_ERROR {105.461} \
    CONFIG.CLKOUT2_REQUESTED_OUT_FREQ {450.000} \
    CONFIG.CLKOUT2_USED {true} \
    CONFIG.CLKOUT3_DRIVES {Buffer} \
    CONFIG.CLKOUT4_DRIVES {Buffer} \
    CONFIG.CLKOUT5_DRIVES {Buffer} \
    CONFIG.CLKOUT6_DRIVES {Buffer} \
    CONFIG.CLKOUT7_DRIVES {Buffer} \
    CONFIG.CLK_IN1_BOARD_INTERFACE {Custom} \
    CONFIG.CLK_IN2_BOARD_INTERFACE {Custom} \
    CONFIG.CLK_OUT1_PORT {apb_clk} \
    CONFIG.CLK_OUT2_PORT {axi_clk} \
    CONFIG.FEEDBACK_SOURCE {FDBK_AUTO} \
    CONFIG.MMCM_BANDWIDTH {OPTIMIZED} \
    CONFIG.MMCM_CLKFBOUT_MULT_F {9} \
    CONFIG.MMCM_CLKIN1_PERIOD {10.000} \
    CONFIG.MMCM_CLKIN2_PERIOD {10.000} \
    CONFIG.MMCM_CLKOUT0_DIVIDE_F {9} \
    CONFIG.MMCM_CLKOUT1_DIVIDE {2} \
    CONFIG.MMCM_COMPENSATION {AUTO} \
    CONFIG.MMCM_DIVCLK_DIVIDE {1} \
    CONFIG.NUM_OUT_CLKS {2} \
    CONFIG.OPTIMIZE_CLOCKING_STRUCTURE_EN {true} \
    CONFIG.PRIMITIVE {Auto} \
    CONFIG.PRIM_SOURCE {No_buffer} \
    CONFIG.RESET_BOARD_INTERFACE {Custom} \
    CONFIG.SECONDARY_SOURCE {Single_ended_clock_capable_pin} \
    CONFIG.USE_LOCKED {true} \
    CONFIG.USE_PHASE_ALIGNMENT {false} \
    CONFIG.USE_RESET {false} \
    CONFIG.USE_SAFE_CLOCK_STARTUP {false} \
  ] $clk_wiz_0


  # Create instance: proc_sys_reset_0, and set properties
  set proc_sys_reset_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0 ]

  # Create instance: proc_sys_reset_1, and set properties
  set proc_sys_reset_1 [ create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_1 ]

  # Create instance: qdma_0, and set properties
  set qdma_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:qdma:5.0 qdma_0 ]
  set_property -dict [list \
   CONFIG.mode_selection {Advanced} \
    CONFIG.PCIE_BOARD_INTERFACE {pci_express_x16} \
    CONFIG.dma_intf_sel_qdma {AXI_MM} \
  ] $qdma_0


  # Create instance: const_1, and set properties
  set const_1 [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 const_1 ]

  # Create instance: axi_bram_ctrl_0, and set properties
  set axi_bram_ctrl_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_bram_ctrl:4.1 axi_bram_ctrl_0 ]
  set_property -dict [list \
    CONFIG.PROTOCOL {AXI4LITE} \
    CONFIG.SINGLE_PORT_BRAM {1} \
  ] $axi_bram_ctrl_0


  # Create instance: blk_mem_gen_0, and set properties
  set blk_mem_gen_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:blk_mem_gen:8.4 blk_mem_gen_0 ]

  # Create instance: axi_smc, and set properties
  set axi_smc [ create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 axi_smc ]
  set_property CONFIG.NUM_SI {1} $axi_smc


  # Create interface connections
  connect_bd_intf_net -intf_net S00_AXI_0_1 [get_bd_intf_ports S00_AXI_0] [get_bd_intf_pins smartconnect_0/S00_AXI]
  connect_bd_intf_net -intf_net S02_AXI_0_1 [get_bd_intf_ports S01_AXI_0] [get_bd_intf_pins smartconnect_0/S02_AXI]
  connect_bd_intf_net -intf_net S03_AXI_0_1 [get_bd_intf_ports S02_AXI_0] [get_bd_intf_pins smartconnect_0/S03_AXI]
  connect_bd_intf_net -intf_net S04_AXI_0_1 [get_bd_intf_ports S03_AXI_0] [get_bd_intf_pins smartconnect_0/S04_AXI]
  connect_bd_intf_net -intf_net S04_AXI_0_2 [get_bd_intf_ports S04_AXI_0] [get_bd_intf_pins smartconnect_0/S05_AXI]
  connect_bd_intf_net -intf_net S05_AXI_0_1 [get_bd_intf_ports S05_AXI_0] [get_bd_intf_pins smartconnect_0/S06_AXI]
  connect_bd_intf_net -intf_net S06_AXI_0_1 [get_bd_intf_ports S06_AXI_0] [get_bd_intf_pins smartconnect_0/S07_AXI]
  connect_bd_intf_net -intf_net S07_AXI_0_1 [get_bd_intf_ports S07_AXI_0] [get_bd_intf_pins smartconnect_0/S08_AXI]
  connect_bd_intf_net -intf_net S08_AXI_0_1 [get_bd_intf_ports S08_AXI_0] [get_bd_intf_pins smartconnect_0/S09_AXI]
  connect_bd_intf_net -intf_net S09_AXI_0_1 [get_bd_intf_ports S09_AXI_0] [get_bd_intf_pins smartconnect_0/S10_AXI]
  connect_bd_intf_net -intf_net S10_AXI_0_1 [get_bd_intf_ports S10_AXI_0] [get_bd_intf_pins smartconnect_0/S11_AXI]
  connect_bd_intf_net -intf_net S11_AXI_0_1 [get_bd_intf_ports S11_AXI_0] [get_bd_intf_pins smartconnect_0/S12_AXI]
  connect_bd_intf_net -intf_net axi_bram_ctrl_0_BRAM_PORTA [get_bd_intf_pins blk_mem_gen_0/BRAM_PORTA] [get_bd_intf_pins axi_bram_ctrl_0/BRAM_PORTA]
  connect_bd_intf_net -intf_net axi_smc_M00_AXI [get_bd_intf_pins axi_smc/M00_AXI] [get_bd_intf_pins axi_bram_ctrl_0/S_AXI]
  connect_bd_intf_net -intf_net qdma_0_M_AXI [get_bd_intf_pins smartconnect_0/S01_AXI] [get_bd_intf_pins qdma_0/M_AXI]
  connect_bd_intf_net -intf_net qdma_0_M_AXI_LITE [get_bd_intf_pins qdma_0/M_AXI_LITE] [get_bd_intf_pins axi_smc/S00_AXI]
  connect_bd_intf_net -intf_net qdma_0_pcie_mgt [get_bd_intf_ports pcie_mgt_0] [get_bd_intf_pins qdma_0/pcie_mgt]
  connect_bd_intf_net -intf_net smartconnect_0_M00_AXI [get_bd_intf_pins smartconnect_0/M00_AXI] [get_bd_intf_pins hbm_0/SAXI_15_8HI]
connect_bd_intf_net -intf_net [get_bd_intf_nets smartconnect_0_M00_AXI] [get_bd_intf_pins smartconnect_0/M00_AXI] [get_bd_intf_pins system_ila_0/SLOT_0_AXI]
  connect_bd_intf_net -intf_net smartconnect_0_M01_AXI [get_bd_intf_pins smartconnect_0/M01_AXI] [get_bd_intf_pins hbm_0/SAXI_16_8HI]

  # Create port connections
  connect_bd_net -net HBM_REF_CLK_0_0_1  [get_bd_ports HBM_REF_CLK_0_0] \
  [get_bd_pins hbm_0/HBM_REF_CLK_0] \
  [get_bd_pins hbm_0/HBM_REF_CLK_1] \
  [get_bd_pins clk_wiz_0/clk_in1]
  connect_bd_net -net axi4_boot_check_0_start_o  [get_bd_pins axi4_boot_check_0/start_o] \
  [get_bd_ports master_areset_o_0]
  # channel clocks: S00 -> aclk, S01..S11 -> aclk3..aclk13 (aclk1 qdma, aclk2 hbm)
  connect_bd_net -net axi_clk_cluster_S00_1  [get_bd_ports axi_clk_cluster_S00] \
  [get_bd_pins smartconnect_0/aclk]
  for {set c 1} {$c < 12} {incr c} {
    set ch [format "S%02d" $c]
    connect_bd_net -net axi_clk_cluster_${ch}_1  [get_bd_ports axi_clk_cluster_$ch] \
    [get_bd_pins smartconnect_0/aclk[expr {$c + 2}]]
  }
  connect_bd_net -net clk_wiz_0_apb_clk  [get_bd_pins clk_wiz_0/apb_clk] \
  [get_bd_pins hbm_0/APB_0_PCLK] \
  [get_bd_pins hbm_0/APB_1_PCLK] \
  [get_bd_pins proc_sys_reset_0/slowest_sync_clk] \
  [get_bd_pins system_ila_1/clk]
  connect_bd_net -net clk_wiz_0_axi_450_clk  [get_bd_pins clk_wiz_0/axi_clk] \
  [get_bd_pins hbm_0/AXI_15_ACLK] \
  [get_bd_pins hbm_0/AXI_16_ACLK] \
  [get_bd_pins proc_sys_reset_1/slowest_sync_clk] \
  [get_bd_pins smartconnect_0/aclk2] \
  [get_bd_pins system_ila_0/clk]
  connect_bd_net -net clk_wiz_0_locked  [get_bd_pins clk_wiz_0/locked] \
  [get_bd_pins proc_sys_reset_1/dcm_locked] \
  [get_bd_pins proc_sys_reset_0/dcm_locked]
  connect_bd_net -net pcie_perstn_1  [get_bd_ports sys_rst_n_0] \
  [get_bd_pins qdma_0/sys_rst_n] \
  [get_bd_pins system_ila_1/probe0] \
  [get_bd_pins qdma_0/soft_reset_n] \
  [get_bd_pins proc_sys_reset_0/ext_reset_in] \
  [get_bd_pins proc_sys_reset_1/ext_reset_in]
  connect_bd_net -net proc_sys_reset_0_peripheral_aresetn  [get_bd_pins proc_sys_reset_0/peripheral_aresetn] \
  [get_bd_pins hbm_0/APB_0_PRESET_N] \
  [get_bd_pins hbm_0/APB_1_PRESET_N] \
  [get_bd_pins system_ila_1/probe1]
  connect_bd_net -net proc_sys_reset_1_peripheral_aresetn  [get_bd_pins proc_sys_reset_1/peripheral_aresetn] \
  [get_bd_pins hbm_0/AXI_15_ARESET_N] \
  [get_bd_pins hbm_0/AXI_16_ARESET_N] \
  [get_bd_pins system_ila_0/resetn] \
  [get_bd_pins system_ila_1/probe2]
  connect_bd_net -net sys_clk_0_1  [get_bd_ports sys_clk_0] \
  [get_bd_pins qdma_0/sys_clk]
  connect_bd_net -net sys_clk_gt_0_1  [get_bd_ports sys_clk_gt_0] \
  [get_bd_pins qdma_0/sys_clk_gt]
  connect_bd_net -net xdma_0_axi_aclk  [get_bd_pins qdma_0/axi_aclk] \
  [get_bd_pins axi4_boot_check_0/aclk] \
  [get_bd_pins smartconnect_0/aclk1] \
  [get_bd_pins axi_smc/aclk] \
  [get_bd_pins axi_bram_ctrl_0/s_axi_aclk]
  connect_bd_net -net xdma_0_axi_aresetn  [get_bd_pins qdma_0/axi_aresetn] \
  [get_bd_pins axi4_boot_check_0/aresetn] \
  [get_bd_pins smartconnect_0/aresetn] \
  [get_bd_pins axi_bram_ctrl_0/s_axi_aresetn] \
  [get_bd_pins axi_smc/aresetn]
  connect_bd_net -net xdma_0_m_axi_awaddr  [get_bd_pins qdma_0/m_axi_awaddr] \
  [get_bd_pins axi4_boot_check_0/s_axi_awaddr] \
  [get_bd_pins smartconnect_0/S01_AXI_awaddr]
  connect_bd_net -net xdma_0_m_axi_wdata  [get_bd_pins qdma_0/m_axi_wdata] \
  [get_bd_pins axi4_boot_check_0/s_axi_wdata] \
  [get_bd_pins smartconnect_0/S01_AXI_wdata]
  connect_bd_net -net xdma_0_m_axi_wvalid  [get_bd_pins qdma_0/m_axi_wvalid] \
  [get_bd_pins axi4_boot_check_0/s_axi_wvalid] \
  [get_bd_pins smartconnect_0/S01_AXI_wvalid]
  connect_bd_net -net xlconstant_0_dout  [get_bd_pins const_1/dout] \
  [get_bd_pins qdma_0/tm_dsc_sts_rdy] \
  [get_bd_pins qdma_0/qsts_out_rdy]

  # Create address segments
  assign_bd_address -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00] -force
  assign_bd_address -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01] -force
  assign_bd_address -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02] -force
  assign_bd_address -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03] -force
  assign_bd_address -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04] -force
  assign_bd_address -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05] -force
  assign_bd_address -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06] -force
  assign_bd_address -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07] -force
  assign_bd_address -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08] -force
  assign_bd_address -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09] -force
  assign_bd_address -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10] -force
  assign_bd_address -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11] -force
  assign_bd_address -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12] -force
  assign_bd_address -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13] -force
  assign_bd_address -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14] -force
  assign_bd_address -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15] -force
  assign_bd_address -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16] -force
  assign_bd_address -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17] -force
  assign_bd_address -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18] -force
  assign_bd_address -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19] -force
  assign_bd_address -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20] -force
  assign_bd_address -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21] -force
  assign_bd_address -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22] -force
  assign_bd_address -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23] -force
  assign_bd_address -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24] -force
  assign_bd_address -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25] -force
  assign_bd_address -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26] -force
  assign_bd_address -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27] -force
  assign_bd_address -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28] -force
  assign_bd_address -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29] -force
  assign_bd_address -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30] -force
  assign_bd_address -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31] -force
  assign_bd_address -offset 0xC0000000 -range 0x00002000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI_LITE] [get_bd_addr_segs axi_bram_ctrl_0/S_AXI/Mem0] -force
  assign_bd_address -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00] -force
  assign_bd_address -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01] -force
  # S00 also sees HBM [1 GiB, 4 GiB) (the same segments as S01..S03): one channel for a whole 32 bit
  # address space (HBM_ASSIGN_CHANNEL_4G, u55_vex2_linux_top). The other tops only drive S00 addresses < 1 GiB
  assign_bd_address -offset 0x40000000 -range 0x20000000 -with_name SEG_hbm_0_HBM_MEM02_S00 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02] -force
  assign_bd_address -offset 0x60000000 -range 0x20000000 -with_name SEG_hbm_0_HBM_MEM03_S00 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03] -force
  assign_bd_address -offset 0x80000000 -range 0x20000000 -with_name SEG_hbm_0_HBM_MEM04_S00 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04] -force
  assign_bd_address -offset 0xA0000000 -range 0x20000000 -with_name SEG_hbm_0_HBM_MEM05_S00 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05] -force
  assign_bd_address -offset 0xC0000000 -range 0x20000000 -with_name SEG_hbm_0_HBM_MEM06_S00 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06] -force
  assign_bd_address -offset 0xE0000000 -range 0x20000000 -with_name SEG_hbm_0_HBM_MEM07_S00 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07] -force
  assign_bd_address -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02] -force
  assign_bd_address -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03] -force
  assign_bd_address -offset 0x80000000 -range 0x20000000 -with_name SEG_hbm_0_HBM_MEM04_1 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04] -force
  assign_bd_address -offset 0xA0000000 -range 0x20000000 -with_name SEG_hbm_0_HBM_MEM05_1 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05] -force
  assign_bd_address -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06] -force
  assign_bd_address -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07] -force
  assign_bd_address -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08] -force
  assign_bd_address -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09] -force
  assign_bd_address -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10] -force
  assign_bd_address -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11] -force
  assign_bd_address -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12] -force
  assign_bd_address -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13] -force
  assign_bd_address -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14] -force
  assign_bd_address -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15] -force
  assign_bd_address -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16] -force
  assign_bd_address -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17] -force
  assign_bd_address -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18] -force
  assign_bd_address -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19] -force
  assign_bd_address -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20] -force
  assign_bd_address -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21] -force
  assign_bd_address -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22] -force
  assign_bd_address -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23] -force

  # Exclude Address Segments
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S00_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S01_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S02_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S03_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S04_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S05_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S06_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S07_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S08_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S09_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S10_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x20000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x40000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x60000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x80000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xA0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xC0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0xE0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000100000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000120000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000140000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000160000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x000180000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x0001E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000200000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000220000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000240000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000260000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x000280000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0002C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0002E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000300000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000320000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000340000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000360000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x000380000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x0003E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces S11_AXI_0] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]
  exclude_bd_addr_seg -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM00]
  exclude_bd_addr_seg -offset 0x000420000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM01]
  exclude_bd_addr_seg -offset 0x000440000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM02]
  exclude_bd_addr_seg -offset 0x000460000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM03]
  exclude_bd_addr_seg -offset 0x000480000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM04]
  exclude_bd_addr_seg -offset 0x0004A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM05]
  exclude_bd_addr_seg -offset 0x0004C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM06]
  exclude_bd_addr_seg -offset 0x0004E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM07]
  exclude_bd_addr_seg -offset 0x000500000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM08]
  exclude_bd_addr_seg -offset 0x000520000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM09]
  exclude_bd_addr_seg -offset 0x000540000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM10]
  exclude_bd_addr_seg -offset 0x000560000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM11]
  exclude_bd_addr_seg -offset 0x000580000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM12]
  exclude_bd_addr_seg -offset 0x0005A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM13]
  exclude_bd_addr_seg -offset 0x0005C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM14]
  exclude_bd_addr_seg -offset 0x0005E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_16_8HI/HBM_MEM15]
  exclude_bd_addr_seg -offset 0x000600000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM16]
  exclude_bd_addr_seg -offset 0x000620000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM17]
  exclude_bd_addr_seg -offset 0x000640000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM18]
  exclude_bd_addr_seg -offset 0x000660000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM19]
  exclude_bd_addr_seg -offset 0x000680000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM20]
  exclude_bd_addr_seg -offset 0x0006A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM21]
  exclude_bd_addr_seg -offset 0x0006C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM22]
  exclude_bd_addr_seg -offset 0x0006E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM23]
  exclude_bd_addr_seg -offset 0x000700000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM24]
  exclude_bd_addr_seg -offset 0x000720000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM25]
  exclude_bd_addr_seg -offset 0x000740000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM26]
  exclude_bd_addr_seg -offset 0x000760000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM27]
  exclude_bd_addr_seg -offset 0x000780000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM28]
  exclude_bd_addr_seg -offset 0x0007A0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM29]
  exclude_bd_addr_seg -offset 0x0007C0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM30]
  exclude_bd_addr_seg -offset 0x0007E0000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces qdma_0/M_AXI] [get_bd_addr_segs hbm_0/SAXI_15_8HI/HBM_MEM31]


  # Restore current instance
  current_bd_instance $oldCurInst

  validate_bd_design
  save_bd_design
}
# End of create_root_design()


##################################################################
# MAIN FLOW
##################################################################

create_root_design ""


