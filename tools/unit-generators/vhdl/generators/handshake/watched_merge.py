from generators.handshake.buffers.one_slot_break_r import generate_one_slot_break_r


def generate_watched_merge(name, params):
    """`handshake.watched_merge` -- a merge that tells each writer when its
    token has left.

    SIZE inputs `ins(i)` of BITWIDTH bits (0: controls), one output `outs`,
    and one control `left<i>` an input. Input i's token passes to the output
    and a token leaves on `left<i>` in one cycle. It is a lazy fork of two
    on each input in front of a merge with no slot behind it, signal for
    signal, with no channel between the two:

      offer(i)       = ins_valid(i) and left<i> can be taken
      first(i)       = offer(i) and no offer below i   (a merge's selection)
      outs_valid     = some offer
      outs           = ins(i) of the first
      ins_ready(i)   = first(i) and outs_ready
      left<i>_valid  = first(i) and outs_ready

    So `outs_valid` reads the `left` readies, a `left<i>_valid` reads
    `outs_ready`, and a `left<i>_valid` reads its own ready.

    LEFT_SLOTS = 1: each `left<i>` leaves through a transparent slot (a
    one_slot_break_r), which holds it until it is taken; "can be taken" is
    then the slot's register, and input i's token passes whether or not
    `left<i>` is taken in that cycle. LEFT_SLOTS = 0: "can be taken" is
    `left<i>_ready` itself, and the unit holds nothing.
    """
    size = int(params["size"])
    bitwidth = int(params.get("bitwidth", 0))
    left_slots = int(params.get("left_slots", 0))
    if size < 1:
        raise ValueError(f"{name}: a watched merge of {size} inputs")
    if bitwidth < 0:
        raise ValueError(f"{name}: tokens of {bitwidth} bits")
    if left_slots not in (0, 1):
        raise ValueError(f"{name}: left_slots is 0 or 1, not {left_slots}")

    slot_name = f"{name}_left_slot"
    dependencies = ""
    if left_slots:
        dependencies = generate_one_slot_break_r(slot_name, {"bitwidth": 0})

    data = bitwidth > 0
    stages = max(1, (size - 1).bit_length())
    lefts = ";".join(f"""
    left{i}_valid : out std_logic;
    left{i}_ready : in  std_logic""" for i in range(size))
    data_ports_in = f"""
    ins       : in  data_array({size} - 1 downto 0)({bitwidth} - 1 downto 0);""" if data else ""
    data_ports_out = f"""
    outs       : out std_logic_vector({bitwidth} - 1 downto 0);""" if data else ""

    entity = f"""
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.types.all;

-- Entity of watched_merge
entity {name} is
  port (
    clk : in std_logic;
    rst : in std_logic;
    -- the writers' pushes{data_ports_in}
    ins_valid : in  std_logic_vector({size} - 1 downto 0);
    ins_ready : out std_logic_vector({size} - 1 downto 0);
    -- the port{data_ports_out}
    outs_valid : out std_logic;
    outs_ready : in  std_logic;
    -- each writer's watch: its push has left{lefts}
  );
end entity;
"""

    data_signals = f"""
  type masked_t is array (0 to {size} - 1) of std_logic_vector({bitwidth} - 1 downto 0);
  signal masked : masked_t;""" if data else ""
    data_logic = f"""
  -- the selected input's data: an AND-OR over the one-hot `first`
  gen_mask : for i in 0 to {size} - 1 generate
    masked(i) <= ins(i) when first(i) = '1' else (others => '0');
  end generate;
  process (masked)
    variable acc : std_logic_vector({bitwidth} - 1 downto 0);
  begin
    acc := (others => '0');
    for i in 0 to {size} - 1 loop
      acc := acc or masked(i);
    end loop;
    outs <= acc;
  end process;""" if data else ""
    if left_slots:
        watches = "".join(f"""
  left_slot{i} : entity work.{slot_name}(arch)
    port map(
      clk        => clk,
      rst        => rst,
      ins_valid  => take({i}),
      ins_ready  => room({i}),
      outs_valid => left{i}_valid,
      outs_ready => left{i}_ready
    );""" for i in range(size))
    else:
        watches = "".join(f"""
  left{i}_valid <= take({i});
  room({i}) <= left{i}_ready;""" for i in range(size))

    architecture = f"""
-- Architecture of watched_merge
--
-- A lazy fork on each input and a merge of the forks' first copies, with
-- no channel between them: an input offers when it is valid and its `left`
-- can be taken (`room`), the first offer wins (a parallel prefix OR, as the
-- merge's), and the winner's token, its `left` and the output's transfer
-- are one event (`take`).
architecture arch of {name} is
  constant STAGES : natural := {stages};
  type prefix_t is array (0 to STAGES) of std_logic_vector({size} - 1 downto 0);
  signal room   : std_logic_vector({size} - 1 downto 0);
  signal offer  : std_logic_vector({size} - 1 downto 0);
  signal before : prefix_t;
  signal first  : std_logic_vector({size} - 1 downto 0);
  signal take   : std_logic_vector({size} - 1 downto 0);{data_signals}
begin
  offer <= ins_valid and room;
  -- stage 0: what is strictly below each input, one step
  gen_stage0 : for i in 0 to {size} - 1 generate
    gen_low : if i = 0 generate
      before(0)(i) <= '0';
    end generate;
    gen_rest : if i > 0 generate
      before(0)(i) <= offer(i - 1);
    end generate;
  end generate;
  -- stage s: doubling the reach
  gen_stages : for s in 1 to STAGES generate
    gen_bits : for i in 0 to {size} - 1 generate
      gen_far : if i >= 2 ** (s - 1) generate
        before(s)(i) <= before(s - 1)(i) or before(s - 1)(i - 2 ** (s - 1));
      end generate;
      gen_near : if i < 2 ** (s - 1) generate
        before(s)(i) <= before(s - 1)(i);
      end generate;
    end generate;
  end generate;
  first      <= offer and not before(STAGES);{data_logic}
  outs_valid <= '1' when unsigned(offer) /= 0 else '0';
  take       <= first when outs_ready = '1' else (others => '0');
  ins_ready  <= take;
  -- the watches{watches}
end architecture;
"""
    return dependencies + entity + architecture
