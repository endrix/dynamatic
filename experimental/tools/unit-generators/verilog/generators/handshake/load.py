from generators.support.signal_manager.utils import (
    ConcatLayout, generate_entity, create_internal_channel_decl,
    create_internal_vector_decl, generate_concat, generate_slice,
    generate_concat_and_handshake, generate_slice_and_handshake,
    generate_signal_wise_forwarding, instantiate, inner_code)
from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)

from generators.handshake.buffers.one_slot_break_r import generate_one_slot_break_r
from generators.handshake.buffers.fifo_break_dv import generate_fifo_break_dv


def _generate_load_without_extra_signals(name, params):
    addr_bitwidth = params["addr_bitwidth"]
    data_bitwidth = params["data_bitwidth"]

    return _generate_load(name, data_bitwidth, addr_bitwidth)


def _generate_load(name, data_bitwidth, addr_bitwidth):

    one_slot_break_r_address_name = name + "_one_slot_break_r_address"
    one_slot_break_r_address = generate_one_slot_break_r(
        one_slot_break_r_address_name, {"bitwidth": addr_bitwidth})

    one_slot_break_r_data_name = name + "_one_slot_break_r_data"
    one_slot_break_r_data = generate_one_slot_break_r(
        one_slot_break_r_data_name, {"bitwidth": data_bitwidth})

    load_body = f"""

// Module of Load
module {name} #(
  parameter data_bitwidth = {data_bitwidth},
  parameter addr_bitwidth = {addr_bitwidth}
)(
  input clk,
  input rst,
  // Address from Circuit Channel
  input  [{addr_bitwidth} - 1 : 0] addrIn,
  input  addrIn_valid,
  output addrIn_ready,
  // Address to Interface Channel
  output [{addr_bitwidth} - 1 : 0] addrOut,
  output addrOut_valid,
  input  addrOut_ready,
  // Data from Interface Channel
  input  [{data_bitwidth} - 1 : 0] dataFromMem,
  input  dataFromMem_valid,
  output dataFromMem_ready,
  // Data from Memory Channel
  output [{data_bitwidth} - 1 : 0] dataOut,
  output dataOut_valid,
  input  dataOut_ready
);
  {one_slot_break_r_address_name} addr_one_slot_break_r (
    .clk        (clk            ),
    .rst        (rst            ),
    .ins        (addrIn         ),
    .ins_valid  (addrIn_valid   ),
    .ins_ready  (addrIn_ready   ),
    .outs       (addrOut        ),
    .outs_valid (addrOut_valid  ),
    .outs_ready (addrOut_ready  )
  );

  {one_slot_break_r_data_name} data_one_slot_break_r (
    .clk        (clk                ),
    .rst        (rst                ),
    .ins        (dataFromMem        ),
    .ins_valid  (dataFromMem_valid  ),
    .ins_ready  (dataFromMem_ready  ),
    .outs       (dataOut            ),
    .outs_valid (dataOut_valid      ),
    .outs_ready (dataOut_ready      )
  );

endmodule
"""

    return one_slot_break_r_address + one_slot_break_r_data + load_body


def generate_load(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (its own, tools/unit-generators/vhdl/generators/handshake/load.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_load_signal_manager(name, params, extra_signals)
    return _generate_load_without_extra_signals(name, params)


def _generate_load_signal_manager(name, params, extra_signals):
    """The load without extra signals; the address's extra signals kept in
    a one-slot FIFO (fifo_break_dv of 1 slot: the memory controller's
    latency) from the address's transfer to the data's."""
    from generators.handshake.buffers.fifo_break_dv import generate_fifo_break_dv
    addr_bitwidth = params["addr_bitwidth"]
    data_bitwidth = params["data_bitwidth"]
    layout = ConcatLayout(extra_signals)
    fifo_name = f"{name}_fifo_break_dv"
    fifo = generate_fifo_break_dv(fifo_name, {"bitwidth": layout.total_bitwidth,
                                              "num_slots": 1})
    entity = generate_entity(
        name,
        [{"name": "addrIn", "bitwidth": addr_bitwidth, "extra_signals": extra_signals},
         {"name": "dataFromMem", "bitwidth": data_bitwidth, "extra_signals": {}}],
        [{"name": "addrOut", "bitwidth": addr_bitwidth, "extra_signals": {}},
         {"name": "dataOut", "bitwidth": data_bitwidth, "extra_signals": extra_signals}])
    decls = [create_internal_vector_decl("signals_pre_buffer", layout.total_bitwidth),
             create_internal_vector_decl("signals_post_buffer", layout.total_bitwidth),
             "wire transfer_in, transfer_out;"]
    assigns = ["assign transfer_in = addrIn_valid & addrIn_ready;",
               "assign transfer_out = dataOut_valid & dataOut_ready;"]
    assigns += generate_concat("addrIn", 0, "signals_pre_buffer", layout)
    assigns += generate_slice("signals_post_buffer", "dataOut", 0, layout)
    buff = f"""  {fifo_name} fifo_break_dv (
    .clk(clk),
    .rst(rst),
    .ins(signals_pre_buffer),
    .ins_valid(transfer_in),
    .ins_ready(),
    .outs(signals_post_buffer),
    .outs_valid(),
    .outs_ready(transfer_out)
  );"""
    inner = Inner("load", {"DATA_TYPE": data_bitwidth, "ADDR_TYPE": addr_bitwidth})
    inst = instantiate(inner, None, "inner", [
        ".addrIn(addrIn)", ".addrIn_valid(addrIn_valid)", ".addrIn_ready(addrIn_ready)",
        ".addrOut(addrOut)", ".addrOut_valid(addrOut_valid)", ".addrOut_ready(addrOut_ready)",
        ".dataFromMem(dataFromMem)", ".dataFromMem_valid(dataFromMem_valid)",
        ".dataFromMem_ready(dataFromMem_ready)",
        ".dataOut(dataOut)", ".dataOut_valid(dataOut_valid)", ".dataOut_ready(dataOut_ready)"])
    return fifo + "\n".join([entity, "  " + "\n  ".join(decls + assigns), buff, inst,
                             "endmodule\n"])
