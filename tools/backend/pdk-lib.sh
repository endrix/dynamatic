# pdk-lib.sh -- the cell library a design or a unit is mapped to. Sourced,
# never run.
#
# PDK names the recipe: `asap7` (the default) or `sky130`, each a file
# <pdk>-lib.sh beside this one. report-timing.sh times a whole exported
# design against it; the standard-cell backend of
# tools/backend/synth-characterization times one dataflow unit at a time
# against it. Every recipe defines the same names, so that the two are one
# flow on any library:
#
#   LIBERTIES     the liberty files, space-separated; SEQ_LIBERTY the one
#                 that holds the flip-flops (dfflibmap takes one file)
#   LIB_ARGS      `-liberty` per file and `-dont_use` per excluded cell,
#                 the way yosys' abc takes them
#   DFF_ARGS      dfflibmap's `-dont_use` per flip-flop kept out of the
#                 mapping (empty, or starting with a space)
#   MAX_FANOUT    loads above which ABC buffers a net while it maps
#   RESET_PORT    the quasi-static input that is a false path
#   DRIVER_CELL   what drives every input during mapping, LOAD_FF the load
#                 on every output (femtofarads, as OpenROAD's flow scripts
#                 hand them to ABC)
#   ABC_SCRIPT    yosys' constrained-liberty script for ABC, without the
#                 rewriting (dc2, dretime) that would undo a prefix adder
#   STA           the OpenSTA binary
#   PDK_LABEL     the library and corner, for a report's first line
#   PDK_DIR_VAR   the environment variable that locates the library
#   TIME_SCALE    picoseconds per liberty time unit: 1 for a library in
#                 picoseconds (ASAP7), 1000 for one in nanoseconds (sky130).
#                 ABC's -D is always picoseconds; OpenSTA speaks the
#                 liberty's unit, and a report is converted back to ps.
#   FLOP_RE, BUF_RE, CELL_RE
#                 awk regular expressions naming the library's flip-flops,
#                 its buffers, and any of its cells (what is neither a cell
#                 nor yosys' own is a macro)
#   PDK_TECH_LEF, PDK_CELL_LEFS, PDK_TRACKS, PDK_SET_RC, PDK_SITE,
#   PDK_PINS_H, PDK_PINS_V, OPENROAD
#                 what report-timing.sh's PLACE=1 needs to floorplan, place
#                 and repair a design with OpenROAD before timing it: the
#                 technology and cell LEFs, the tracks script (empty: the
#                 technology LEF's), the wire RC script, the placement site,
#                 the pin layers, and the OpenROAD binary
#
# Three more settings are about the generic synthesis, not the library, and
# hold whatever the PDK:
#
#   ADDER         the prefix adder an add or a compare becomes: sklansky
#                 (the default), kogge-stone, han-carlson, or yosys for
#                 yosys' own (pdk_synth_commands says why)
#   SYNTH_NOSHARE 1 leaves `share` out of the coarse synthesis; 0, the
#                 default, keeps it, as yosys' `synth` does
#                 (pdk_synth_commands says when it matters)
#   YOSYS_MAX_THREADS
#                 how many threads yosys runs its threaded passes on: 1
#                 unless set (exported below, which says why)
#
# Every setting is overridable from the environment before this is sourced.
PDK="${PDK:-asap7}"
_pdk_dir="$(dirname "${BASH_SOURCE[0]}")"
if [[ ! -f "$_pdk_dir/$PDK-lib.sh" ]]; then
  echo "pdk-lib: no recipe for PDK=$PDK (no tools/backend/$PDK-lib.sh)" >&2
  unset _pdk_dir
  return 2 2>/dev/null || exit 2
fi
# A recipe that refuses its own settings (an unknown ASAP7_VT, say) returns
# non-zero, and the caller has to hear about it rather than run on with the
# names unset.
source "$_pdk_dir/$PDK-lib.sh" || return $?
unset _pdk_dir

# Yosys 0.68 runs opt_clean, opt_merge and abc on threads, as many as the
# machine has unless YOSYS_MAX_THREADS caps them, and its threaded opt_clean
# races: on Gemmini's Chisel RTL (Gemmini_wrapper), the coarse synthesis
# died right after an opt_clean on "Assert `memory_strings.count(...MEMID...)'
# failed in kernel/rtlil.cc:2642" (the design check: a memory port names a
# memory the module does not have); with one thread it went through.
# So every yosys this recipe runs is single-threaded unless the caller asks
# for more; a caller that runs several designs at once gets its parallelism
# from the designs.
export YOSYS_MAX_THREADS="${YOSYS_MAX_THREADS:-1}"

# pdk_write_abc_constr <file>: what ABC assumes at the design's boundary.
pdk_write_abc_constr() {
  printf 'set_driving_cell %s\nset_load %s\n' "$DRIVER_CELL" "$LOAD_FF" > "$1"
}

# pdk_synth_commands <top>: yosys' generic synthesis of <top>, flattened, one
# command a line, before the flip-flops and the logic are mapped to the
# library. report-timing.sh and the characterization's backend both run it,
# so that a unit's delay and a design's path come from one flow.
#
# The coarse synthesis. It is yosys' `synth -top <top> -flatten -run
# begin:fine`, its `begin` and `coarse` scripts as yosys 0.68's `help synth`
# lists them, written out a command a line for two changes. The first
# `opt_clean`, right after the flattening, purges. Flattening turns every
# port of every instance and every signal of every unit into a wire with a
# public name, an alias of the net it is connected to, and opt_clean keeps
# an alias with a public name unless it purges; every pass after it then
# walks them all. On the Gemmini variant's Exec actor under the elastic
# round that was 22.5 million wire bits (2.0 million under round=taps), and
# its synthesis did not leave the coarse passes in 20 minutes; purged, it
# took 624 s on one thread (48,955 cells, 13,575 flip-flops, 412.0 ps at
# 1 ns), and the Conv actor 656 s rather than 978 s for the same netlist
# within ABC's noise (252,875 cells, 16,469 flip-flops, 1,033.2 ps, against
# 252,743, 16,467 and 1,030.6). A purge keeps one name a net, a public one
# when the net has any, so a report, or FF_PROVENANCE's dump, may name a
# net by another of its aliases than before. The two later `opt_clean`s
# keep the default: they see what the passes between made, not the
# flattening's aliases, and took 1.2 s each on that Exec.
#
# Which alias the purge keeps is not the register's: it does not prefer a
# net a flip-flop drives, as a plain opt_clean does, and of the public
# names left it keeps the first in name order. A register's output then
# often carries the name of an input it feeds in another unit (PicoRV32's
# Core on the Verilog route: 181 of its 4,967 flip-flops, a queue's count
# named `instance43.extui600.ins`). So PDK_FF_DUMP=<prefix> (report-timing.sh
# sets it under FF_PROVENANCE) dumps the flip-flop cells and the wires their
# outputs drive twice, read only: before the purge, where each output is
# still the register's own wire (<prefix>.ffs-flat.il), and right after it,
# under the names it kept (<prefix>.ffs-purged.il). A cell keeps its name
# through the purge, so the two say which register each kept name is. The
# dumps change nothing in the design: the mapped netlist is byte for byte
# the same with them as without.
#
# SYNTH_NOSHARE=1 leaves out `share`, yosys' SAT-based sharing of a multiply,
# a shift or a memory port between uses that never happen in one cycle (as
# `synth -noshare` would). On large RTL that is where the time goes: the
# Chisel Gemmini's Mesh and its ExecuteController did not get through it in
# 20 minutes, and without it took 554 s and 617 s on one thread. Off by
# default, which is what `synth` does.
#
# The adder. Yosys maps every carry chain (an add, a subtract, a compare: an
# `$alu` cell) to a Brent-Kung lookahead unit, and ABC rebuilds that as a
# ripple-carry chain of majority gates, about 28 ps a bit on ASAP7. On an
# FPGA the carry chain is dedicated silicon; on a cell library the flow has
# to ask for a parallel-prefix adder: ADDER=sklansky (the default),
# kogge-stone or han-carlson, or ADDER=yosys for yosys' own.
#
# And the prefix adder has to survive the mapping. `synth` ends with a
# generic `abc` over all of its gates, and that pass, like a `dc2` in the
# mapping script, folds a prefix tree back into a chain: a 64-bit Sklansky
# add measured 964 ps on ASAP7 SLVT through `synth` at a 1 ns target, and
# 955 ps at 0.2 ns. So `synth` stops before its gate mapping; every other
# cell is mapped and cleaned by `abc` and `opt` as `synth` would do it (not
# running that pass at all costs registers: the constant and equivalent ones
# it exposes stay, 727 to 1,129 flip-flops on one actor); and the `$alu`
# cells are mapped last. The same add is then 217 ps at 1 ns, 192 ps at
# 0.2 ns.
#
# A sum of more than two terms. `alumacc` makes a multiply, or an add of
# several operands, a `$macc` cell, and the techmap that maps it (through
# `maccmap`: a carry-save tree and one final adder) maps that final adder
# too, in the same pass, as yosys' own adder, which `abc` then folds into a
# chain. Running `maccmap` first leaves the final adder an `$alu` like any
# other. Without it the prefix adder made a 64-bit multiply slower, 1,121 to
# 1,409 ps on ASAP7 SLVT and 10.2 to 17.7 ns on sky130; with it, 758 ps and
# 7.3 ns. Not `synth -booth`: a Booth multiplier is smaller and a little
# faster alone (688 ps, 8,126 cells rather than 12,769), but it takes the
# multiply out of the sum it belongs to, so a sequential multiplier's step,
# an accumulator plus a partial product, pays two adders: 402 to 600 ps at
# 32 bits.
#
# The sequential sweep (`pdk_synth_commands <top> sweep`, report-timing.sh's
# SEQ_SWEEP=1). Nothing above removes a register that is constant, or equal
# to another, in every state the design can reach: `abc` sees the logic
# between flip-flops, never a flip-flop. A handshake netlist has many: an
# eager fork whose outputs all go to one join, with no slot between, never
# has an output that took the token while another did not, so its register
# stays at its reset value; and the joins then AND valids that are equal.
# The sweep is ABC's `scorr` (signal correspondence, an induction over the
# registers from their values after reset) on the gates and the flip-flops,
# before the `$alu` cells are mapped, so that the prefix adders are not
# rebuilt as chains. A register's value after reset is what one cycle of
# simulation under reset gives it (`sim -w`); a register that has none (no
# reset, nothing constant behind it) is not given to ABC: ABC would assume it
# starts at 0 ("the don't-care are assumed to be 0"), and a merge that leans
# on that is not a proof. Left out, its output is a free input of the proof.
# On PicoRV32's Core, the handshake units without esa-token-dags-as-wires:
# 6,082 flip-flops to 3,702, every program's trace unchanged.
# A blackbox (an SRAM macro, HDL_SRAM=1) cannot be simulated, so for the one
# cycle of `sim` its module is an empty one: its outputs are unknown, and a
# register they reach under reset gets no value and stays out of the proof.
# It is a blackbox again before anything else runs; to ABC its outputs are
# inputs of the proof, as any cell ABC does not map.
#
# What the sweep is given: the flip-flops with a value after reset and the
# logic of their next state, their D inputs' cone back to flip-flops and
# inputs, and nothing else. `scorr` disproves every false candidate (a pair
# of nodes, or a node and a constant, that simulation from reset did not
# tell apart) with one SAT call and a simulation of its counterexample over
# the whole netlist, and the datapath that only reaches registers without a
# reset value, the ports or a macro is most of the netlist and most of the
# candidates: on the whole idct at 250 ps, 26,123 counterexamples over
# 176,745 AND nodes took 692 s of a 1,140 s synthesis. Left out, that logic
# keeps the generic mapping's structure and the final mapping takes it as it
# is. The proof is the same induction on a smaller netlist; what it can lose
# is a candidate outside the cone that helped a proof inside it: the idct
# keeps 4,297 of its 5,146 flip-flops where the whole netlist kept 4,233, its
# dependence-order variant 4,459 either way. Whole netlist to cone, at 250 ps
# (cells / flip-flops / path): idct 1,140 s to 472 s, 151,475 / 26,406 /
# 1,316.2 to 151,443 / 26,465 / 1,325.9; the PicoRV32 Core at 1 ns 162 s to
# 157 s, 27,621 / 3,790 / 647.1 to 27,484 / 3,788 / 639.5.
pdk_synth_commands() {
  local adder map="" share=share
  adder="$(echo "${ADDER:-}" | tr -d '[:space:]')"
  adder="${adder:-sklansky}"
  [[ "$adder" != "yosys" ]] && map=" -map +/choices/$adder.v"
  [[ "${SYNTH_NOSHARE:-0}" == 1 ]] && share=""
  # synth -top $1 -flatten -run begin:fine, its begin and coarse scripts
  printf '%s\n' \
    "hierarchy -check -top $1" \
    "proc" \
    "check" \
    "flatten" \
    "opt_expr"
  # the flip-flops around the purge, under PDK_FF_DUMP (above)
  if [[ -n "${PDK_FF_DUMP:-}" ]]; then
    echo "tee -q -o ${PDK_FF_DUMP}.ffs-flat.il dump t:\$*dff* %co:+[Q]"
  fi
  echo "opt_clean -purge"
  if [[ -n "${PDK_FF_DUMP:-}" ]]; then
    echo "tee -q -o ${PDK_FF_DUMP}.ffs-purged.il dump t:\$*dff* %co:+[Q]"
  fi
  printf '%s\n' \
    "check" \
    "opt -nodffe -nosdff" \
    "fsm" \
    "opt" \
    "wreduce" \
    "peepopt" \
    "opt_clean" \
    "alumacc" \
    ${share:+"$share"} \
    "opt" \
    "memory -nomap" \
    "opt_clean"
  # synth's fine script, its gate mapping kept apart (above)
  printf '%s\n' \
    "opt -fast -full" \
    "memory_map" \
    "opt -full" \
    "maccmap" \
    'techmap t:$alu %n' \
    "opt -fast" \
    "abc" \
    "opt -fast"
  if [[ "${2:-}" == "sweep" ]]; then
    printf '%s\n' \
      "setattr -mod -set seq_sweep_blackbox 1 =A:blackbox" \
      "setattr -mod -unset blackbox =A:seq_sweep_blackbox" \
      "sim -clock clk -reset $RESET_PORT -rstlen 1 -n 1 -w" \
      "setattr -mod -set blackbox 1 =A:seq_sweep_blackbox" \
      "setattr -mod -unset seq_sweep_blackbox =A:seq_sweep_blackbox" \
      'dfflegalize -cell $_DFF_P_ 01' \
      "opt_clean" \
      'select -set seq_sweep_known t:$_DFF_P_ %co:+[Q] a:init %i %ci:+[Q] t:$_DFF_P_ %i' \
      'select @seq_sweep_known %ci1:+[D] %cie*' \
      'abc -dff -script +strash;scorr;map' \
      "select -clear" \
      "setattr -unset init w:*" \
      "opt_clean"
  fi
  printf '%s\n' \
    "techmap -map +/techmap.v$map" \
    "opt -fast" \
    "hierarchy -check" \
    "check"
}
