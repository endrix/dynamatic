from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)
from generators.handshake.buffers.fifo_break_dv import generate_fifo_break_dv
from generators.handshake.buffers.fifo_break_none import generate_fifo_break_none
from generators.handshake.buffers.one_slot_break_dv import generate_one_slot_break_dv
from generators.handshake.buffers.one_slot_break_r import generate_one_slot_break_r
from generators.handshake.buffers.one_slot_break_dvr import generate_one_slot_break_dvr
from generators.handshake.buffers.shift_reg_break_dv import generate_shift_reg_break_dv
from generators.handshake.buffers.counter_buffer import generate_counter_buffer

from generators.support.utils import try_enum_cast

from enum import Enum


class BufferType(Enum):
    ONE_SLOT_BREAK_DV = "ONE_SLOT_BREAK_DV"
    ONE_SLOT_BREAK_R = "ONE_SLOT_BREAK_R"
    FIFO_BREAK_NONE = "FIFO_BREAK_NONE"
    FIFO_BREAK_DV = "FIFO_BREAK_DV"
    ONE_SLOT_BREAK_DVR = "ONE_SLOT_BREAK_DVR"
    SHIFT_REG_BREAK_DV = "SHIFT_REG_BREAK_DV"
    COUNTER_BUFFER = "COUNTER_BUFFER"


def _generate_buffer_without_extra_signals(name, params):

    buffer_type = try_enum_cast(params["buffer_type"], BufferType)

    match buffer_type:
        case BufferType.ONE_SLOT_BREAK_R:
            return generate_one_slot_break_r(name, params)
        case BufferType.FIFO_BREAK_NONE:
            return generate_fifo_break_none(name, params)
        case BufferType.ONE_SLOT_BREAK_DV:
            return generate_one_slot_break_dv(name, params)
        case BufferType.FIFO_BREAK_DV:
            return generate_fifo_break_dv(name, params)
        case BufferType.ONE_SLOT_BREAK_DVR:
            return generate_one_slot_break_dvr(name, params)
        case BufferType.SHIFT_REG_BREAK_DV:
            return generate_shift_reg_break_dv(name, params)
        case BufferType.COUNTER_BUFFER:
            return generate_counter_buffer(name, params)
        case _:
            raise ValueError(f"Unhandled buffer type: {buffer_type}")


def generate_valid_propagation_buffer(name, latency):
    if latency == 1:
        return generate_one_slot_break_dv(name, {"bitwidth": 0})
    else:
        return generate_shift_reg_break_dv(name, {"bitwidth": 0, "num_slots": latency})


def generate_buffer(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (concat, tools/unit-generators/vhdl/generators/handshake/buffer.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_buffer_signal_manager(name, params, extra_signals)
    return _generate_buffer_without_extra_signals(name, params)


# The module of each buffer type, the configuration's for a channel without
# extra signals (the counter buffer has none: its generator's code)
_BUFFER_MODULES = {
    "ONE_SLOT_BREAK_DV": lambda w, n: Inner("oehb", {"DATA_TYPE": w}),
    "ONE_SLOT_BREAK_R": lambda w, n: Inner("tehb", {"DATA_TYPE": w}),
    "FIFO_BREAK_NONE": lambda w, n: Inner("tfifo", {"NUM_SLOTS": n, "DATA_TYPE": w}),
    "FIFO_BREAK_DV": lambda w, n: Inner("elastic_fifo_inner", {"NUM_SLOTS": n, "DATA_TYPE": w}),
    "ONE_SLOT_BREAK_DVR": lambda w, n: Inner("one_slot_break_dvr", {"DATA_TYPE": w}),
    "SHIFT_REG_BREAK_DV": lambda w, n: Inner("shift_reg_break_dv", {"NUM_SLOTS": n, "DATA_TYPE": w}),
}


def _generate_buffer_signal_manager(name, params, extra_signals):
    bitwidth = params["bitwidth"]
    num_slots = params["num_slots"]
    buffer_type = str(params["buffer_type"])
    width = bitwidth + get_concat_extra_signals_bitwidth(extra_signals)
    if buffer_type == "COUNTER_BUFFER":
        def inner(inner_name):
            return _generate_buffer_without_extra_signals(
                inner_name, {**params, "bitwidth": width, "extra_signals": {}})
    elif buffer_type in _BUFFER_MODULES:
        module = _BUFFER_MODULES[buffer_type](width, num_slots)

        def inner(_):
            return module
    else:
        raise ValueError(f"Unhandled buffer type: {buffer_type}")
    return generate_concat_signal_manager(
        name,
        [{"name": "ins", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        [{"name": "outs", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        extra_signals, inner)
