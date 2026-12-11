#!/usr/bin/env python3
"""view-queue-bench.py <num_slots> <bitwidth> <readers> <peek> <cycles> <seed>:
writes a VHDL bench (entity tb) for a view queue of those parameters with
an ask port (entity dut, as the unit generator writes it).

Random inputs under the channel protocol (a valid stays up, with its data,
until it transfers). The bench keeps its own model of the queue: the tokens
pushed (ins), less those taken (outs<i> transfers: a reader's rate in one
transfer, or one a transfer for a serial reader), and the tokens owed to a
serial take (its first transfer owes the rest of its rate). Every cycle it
checks the answer on cview against the model:
  - an answer that is fresh (the previous cycle took the answer or asked
    nothing) is the queue as the last edge left it: the count less the
    owed tokens, then the first PEEK tokens after the owed ones (those the
    queue holds). A token pushed into the queue is therefore in the answer
    the cycle after its push transfers: no answer misses it;
  - an answer held (offered and not taken in the previous cycle) is the
    previous cycle's.
Reports the answers checked, the fresh answers whose count rose by a push
(a token that just landed), and every mismatch; a mismatch is a failure."""
import math, sys
n, w, readers, peek, cycles, seed = sys.argv[1:7]
n, w, peek, cycles, seed = int(n), int(w), int(peek), int(cycles), int(seed)
rd = []
for e in readers.split(','):
    d = e.rstrip('sw'); rd.append((int(d), 's' in e, 'w' in e))
k = len(rd)
cw = max(1, math.ceil(math.log2(n + 1)))
vw = cw + peek * w
o = []
o.append("""library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity tb is
end entity;

architecture sim of tb is
  signal clk, rst : std_logic := '0';
  signal done : boolean := false;
""")
o.append(f"  signal ins : std_logic_vector({w - 1} downto 0);\n  signal ins_valid, ins_ready : std_logic;\n")
for i, (r, ser, wh) in enumerate(rd):
    ow = w if ser else r * w
    o.append(f"  signal take{i}_valid, take{i}_ready, took{i}_valid, took{i}_ready, outs{i}_valid, outs{i}_ready : std_logic;\n")
    o.append(f"  signal outs{i} : std_logic_vector({ow - 1} downto 0);\n")
o.append(f"  signal cask_valid, cask_ready, cview_valid, cview_ready : std_logic;\n  signal cview : std_logic_vector({vw - 1} downto 0);\n")
o.append(f"  type q_t is array (0 to {4 * n + 8}) of std_logic_vector({w - 1} downto 0);\n")
o.append("begin\n")
pm = ["clk => clk", "rst => rst", "ins => ins", "ins_valid => ins_valid", "ins_ready => ins_ready"]
for i in range(k):
    pm += [f"take{i}_valid => take{i}_valid", f"take{i}_ready => take{i}_ready", f"took{i}_valid => took{i}_valid",
           f"took{i}_ready => took{i}_ready", f"outs{i} => outs{i}", f"outs{i}_valid => outs{i}_valid", f"outs{i}_ready => outs{i}_ready"]
pm += ["cask_valid => cask_valid", "cask_ready => cask_ready", "cview => cview", "cview_valid => cview_valid", "cview_ready => cview_ready"]
o.append("  u_dut : entity work.dut port map(" + ", ".join(pm) + ");\n")
o.append("  clk <= not clk after 5 ns when not done;\n")
o.append(f"""  stim : process
    variable s1 : positive := {seed + 1};
    variable s2 : positive := {seed * 7 + 3};
    variable rv : real;
    variable q : q_t;
    variable qn : natural := 0;          -- tokens in the model
    variable owe : natural := 0;         -- of them, owed to serial takes
""")
for i, (r, ser, wh) in enumerate(rd):
    if ser:
        o.append(f"    variable owe{i} : natural := 0;\n")
o.append(f"""    variable held : boolean := false;
    variable prev : std_logic_vector({vw - 1} downto 0);
    variable checked, landed, bad : natural := 0;
    variable pushed : boolean;
    variable pv : std_logic_vector({w - 1} downto 0);
    variable cnt0 : natural;
    impure function rnd(p : real) return std_logic is
    begin
      uniform(s1, s2, rv);
      if rv < p then return '1'; else return '0'; end if;
    end function;
    impure function rword return std_logic_vector is
      variable v : std_logic_vector({w - 1} downto 0);
    begin
      for b in v'range loop v(b) := rnd(0.5); end loop;
      return v;
    end function;
    procedure drop(m : natural) is
    begin
      for j in 0 to {4 * n + 7} loop
        if j + m <= {4 * n + 8} then q(j) := q(j + m); end if;
      end loop;
      qn := qn - m;
    end procedure;
  begin
    rst <= '1';
    ins_valid <= '0'; ins <= (others => '0');
    cask_valid <= '0'; cview_ready <= '0';
""")
for i in range(k):
    o.append(f"    take{i}_valid <= '0'; took{i}_ready <= '0'; outs{i}_ready <= '0';\n")
o.append(f"""    wait until rising_edge(clk); wait until rising_edge(clk);
    rst <= '0';
    for cyc in 0 to {cycles} loop
      -- inputs, right after the edge
      if ins_valid = '0' or ins_ready = '1' then ins_valid <= rnd(0.5); ins <= rword; end if;
""")
for i in range(k):
    o.append(f"      if take{i}_valid = '0' or take{i}_ready = '1' then take{i}_valid <= rnd(0.3); end if;\n")
    o.append(f"      outs{i}_ready <= rnd(0.7); took{i}_ready <= rnd(0.7);\n")
o.append("""      if cask_valid = '0' or cask_ready = '1' then cask_valid <= rnd(0.6); end if;
      cview_ready <= rnd(0.6);
      wait for 4 ns;
      -- the answer in this cycle, against the model as the last edge left it
      if held then
        if cview /= prev then
          bad := bad + 1;
          report "cycle " & integer'image(cyc) & ": a held answer changed" severity error;
        end if;
      else
""")
o.append(f"        if to_integer(unsigned(cview({cw - 1} downto 0))) /= qn - owe then\n")
o.append(f"""          bad := bad + 1;
          report "cycle " & integer'image(cyc) & ": answer count " & integer'image(to_integer(unsigned(cview({cw - 1} downto 0)))) & ", queue " & integer'image(qn - owe) severity error;
        end if;
""")
for t in range(peek):
    o.append(f"""        if owe + {t} < qn and cview({cw + (t + 1) * w - 1} downto {cw + t * w}) /= q(owe + {t}) then
          bad := bad + 1;
          report "cycle " & integer'image(cyc) & ": answer token {t} is not the queue's" severity error;
        end if;
""")
o.append("""        if pushed and qn - owe > cnt0 then landed := landed + 1; end if;
        checked := checked + 1;
      end if;
      held := cview_valid = '1' and cview_ready = '0';
      prev := cview;
      cnt0 := qn - owe;
      -- this cycle's transfers into the model
      pushed := ins_valid = '1' and ins_ready = '1';
      pv := ins;
""")
for i, (r, ser, wh) in enumerate(rd):
    if ser:
        o.append(f"""      if outs{i}_valid = '1' and outs{i}_ready = '1' then
        assert outs{i} = q(0) report "reader {i}: not the oldest token" severity error;
        drop(1);
        if take{i}_valid = '1' and take{i}_ready = '1' then owe{i} := {r - 1}; owe := owe + {r - 1};
        else owe{i} := owe{i} - 1; owe := owe - 1; end if;
      end if;
""")
    else:
        parts = " & ".join(f"q({t})" for t in reversed(range(r)))
        o.append(f"""      if outs{i}_valid = '1' and outs{i}_ready = '1' then
        assert outs{i} = {parts} report "reader {i}: not the oldest tokens" severity error;
        drop({r});
      end if;
""")
o.append("""      if pushed then q(qn) := pv; qn := qn + 1; end if;
      wait until rising_edge(clk);
    end loop;
""")
o.append(f"""    if bad = 0 then
      report "BENCH n={n} readers={readers} peek={peek}: {cycles} cycles, " & integer'image(checked) & " fresh answers the queue's, " & integer'image(landed) & " with a token that had just landed";
    else
      report "BENCH n={n} readers={readers} peek={peek}: " & integer'image(bad) & " answers not the queue's" severity failure;
    end if;
    done <= true;
    wait;
  end process;
end architecture;
""")
sys.stdout.write("".join(o))
