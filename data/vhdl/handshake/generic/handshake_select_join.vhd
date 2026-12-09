-- The select that takes its three inputs together (hw.parameters
-- ANTITOKENS = 0): a join of the condition and both values, and the value
-- the condition chooses. It keeps no antitoken and no register: where the
-- value it does not choose comes late, the result waits for it, and every
-- input is taken in the cycle the result leaves. handshake_select is the
-- form that leaves without the value it does not choose.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity handshake_select_join is
  generic (
    DATA_TYPE : integer
  );
  port (
    clk, rst         : in  std_logic;
    condition        : in  std_logic_vector(0 downto 0);
    condition_valid  : in  std_logic;
    condition_ready  : out std_logic;
    trueValue        : in  std_logic_vector(DATA_TYPE - 1 downto 0);
    trueValue_valid  : in  std_logic;
    trueValue_ready  : out std_logic;
    falseValue       : in  std_logic_vector(DATA_TYPE - 1 downto 0);
    falseValue_valid : in  std_logic;
    falseValue_ready : out std_logic;
    result           : out std_logic_vector(DATA_TYPE - 1 downto 0);
    result_valid     : out std_logic;
    result_ready     : in  std_logic
  );
end entity;

architecture arch of handshake_select_join is
begin

  result_valid     <= condition_valid and trueValue_valid and falseValue_valid;
  condition_ready  <= trueValue_valid and falseValue_valid and result_ready;
  trueValue_ready  <= condition_valid and falseValue_valid and result_ready;
  falseValue_ready <= condition_valid and trueValue_valid and result_ready;

  result <= falseValue when (condition(0) = '0') else
            trueValue;

end architecture;
