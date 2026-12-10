-- arith_bitcast: the same bits read as another type of the same width (an
-- integer as a float, a float as an integer) on raw wires -- no valid, no
-- ready, nothing clocked, no logic: at the RTL every type is a bit vector,
-- so the cast is the wire itself. One generic entity for every width; `clk`
-- and `rst` are declared because every instance is handed them, and nothing
-- here reads them. Every data port is a vector, a one-bit one included
-- ("raw-vector-ports" in the RTL configuration).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity arith_bitcast is
  generic (
    DATA_WIDTH : integer
  );
  port (
    clk : in std_logic;
    rst : in std_logic;
    ins : in std_logic_vector(DATA_WIDTH - 1 downto 0);
    outs : out std_logic_vector(DATA_WIDTH - 1 downto 0)
  );
end entity;

architecture arch of arith_bitcast is
begin
  outs <= ins;
end architecture;
