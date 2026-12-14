// Copyright 2026 Politecnico di Milano.
// Solderpad Hardware License, Version 0.51, see LICENSE for details.
//
// Description: coherent VexiiRiscv cluster for the u55c vex2_linux top (hw/cluster/tops/u55_vex2_linux_top.sv),
//              able to run Linux. Adapted from the VexiiRiscv LiteX SoC (vexiiriscv.soc.litex.Soc):
//              - N harts (--cpu-count, default 1), mhartid 0..N-1, reset vector 0x0 (bootrom_u55)
//              - RV32IMA + Zicsr, Zifencei, Zicntr (time = CLINT mtime), Zicbom, M/S/U modes, Sv32 MMU
//              - 8 KiB 2 way I$ and write-back D$ per hart (64 sets: MMU limit), 64 byte lines
//              - coherent TileLink: the D$ (lsu-l1-coherency) and I$ of every hart go through a coherent
//                L2 (CacheFiber, --l2-bytes / --l2-ways). The L2 also serves cbo.clean/flush/inval
//                (Zicbom with coherency flushes the last level cache), so it is mandatory
//              - CLINT (0x0200_0000) and PLIC (0x0C00_0000, 2 contexts per hart: M, S) inside
//              - two AXI4 masters, physical addresses (no offset is removed):
//                mem_axi: 64 bit, DRAM 0x1000_0000 - 0xFFFF_FFFF (3.75 GiB, main memory, cacheable)
//                iobus_axi: 64 bit, bootrom 0x0000_0000 (64 KiB, executable) and the peripherals
//                           0x0400_0000 (64 KiB, UART and timer)
//                both with 8 bit ids, no cache/prot/lock/qos/region signals
//              - interrupts: 8 level sensitive inputs, interrupts(i) is PLIC source i + 1
//              - one clock domain (clk, reset active high, asynchronous)
//              - memories initialized to zero (FPGA power-up value, no X in RTL simulation)
// Usage: compiled together with the VexiiRiscv sources (Makefile), run with
//        runMain vexiiriscv.u55.GenVexiiRiscvU55Linux <output directory> [options]
//        options: --cpu-count <n> --l2-bytes <bytes> --l2-ways <n> and the VexiiRiscv ones (ParamSimple,
//        e.g. --decoders 2 --lanes 2 --with-late-alu), applied over the configuration below
//        (make VEX2_LINUX_ARGS="...")
// Author: Andrea Motta

package vexiiriscv.u55

import spinal.core._
import spinal.core.fiber.Fiber
import spinal.core.internals.{PhaseContext, PhaseNetlist}
import spinal.lib._
import spinal.lib.bus.amba4.axi.Axi4SpecRenamer
import spinal.lib.bus.misc.SizeMapping
import spinal.lib.bus.tilelink.coherent.{CacheFiber, FlushArbiter, FlushParam}
import spinal.lib.bus.tilelink.fabric
import spinal.lib.bus.tilelink.fabric.Node
import spinal.lib.cpu.riscv.interrupt.{TilelinkClintFiber, TilelinkPlicFiber}
import spinal.lib.system.tag.{MemoryConnection, MemoryEndpointTag, PMA, VirtualEndpoint}
import vexiiriscv._
import vexiiriscv.execute.lsu.LsuPlugin
import vexiiriscv.soc.TilelinkVexiiRiscvFiber

// address map of hw/cluster/tops/u55_vex2_linux_top.sv
object U55LinuxMap {
  val bootrom = SizeMapping(0x00000000l, 0x00010000l)
  val clint   = 0x02000000l
  val periph  = SizeMapping(0x04000000l, 0x00010000l)   // UART 0x0400_0000, timer 0x0400_1000
  val plic    = 0x0C000000l
  val dram    = SizeMapping(0x10000000l, 0xF0000000l)   // up to the end of the 32 bit address space
  val interruptCount = 8                               // PLIC sources 1..8
  val axiIdWidth = 8                                   // id width of mem_axi and iobus_axi
}

class VexiiRiscvU55Linux(param: ParamSimple, cpuCount: Int, l2Bytes: Int, l2Ways: Int) extends Component {
  val cd = ClockDomain.external("", withReset = true)

  val system = cd on new AreaRoot {
    val vexiis = for (hartId <- 0 until cpuCount) yield new TilelinkVexiiRiscvFiber(param.plugins(hartId))
    // pipelining of the core buses, as the LiteX SoC
    for (vexii <- vexiis) {
      vexii.iBus.setDownConnection { (down, up) =>
        down.a << up.a.halfPipe().halfPipe()
        up.d << down.d.m2sPipe()
      }
      vexii.lsuL1Bus.setDownConnection(a = StreamPipe.HALF, b = StreamPipe.HALF_KEEP, c = StreamPipe.FULL, d = StreamPipe.M2S_KEEP, e = StreamPipe.HALF)
      vexii.dBus.setDownConnection(a = StreamPipe.HALF, d = StreamPipe.M2S_KEEP)
    }

    // coherent bus (I$, D$) -> L2 -> mBus, uncached accesses -> ioBus
    val cBus  = Node()
    val ioBus = Node()
    for (vexii <- vexiis) {
      cBus << List(vexii.iBus, vexii.lsuL1Bus)
      ioBus << List(vexii.dBus)
    }
    ioBus.setUpConnection(a = StreamPipe.HALF, d = StreamPipe.NONE)

    // cbo.clean/flush/inval of the harts are executed by the L2 (flush bus)
    val llcLsuPlugins = vexiis.flatMap(_.plugins.collect { case p: LsuPlugin if p.withLlcFlush => p })
    val flushParam = llcLsuPlugins.nonEmpty generate FlushParam(param.xlen max param.physicalWidth, log2Up(llcLsuPlugins.size))
    val l2 = new CacheFiber(withCtrl = false, flushBusParam = flushParam)
    l2.parameter.cacheWays  = l2Ways
    l2.parameter.cacheBytes = l2Bytes
    l2.parameter.readProcessAt = 2 + (l2Bytes >= 512 * 1024).toInt
    l2.up << cBus
    l2.up.setUpConnection(a = StreamPipe.FULL, c = StreamPipe.FULL, d = StreamPipe.FULL)
    l2.down.setDownConnection(d = StreamPipe.S2M)
    l2.down.forceDataWidth(64)
    val l2Flush = llcLsuPlugins.nonEmpty generate new Area {
      val arbiter = new FlushArbiter(flushParam, llcLsuPlugins.size)
      l2.flush.cmd << arbiter.io.output.cmd
      arbiter.io.output.rsp << l2.flush.rsp
      Fiber build new Area {
        for ((input, bus) <- (arbiter.io.inputs, llcLsuPlugins.map(_.logic.llcBus)).zipped) {
          input.cmd << bus.cmd
          bus.rsp << input.rsp
        }
      }
    }
    val mBus = Node()
    mBus.forceDataWidth(64)
    mBus << l2.down

    // main memory: mem_axi, physical addresses
    val mem = new fabric.Axi4Bridge()
    mem.up.forceDataWidth(64)
    mem.up << mBus
    mem.down.addTag(PMA.MAIN)
    mem.down.addTag(PMA.EXECUTABLE)
    mem.down.addTag(new MemoryEndpointTag(U55LinuxMap.dram))

    // io: reached by the uncached accesses (ioBus) and by the I$ refills (mBus, bootrom)
    val pBus = Node()
    pBus << ioBus
    pBus << mBus
    pBus.setDownConnection(a = StreamPipe.HALF, d = StreamPipe.HALF)

    val bus32 = Node()
    bus32.forceDataWidth(32)
    bus32 << pBus

    val clint = new TilelinkClintFiber()
    clint.node at U55LinuxMap.clint of bus32
    val plic = new TilelinkPlicFiber()
    plic.node at U55LinuxMap.plic of bus32
    for (vexii <- vexiis) {
      vexii.bind(clint)
      vexii.bind(plic)
    }
    val interrupts = in Bits (U55LinuxMap.interruptCount bits)
    val toPlic = for (i <- 0 until U55LinuxMap.interruptCount) yield new Area {
      val node = plic.createInterruptSlave(i + 1)
      node.withUps = false
      node.flag := interrupts(i)
    }

    val io = new fabric.Axi4Bridge()
    io.up.forceDataWidth(64)
    io.up << pBus
    val bootrom = new VirtualEndpoint(io.down, U55LinuxMap.bootrom) {
      self.addTag(PMA.EXECUTABLE)
    }
    val periph = new VirtualEndpoint(io.down, U55LinuxMap.periph)

    // AXI ports with the standard signal names (mem_axi_awaddr, iobus_axi_arvalid, ...) and AxiIdWidth bit ids,
    // whatever the number of harts. No "io_" prefix: SpinalHDL removes it from the port names
    val ports = Fiber build new AreaRoot {
      val memAxi = Axi4SpecRenamer(master(mem.down.expendId(U55LinuxMap.axiIdWidth).pipelined(
        ar = StreamPipe.FULL, aw = StreamPipe.FULL, w = StreamPipe.FULL, b = StreamPipe.FULL, r = StreamPipe.FULL)).setName("mem_axi"))
      val ioAxi  = Axi4SpecRenamer(master(io.down.expendId(U55LinuxMap.axiIdWidth).pipelined()).setName("iobus_axi"))
      println("[GenVexiiRiscvU55Linux] D$ =>\n" + MemoryConnection.getMemoryTransfers(vexiis(0).lsuL1Bus).mkString("\n"))
      println("[GenVexiiRiscvU55Linux] I$ =>\n" + MemoryConnection.getMemoryTransfers(vexiis(0).iBus).mkString("\n"))
      println("[GenVexiiRiscvU55Linux] io =>\n" + MemoryConnection.getMemoryTransfers(vexiis(0).dBus).mkString("\n"))
      println(s"[GenVexiiRiscvU55Linux] mem_axi: ${memAxi.config}")
      println(s"[GenVexiiRiscvU55Linux] io_axi:  ${ioAxi.config}")
    }
  }
}

object GenVexiiRiscvU55Linux extends App {
  val targetDirectory = if (args.nonEmpty) args(0) else "."
  val extraArgs = args.drop(1)

  var cpuCount = 1
  var l2Bytes  = 64 * 1024
  var l2Ways   = 4

  val param = new ParamSimple()
  param.xlen = 32
  param.addISA("m", "a", "s", "u", "zicntr", "zicbom")
  param.resetVector = 0x00000000l
  param.privParam.withSupervisor = true
  param.privParam.withUser       = true
  param.additionalPerformanceCounters = 0

  // pipeline: full bypassing, branch prediction (as GenVexiiRiscvU55.scala)
  param.allowBypassFrom = 0
  param.withBtb       = true
  param.withGShare    = true
  param.withRas       = true
  param.btbSets       = 256
  param.gshareBytes   = 1024
  param.divRadix      = 2

  // I$: 64 sets * 2 ways * 64 B = 8 KiB
  param.fetchL1Enable        = true
  param.fetchL1Sets          = 64
  param.fetchL1Ways          = 2
  param.fetchMemDataWidthMin = 64
  // D$: 64 sets * 2 ways * 64 B = 8 KiB, write-back, coherent
  param.lsuL1Enable          = true
  param.lsuL1Sets            = 64
  param.lsuL1Ways            = 2
  param.lsuMemDataWidthMin   = 64
  param.lsuL1RefillCount     = 2
  param.lsuL1WritebackCount  = 2
  param.lsuL1Coherency       = true
  param.withLsuBypass        = true

  // the caches, BTB and GShare are cleared after reset
  param.bootMemClear = true

  // command line overrides
  assert(new scopt.OptionParser[Unit]("GenVexiiRiscvU55Linux") {
    help("help").text("prints this usage text")
    opt[Int]("cpu-count").action { (v, c) => cpuCount = v }.text("number of harts, default 1")
    opt[Int]("l2-bytes").action { (v, c) => l2Bytes = v }.text("L2 size in bytes, default 65536")
    opt[Int]("l2-ways").action { (v, c) => l2Ways = v }.text("L2 ways, default 4")
    param.addOptions(this)
  }.parse(extraArgs, ()).nonEmpty, "bad options: " + extraArgs.mkString(" "))
  println("[GenVexiiRiscvU55Linux] options: " + extraArgs.mkString(" "))
  assert(param.lsuL1Coherency, "the vex2_linux cluster is coherent")
  assert(l2Bytes > 0, "the L2 is mandatory: it executes the Zicbom flushes of the coherent harts")

  // the memories (register file, I$/D$/L2 ways, BTB, GShare, TLBs) have no reset: initialize them to zero as
  // the FPGA BRAMs/LUTRAMs, no X in RTL simulation
  class PhaseZeroInitMems extends PhaseNetlist {
    override def impl(pc: PhaseContext): Unit = pc.walkDeclarations {
      case mem: Mem[_] if mem.initialContent == null =>
        mem.initBigInt(Seq.fill(mem.wordCount)(BigInt(0)))
      case _ =>
    }
  }

  // the registers without reset get the FPGA power-up value 0 as initial value (Verilog initial block, the
  // INIT of the flip-flop in Vivado): no X in RTL simulation. Some of them are not only data, e.g. the LR/SC
  // reservation age of the LsuPlugin: X there would never let a hart that does no io access take a reservation
  class PhaseZeroInitRegs extends PhaseNetlist {
    override def impl(pc: PhaseContext): Unit = pc.walkDeclarations {
      case bt: BaseType if bt.isReg && !bt.hasInit && (bt.isInstanceOf[BitVector] || bt.isInstanceOf[Bool]) =>
        bt.component.rework {
          bt match {
            case b: Bool      => b.initialFrom(False)
            case v: BitVector => v.initialFrom(v.getZero)
          }
        }
      case _ =>
    }
  }

  // privateNamespace: the submodules are named VexiiRiscvU55Linux_<name>, no clash with the rtl of hw/
  // (e.g. the TileLink decoder and the cva6 one)
  SpinalConfig(targetDirectory = targetDirectory, inlineRom = true, privateNamespace = true)
    .addTransformationPhase(new PhaseZeroInitMems)
    .addTransformationPhase(new PhaseZeroInitRegs)
    .generateVerilog(new VexiiRiscvU55Linux(param, cpuCount, l2Bytes, l2Ways).setDefinitionName("VexiiRiscvU55Linux"))
}
