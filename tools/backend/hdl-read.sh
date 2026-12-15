# hdl-read.sh -- how an exported design is read into yosys. Sourced, never run.
#
# report-timing.sh maps a whole exported design to a cell library and times
# it; report-lut6.sh maps the same design to 6-input lookup tables and counts
# them. Both read the export the same way, from here, so that the two reports
# are about one design: a Verilog export (*.v) as is; a VHDL export (*.vhd)
# through the GHDL plugin for yosys, the way the VHDL flow's designs are
# simulated, the shared types package first and the top last.
#
# hdl_read_design <tool> <hdl-dir> <top>
#   sets READ, the yosys commands that read the design and pick the top, and
#   YOSYS, the command to run them with (the GHDL plugin loaded for VHDL).
#   Returns 1 when the directory holds no design, 2 when the export is VHDL
#   and the plugin is not installed; <tool> names the caller in the message.
hdl_read_design() {
  local tool="$1" dir="$2" top="$3"
  local verilog vhdl files f
  verilog=$(ls "$dir"/*.v 2>/dev/null | tr '\n' ' ')
  vhdl=$(ls "$dir"/*.vhd 2>/dev/null | tr '\n' ' ')
  if [[ -n "$verilog" ]]; then
    # SRAM macros: as for VHDL (below), with HDL_SRAM=1 a unit that has a
    # synthesis view under sram/ is read from there instead of the flop
    # model next to it.
    if [[ "${HDL_SRAM:-0}" == "1" ]]; then
      files=""
      for f in $verilog; do
        if [[ -f "$dir/sram/$(basename "$f")" ]]; then
          f="$dir/sram/$(basename "$f")"
        fi
        files="$files $f"
      done
      verilog="$files"
    fi
    # -defer: the files are parsed and only the modules under the top
    # elaborated (by hierarchy), the way GHDL elaborates the top's entities
    # alone; one actor of an export of hundreds of files is then read in a
    # third of the time (the Gemmini variant's: 21 s rather than 56 s), the
    # same netlist.
    READ="read_verilog -defer -sv -noassert $verilog; hierarchy -top $top"
    YOSYS=(yosys)
  elif [[ -n "$vhdl" ]]; then
    if ! yosys -q -m ghdl -p "" >/dev/null 2>&1; then
      echo "$tool: the GHDL plugin for yosys is not installed; VHDL not read" >&2
      return 2
    fi
    files="$(ls "$dir"/types.vhd 2>/dev/null || true)"
    for f in $vhdl; do
      case "$(basename "$f")" in
        types.vhd|"$top.vhd") continue ;;
      esac
      # SRAM macros: with HDL_SRAM=1 a unit that has a synthesis view under
      # sram/ (a handshake.ram above the generator's threshold, the same
      # entity wrapping a macro) is read from there instead of the flop model
      # next to it; the macros themselves come from MACRO_LIBS (below).
      if [[ "${HDL_SRAM:-0}" == "1" && -f "$dir/sram/$(basename "$f")" ]]; then
        f="$dir/sram/$(basename "$f")"
      fi
      files="$files $f"
    done
    files="$files $dir/$top.vhd"
    READ="ghdl --std=08 -fsynopsys $files -e $top; hierarchy -top $top"
    YOSYS=(yosys -m ghdl)
  else
    echo "$tool: no Verilog or VHDL file in $dir" >&2
    return 1
  fi
  # MACRO_LIBS: liberty files of the SRAM macros the sram/ views instantiate,
  # read as blackbox cells BEFORE the design so that the ghdl plugin binds the
  # unbound components to them (and hierarchy finds the Verilog views'
  # instances defined); synth keeps a blackbox through -flatten and
  # stat counts it as one cell with the liberty's area.
  if [[ -n "${MACRO_LIBS:-}" ]]; then
    local lib macros=""
    for lib in $MACRO_LIBS; do
      macros="${macros}read_liberty -lib $lib; "
    done
    READ="$macros$READ"
  fi
}
