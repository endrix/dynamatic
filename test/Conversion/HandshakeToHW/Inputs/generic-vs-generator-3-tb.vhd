-- The generic muxes and control merges of
-- data/vhdl/handshake/generic in lockstep with the units their generators
-- write at the same parameters (entities gen_mux, gen_mux_bare, gen_mux_ctl,
-- gen_mux_ctl_bare, gen_cmerge, gen_cmerge_ctl), used by generic-vs-generator-3-ghdl.mlir: the same
-- random valid, ready and data at every cycle, a reset now and then, every
-- output compared before and after each clock edge. The generic entity is
-- the generator's logic, and this is what keeps the two from drifting apart.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.types.all;

entity tb is
  generic (
    SIZE   : positive := 3;  -- inputs of the muxes and control merges
    W      : positive := 8;  -- data width of the muxes and control merges
    SLOT   : positive := 1;  -- the TEHB of the muxes that keep their slot
    IW     : positive := 2;  -- width of the mux's select and the control merge's index
    CYCLES : positive := 3000
  );
end entity;

architecture sim of tb is
  subtype word is std_logic_vector(W - 1 downto 0);
  subtype bits is std_logic_vector(SIZE - 1 downto 0);
  subtype idx is std_logic_vector(IW - 1 downto 0);
  signal clk : std_logic := '0';
  signal rst : std_logic := '1';
  -- stimulus, shared by the units
  signal ins                   : data_array(SIZE - 1 downto 0)(W - 1 downto 0) := (others => (others => '0'));
  signal ins_valid             : bits      := (others => '0');
  signal sel                   : idx       := (others => '0');
  signal sel_valid, outs_ready : std_logic := '0';
  signal index_ready           : std_logic := '0';
  -- mux, with and without its slot, with and without data
  signal gm_o, hm_o, gb_o, hb_o                         : word;
  signal gm_r, hm_r, gb_r, hb_r, gc_r, hc_r, gd_r, hd_r : bits;
  signal gm_v, hm_v, gb_v, hb_v, gc_v, hc_v, gd_v, hd_v : std_logic;
  signal gm_s, hm_s, gb_s, hb_s, gc_s, hc_s, gd_s, hd_s : std_logic;
  -- control merge, with and without data
  signal gx_o, hx_o                     : word;
  signal gx_i, hx_i, gy_i, hy_i         : idx;
  signal gx_r, hx_r, gy_r, hy_r         : bits;
  signal gx_v, hx_v, gy_v, hy_v         : std_logic;
  signal gx_iv, hx_iv, gy_iv, hy_iv     : std_logic;
begin
  g_mux : entity work.gen_mux
    port map(clk => clk, rst => rst, ins => ins, ins_valid => ins_valid, ins_ready => gm_r,
             index => sel, index_valid => sel_valid, index_ready => gm_s,
             outs => gm_o, outs_valid => gm_v, outs_ready => outs_ready);
  h_mux : entity work.handshake_mux(arch) generic map(SIZE, W, IW, SLOT)
    port map(clk => clk, rst => rst, ins => ins, ins_valid => ins_valid, ins_ready => hm_r,
             index => sel, index_valid => sel_valid, index_ready => hm_s,
             outs => hm_o, outs_valid => hm_v, outs_ready => outs_ready);
  g_bare : entity work.gen_mux_bare
    port map(clk => clk, rst => rst, ins => ins, ins_valid => ins_valid, ins_ready => gb_r,
             index => sel, index_valid => sel_valid, index_ready => gb_s,
             outs => gb_o, outs_valid => gb_v, outs_ready => outs_ready);
  h_bare : entity work.handshake_mux(arch) generic map(SIZE, W, IW, 0)
    port map(clk => clk, rst => rst, ins => ins, ins_valid => ins_valid, ins_ready => hb_r,
             index => sel, index_valid => sel_valid, index_ready => hb_s,
             outs => hb_o, outs_valid => hb_v, outs_ready => outs_ready);
  g_ctl : entity work.gen_mux_ctl
    port map(clk => clk, rst => rst, ins_valid => ins_valid, ins_ready => gc_r,
             index => sel, index_valid => sel_valid, index_ready => gc_s,
             outs_valid => gc_v, outs_ready => outs_ready);
  h_ctl : entity work.handshake_mux_dataless(arch) generic map(SIZE, IW, SLOT)
    port map(clk => clk, rst => rst, ins_valid => ins_valid, ins_ready => hc_r,
             index => sel, index_valid => sel_valid, index_ready => hc_s,
             outs_valid => hc_v, outs_ready => outs_ready);
  g_ctl_bare : entity work.gen_mux_ctl_bare
    port map(clk => clk, rst => rst, ins_valid => ins_valid, ins_ready => gd_r,
             index => sel, index_valid => sel_valid, index_ready => gd_s,
             outs_valid => gd_v, outs_ready => outs_ready);
  h_ctl_bare : entity work.handshake_mux_dataless(arch) generic map(SIZE, IW, 0)
    port map(clk => clk, rst => rst, ins_valid => ins_valid, ins_ready => hd_r,
             index => sel, index_valid => sel_valid, index_ready => hd_s,
             outs_valid => hd_v, outs_ready => outs_ready);

  g_cmerge : entity work.gen_cmerge
    port map(clk => clk, rst => rst, ins => ins, ins_valid => ins_valid, ins_ready => gx_r,
             outs => gx_o, outs_valid => gx_v, outs_ready => outs_ready,
             index => gx_i, index_valid => gx_iv, index_ready => index_ready);
  h_cmerge : entity work.handshake_control_merge(arch) generic map(SIZE, W, IW)
    port map(clk => clk, rst => rst, ins => ins, ins_valid => ins_valid, ins_ready => hx_r,
             outs => hx_o, outs_valid => hx_v, outs_ready => outs_ready,
             index => hx_i, index_valid => hx_iv, index_ready => index_ready);
  g_cmerge_ctl : entity work.gen_cmerge_ctl
    port map(clk => clk, rst => rst, ins_valid => ins_valid, ins_ready => gy_r,
             outs_valid => gy_v, outs_ready => outs_ready,
             index => gy_i, index_valid => gy_iv, index_ready => index_ready);
  h_cmerge_ctl : entity work.handshake_control_merge_dataless(arch) generic map(SIZE, IW)
    port map(clk => clk, rst => rst, ins_valid => ins_valid, ins_ready => hy_r,
             outs_valid => hy_v, outs_ready => outs_ready,
             index => hy_i, index_valid => hy_iv, index_ready => index_ready);

  process
    variable lfsr : unsigned(62 downto 0) := to_unsigned(12345, 63);
    variable compared, muxed, merged : natural := 0;
    variable dense : boolean;

    procedure step is
    begin
      for i in 1 to 63 loop
        lfsr := lfsr(61 downto 0) & (lfsr(62) xor lfsr(61));
      end loop;
    end procedure;

    -- A W-bit word of fresh bits (W may be above 63).
    impure function fresh return word is
      variable res : word;
    begin
      for i in 0 to W - 1 loop
        if i mod 60 = 0 then
          step;
        end if;
        res(i) := lfsr(i mod 60);
      end loop;
      return res;
    end function;

    procedure compare is
    begin
      assert gm_o = hm_o and gm_r = hm_r and gm_v = hm_v and gm_s = hm_s
        report "the mux differs from its generator's at step " & integer'image(compared)
        severity failure;
      assert gb_o = hb_o and gb_r = hb_r and gb_v = hb_v and gb_s = hb_s
        report "the mux without a slot differs from its generator's at step " & integer'image(compared)
        severity failure;
      assert gc_r = hc_r and gc_v = hc_v and gc_s = hc_s
        report "the mux without data differs from its generator's at step " & integer'image(compared)
        severity failure;
      assert gd_r = hd_r and gd_v = hd_v and gd_s = hd_s
        report "the mux without data or a slot differs from its generator's at step " & integer'image(compared)
        severity failure;
      assert gx_o = hx_o and gx_i = hx_i and gx_r = hx_r and gx_v = hx_v and gx_iv = hx_iv
        report "the control merge differs from its generator's at step " & integer'image(compared)
        severity failure;
      assert gy_i = hy_i and gy_r = hy_r and gy_v = hy_v and gy_iv = hy_iv
        report "the control merge without data differs from its generator's at step " & integer'image(compared)
        severity failure;
      compared := compared + 1;
    end procedure;
  begin
    for c in 0 to CYCLES loop
      -- Dense valids for a stretch, sparse for the next: a control merge's
      -- arbiter sees several inputs on the first, one alone on the second.
      dense := (c / 64) mod 2 = 0;
      for i in 0 to SIZE - 1 loop
        ins(i) <= fresh;
        step;
        if dense then
          ins_valid(i) <= lfsr(0) or lfsr(1);
        else
          ins_valid(i) <= lfsr(0) and lfsr(1);
        end if;
      end loop;
      -- the select: any value of its width, one of the inputs most of the time
      step;
      if lfsr(3 downto 0) = "0000" then
        sel <= std_logic_vector(resize(lfsr(40 downto 10), IW));
      else
        sel <= std_logic_vector(to_unsigned(to_integer(lfsr(30 downto 10)) mod SIZE, IW));
      end if;
      sel_valid   <= lfsr(4) or lfsr(5);
      outs_ready  <= lfsr(6) or lfsr(7);
      index_ready <= lfsr(8) or lfsr(9);
      -- a reset at the start and now and then
      if c < 2 or c mod 509 = 508 then
        rst <= '1';
      else
        rst <= '0';
      end if;
      wait for 4 ns;
      if c >= 2 then
        compare;
        if rst = '0' and gm_v = '1' and outs_ready = '1' then
          muxed := muxed + 1;
        end if;
        if rst = '0' and gx_v = '1' and outs_ready = '1' then
          merged := merged + 1;
        end if;
      end if;
      clk <= '1';
      wait for 1 ns;
      if c >= 2 then
        compare;
      end if;
      wait for 4 ns;
      clk <= '0';
      wait for 1 ns;
    end loop;
    -- the run was not idle: the mux and the control merge passed tokens
    assert muxed > CYCLES / 16 and merged > CYCLES / 16
      report "the stimulus was idle: " & integer'image(muxed) & " tokens through the mux, "
             & integer'image(merged) & " through the control merge"
      severity failure;
    report "equal to the generator's over " & integer'image(compared) & " comparisons";
    wait;
  end process;
end architecture;
