from generators.support.signal_manager.utils import (
    ConcatLayout, generate_entity, create_internal_channel_decl,
    create_internal_vector_decl, generate_concat, generate_slice,
    generate_concat_and_handshake, generate_slice_and_handshake,
    generate_signal_wise_forwarding, instantiate, inner_code)
from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)


def _generate_store_without_extra_signals(name, params):
    data_bitwidth = params["data_bitwidth"]
    addr_bitwidth = params["addr_bitwidth"]

    return _generate_store(name, data_bitwidth, addr_bitwidth)


def _generate_store(name, data_bitwidth, addr_bitwidth):
    return f"""
// Module of Store
module {name}(
  input  clk,
  input  rst,
  // Data from Circuit Channel
  input  [{data_bitwidth} - 1 : 0] dataIn,
  input  dataIn_valid,
  output dataIn_ready,
  // Address from Circuit Channel
  input  [{addr_bitwidth} - 1 : 0] addrIn,
  input  addrIn_valid,
  output addrIn_ready,
  // Data to Interface Channel
  output [{data_bitwidth} - 1 : 0] dataToMem,
  output dataToMem_valid,
  input  dataToMem_ready,
  // Address to Interface Channel
  output [{addr_bitwidth} - 1 : 0] addrOut,
  output addrOut_valid,
  input  addrOut_ready 
);

  // Data assignment
  assign dataToMem = dataIn;
  assign dataToMem_valid = dataIn_valid;
  assign dataIn_ready = dataToMem_ready;

  // Address assignment
  assign addrOut = addrIn;
  assign addrOut_valid = addrIn_valid;
  assign addrIn_ready = addrOut_ready;

endmodule
"""


def generate_store(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (its own, tools/unit-generators/vhdl/generators/handshake/store.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_store_signal_manager(name, params, extra_signals)
    return _generate_store_without_extra_signals(name, params)


def _generate_store_signal_manager(name, params, extra_signals):
    """The store without extra signals: they end here (the memory takes
    none)."""
    addr_bitwidth = params["addr_bitwidth"]
    data_bitwidth = params["data_bitwidth"]
    entity = generate_entity(
        name,
        [{"name": "dataIn", "bitwidth": data_bitwidth, "extra_signals": extra_signals},
         {"name": "addrIn", "bitwidth": addr_bitwidth, "extra_signals": extra_signals}],
        [{"name": "dataToMem", "bitwidth": data_bitwidth, "extra_signals": {}},
         {"name": "addrOut", "bitwidth": addr_bitwidth, "extra_signals": {}}])
    inner = Inner("store", {"DATA_TYPE": data_bitwidth, "ADDR_TYPE": addr_bitwidth})
    inst = instantiate(inner, None, "inner", [
        ".dataIn(dataIn)", ".dataIn_valid(dataIn_valid)", ".dataIn_ready(dataIn_ready)",
        ".addrIn(addrIn)", ".addrIn_valid(addrIn_valid)", ".addrIn_ready(addrIn_ready)",
        ".dataToMem(dataToMem)", ".dataToMem_valid(dataToMem_valid)",
        ".dataToMem_ready(dataToMem_ready)",
        ".addrOut(addrOut)", ".addrOut_valid(addrOut_valid)", ".addrOut_ready(addrOut_ready)"])
    return "\n".join([entity, inst, "endmodule\n"])
