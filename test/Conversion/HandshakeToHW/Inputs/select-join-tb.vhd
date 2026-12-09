-- The two forms of a select, driven alike (select-join.mlir): the condition
-- and the true value come first, the false value four cycles later, and the
-- result's consumer is always ready.
--   early    (Dynamatic's form): the result leaves with the condition and
--            the value it chooses; the other value is taken when it comes.
--   together (ANTITOKENS = 0): the result leaves in the cycle the third
--            input comes, and every input is taken in that cycle.
library ieee;
use ieee.std_logic_1164.all;

entity tb is
end entity;

architecture sim of tb is
  signal clk : std_logic := '0';
  signal rst : std_logic := '1';
  signal stop : boolean := false;
  signal c_valid, a_valid, b_valid : std_logic := '0';
  signal d_valid, e_valid, f_valid : std_logic := '0';
  signal c_ready, a_ready, b_ready, d_ready, e_ready, f_ready : std_logic;
  signal early, together : std_logic_vector(11 downto 0);
  signal early_valid, together_valid : std_logic;
  signal cycle : integer := 0;
  signal early_at, together_at, b_at, e_at, f_at, d_at : integer := -1;
begin
  clk <= not clk after 5 ns when not stop;

  dut : entity work.seljoin
    port map (
      c => "1", c_valid => c_valid, c_ready => c_ready,
      a => x"0AA", a_valid => a_valid, a_ready => a_ready,
      b => x"0BB", b_valid => b_valid, b_ready => b_ready,
      d => "1", d_valid => d_valid, d_ready => d_ready,
      e => x"0AA", e_valid => e_valid, e_ready => e_ready,
      f => x"0BB", f_valid => f_valid, f_ready => f_ready,
      clk => clk, rst => rst,
      early => early, early_valid => early_valid, early_ready => '1',
      together => together, together_valid => together_valid, together_ready => '1'
    );

  -- each input is offered until it is taken
  drive : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '0' then
        cycle <= cycle + 1;
        if c_valid = '1' and c_ready = '1' then c_valid <= '0'; end if;
        if a_valid = '1' and a_ready = '1' then a_valid <= '0'; end if;
        if b_valid = '1' and b_ready = '1' then b_valid <= '0'; b_at <= cycle; end if;
        if d_valid = '1' and d_ready = '1' then d_valid <= '0'; d_at <= cycle; end if;
        if e_valid = '1' and e_ready = '1' then e_valid <= '0'; e_at <= cycle; end if;
        if f_valid = '1' and f_ready = '1' then f_valid <= '0'; f_at <= cycle; end if;
        if early_valid = '1' and early_at < 0 then
          early_at <= cycle;
          assert early = x"0AA" report "early: wrong value" severity failure;
        end if;
        if together_valid = '1' and together_at < 0 then
          together_at <= cycle;
          assert together = x"0AA" report "together: wrong value" severity failure;
        end if;
        if cycle = 1 then
          c_valid <= '1'; a_valid <= '1'; d_valid <= '1'; e_valid <= '1';
        end if;
        if cycle = 5 then
          b_valid <= '1'; f_valid <= '1';
        end if;
      end if;
    end if;
  end process;

  main : process
  begin
    wait for 12 ns;
    rst <= '0';
    wait for 200 ns;
    report "early: result in cycle " & integer'image(early_at)
      & ", the value it does not choose taken in cycle " & integer'image(b_at);
    report "together: result in cycle " & integer'image(together_at)
      & ", inputs taken in cycles " & integer'image(d_at) & " "
      & integer'image(e_at) & " " & integer'image(f_at);
    stop <= true;
    wait;
  end process;
end architecture;
