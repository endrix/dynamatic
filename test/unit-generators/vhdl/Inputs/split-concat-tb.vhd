-- The test bench of split-concat-ghdl.mlir: `sp`, a handshake.split of an
-- 8-bit token into windows [0,3) [3,5) [5,8) [2,6), and `cc`, a
-- handshake.concat of three channels of 3, 2 and 3 bits, each under a random
-- environment (an LFSR a channel): the producers raise valid at random and
-- hold it, and its data, until the transfer; the consumers' readies are
-- random. Checked every cycle: each output keeps its valid and its data
-- until its transfer (the protocol), carries the window or the concatenation
-- of the token it is on, and the split takes a token only when its last
-- output does. Prints the counts at the end; any failure is an assertion.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb is
end entity;

architecture sim of tb is
  constant CYCLES : natural := 4000;
  type offs_t is array (0 to 3) of natural;
  constant OFF : offs_t := (0, 3, 5, 2);
  constant WID : offs_t := (3, 2, 3, 4);
  -- the k-th token a producer offers: a scramble of k and its seed
  function token(k : natural; seed : natural; w : natural) return std_logic_vector is
  begin
    return std_logic_vector(to_unsigned((k * 37 + seed * 11 + (k / 3) * 5) mod (2 ** w), w));
  end function;
  -- a 16-bit Galois LFSR step
  function step(s : unsigned(15 downto 0)) return unsigned is
  begin
    if s(0) = '1' then
      return ('0' & s(15 downto 1)) xor x"B400";
    end if;
    return '0' & s(15 downto 1);
  end function;

  signal clk : std_logic := '0';
  signal rst : std_logic := '1';

  -- the split
  signal sp_ins : std_logic_vector(7 downto 0);
  signal sp_ins_valid, sp_ins_ready : std_logic;
  signal o0 : std_logic_vector(2 downto 0);
  signal o1 : std_logic_vector(1 downto 0);
  signal o2 : std_logic_vector(2 downto 0);
  signal o3 : std_logic_vector(3 downto 0);
  signal ov, orr : std_logic_vector(3 downto 0);
  -- the concat
  signal c0, c2 : std_logic_vector(2 downto 0);
  signal c1 : std_logic_vector(1 downto 0);
  signal cv, cr : std_logic_vector(2 downto 0);
  signal cc_outs : std_logic_vector(7 downto 0);
  signal cc_valid, cc_ready : std_logic;
begin
  clk <= not clk after 5 ns;

  sp : entity work.sp
    port map(clk => clk, rst => rst,
             ins => sp_ins, ins_valid => sp_ins_valid, ins_ready => sp_ins_ready,
             outs0 => o0, outs0_valid => ov(0), outs0_ready => orr(0),
             outs1 => o1, outs1_valid => ov(1), outs1_ready => orr(1),
             outs2 => o2, outs2_valid => ov(2), outs2_ready => orr(2),
             outs3 => o3, outs3_valid => ov(3), outs3_ready => orr(3));

  cc : entity work.cc
    port map(clk => clk, rst => rst,
             ins0 => c0, ins0_valid => cv(0), ins0_ready => cr(0),
             ins1 => c1, ins1_valid => cv(1), ins1_ready => cr(1),
             ins2 => c2, ins2_valid => cv(2), ins2_ready => cr(2),
             outs => cc_outs, outs_valid => cc_valid, outs_ready => cc_ready);

  run : process
    variable lfsr : unsigned(15 downto 0) := x"ACE1";
    variable spk : natural := 0;                    -- tokens the split took
    variable outk : offs_t := (0, 0, 0, 0);         -- tokens each output gave
    variable ck : offs_t := (0, 0, 0, 0);           -- tokens each concat input gave
    variable cok : natural := 0;                    -- tokens the concat gave
    variable spv : std_logic := '0';
    variable cvv : std_logic_vector(2 downto 0) := "000";
    variable prev_ov : std_logic_vector(3 downto 0) := "0000";
    variable prev_or : std_logic_vector(3 downto 0) := "0000";
    variable prev_ccv, prev_ccr : std_logic := '0';
    variable prev_cc : std_logic_vector(7 downto 0);
    variable tok : std_logic_vector(7 downto 0);
    variable want : std_logic_vector(7 downto 0);
  begin
    sp_ins_valid <= '0'; cv <= "000"; orr <= "0000"; cc_ready <= '0';
    sp_ins <= (others => '0'); c0 <= (others => '0'); c1 <= (others => '0'); c2 <= (others => '0');
    wait until rising_edge(clk);
    wait until rising_edge(clk);
    rst <= '0';
    for cyc in 1 to CYCLES loop
      -- drive this cycle's inputs (after the edge)
      lfsr := step(lfsr); lfsr := step(lfsr); lfsr := step(lfsr);
      if spv = '0' and lfsr(0) = '1' then
        spv := '1';
      end if;
      sp_ins_valid <= spv;
      sp_ins <= token(spk, 1, 8);
      for i in 0 to 3 loop
        orr(i) <= lfsr(1 + i);
      end loop;
      for i in 0 to 2 loop
        if cvv(i) = '0' and lfsr(5 + i) = '1' then
          cvv(i) := '1';
        end if;
      end loop;
      cv <= cvv;
      c0 <= token(ck(0), 2, 3);
      c1 <= token(ck(1), 3, 2);
      c2 <= token(ck(2), 4, 3);
      cc_ready <= lfsr(9);
      wait for 1 ns;  -- the combinational answers settle
      -- the split's outputs
      for i in 0 to 3 loop
        if prev_ov(i) = '1' and prev_or(i) = '0' then
          assert ov(i) = '1' report "cycle " & integer'image(cyc) & ": split output " & integer'image(i) & " dropped its valid before its transfer" severity failure;
        end if;
        if ov(i) = '1' then
          tok := token(outk(i), 1, 8);
          case i is
            when 0 => assert o0 = tok(2 downto 0) report "cycle " & integer'image(cyc) & ": split output 0 data" severity failure;
            when 1 => assert o1 = tok(4 downto 3) report "cycle " & integer'image(cyc) & ": split output 1 data" severity failure;
            when 2 => assert o2 = tok(7 downto 5) report "cycle " & integer'image(cyc) & ": split output 2 data" severity failure;
            when others => assert o3 = tok(5 downto 2) report "cycle " & integer'image(cyc) & ": split output 3 data" severity failure;
          end case;
          assert outk(i) = spk report "cycle " & integer'image(cyc) & ": split output " & integer'image(i) & " offers a token the split has not" severity failure;
        end if;
      end loop;
      -- the concat's output
      if prev_ccv = '1' and prev_ccr = '0' then
        assert cc_valid = '1' and cc_outs = prev_cc report "cycle " & integer'image(cyc) & ": concat dropped its valid or changed its data before its transfer" severity failure;
      end if;
      if cc_valid = '1' then
        want := token(cok, 4, 3) & token(cok, 3, 2) & token(cok, 2, 3);
        assert cc_outs = want report "cycle " & integer'image(cyc) & ": concat data" severity failure;
        assert ck(0) = cok and ck(1) = cok and ck(2) = cok report "cycle " & integer'image(cyc) & ": concat valid on inputs of different tokens" severity failure;
      end if;
      for i in 0 to 2 loop
        if cv(i) = '1' and cr(i) = '1' then
          assert cc_valid = '1' and cc_ready = '1' report "cycle " & integer'image(cyc) & ": concat input " & integer'image(i) & " taken without the token" severity failure;
        end if;
      end loop;
      -- the transfers at the edge
      prev_ov := ov; prev_or := orr;
      prev_ccv := cc_valid; prev_ccr := cc_ready; prev_cc := cc_outs;
      for i in 0 to 3 loop
        if ov(i) = '1' and orr(i) = '1' then
          outk(i) := outk(i) + 1;
        end if;
      end loop;
      if sp_ins_valid = '1' and sp_ins_ready = '1' then
        for i in 0 to 3 loop
          assert outk(i) = spk + 1 report "cycle " & integer'image(cyc) & ": split took its token before output " & integer'image(i) & " did" severity failure;
        end loop;
        spk := spk + 1;
        spv := '0';
      end if;
      if cc_valid = '1' and cc_ready = '1' then
        cok := cok + 1;
      end if;
      for i in 0 to 2 loop
        if cv(i) = '1' and cr(i) = '1' then
          ck(i) := ck(i) + 1;
          cvv(i) := '0';
        end if;
      end loop;
      wait until rising_edge(clk);
    end loop;
    assert spk > 100 and cok > 100 report "too few tokens" severity failure;
    report "split: " & integer'image(spk) & " tokens, concat: " & integer'image(cok) & " tokens, " & integer'image(CYCLES) & " cycles as expected";
    std.env.finish;
  end process;
end architecture;
