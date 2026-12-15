`timescale 1ns/1ps
// The eager fork: each output takes the token of `ins` at its own time, and
// `ins` is taken in the cycle the last output takes it. The VHDL unit's two
// forms (data/vhdl/handshake/dataless/fork.vhd, whose text says why): with
// one or two outputs, or PHASE_FORM = 0, one register an output
// (eager_fork_register_block), all set again by the token's completion;
// from three outputs on with PHASE_FORM /= 0, transmit(i) stored against a
// phase, transmit(i) = emitted(i) xor phase, the completion flipping the
// phase. The two are one unit at their ports.
module fork_dataless #(
	parameter SIZE = 2,
	parameter PHASE_FORM = 1
)(
	input  clk,
	input  rst,
  // Input Channel
	input  ins_valid,
  output ins_ready,
  // Output Channel
  output [SIZE - 1 : 0] outs_valid,
	input  [SIZE - 1: 0] outs_ready
);
	localparam PHASE_MIN = 3;

	generate
		if (SIZE < PHASE_MIN || PHASE_FORM == 0) begin : gen_plain
			// Internal Signal Definition
			wire [SIZE - 1 : 0] blockStopArray;
			wire anyBlockStop;
			wire backpressure;

			or_n #(
				.SIZE(SIZE)
			) anyBlockFull (
				.ins  (blockStopArray),
				.outs (anyBlockStop  )
			);

			assign ins_ready = ~anyBlockStop;
			assign backpressure = ins_valid & anyBlockStop;

			genvar gen;
			for (gen = SIZE - 1; gen >= 0; gen = gen - 1) begin: regBlock
				eager_fork_register_block regblock (
					.clk 			    (clk				        ),
					.rst 			    (rst				        ),
					.ins_valid 		(ins_valid			    ),
					.outs_ready 	(outs_ready[gen]	  ),
					.backpressure (backpressure		    ),
					.outs_valid 	(outs_valid[gen]	  ),
					.blockStop 		(blockStopArray[gen])
				);
			end
		end else begin : gen_phase
			reg phase;
			reg [SIZE - 1 : 0] emitted;
			wire [SIZE - 1 : 0] transmit, blockStop;
			wire anyBlockStop, complete;
			integer i;

			assign transmit = emitted ^ {SIZE{phase}};
			assign blockStop = transmit & ~outs_ready;
			assign anyBlockStop = |blockStop;
			assign ins_ready = ~anyBlockStop;
			assign outs_valid = transmit & {SIZE{ins_valid}};
			assign complete = ins_valid & ~anyBlockStop;

			always @(posedge clk) begin
				if (rst) begin
					phase <= 1'b0;
					emitted <= {SIZE{1'b1}};
				end else begin
					phase <= phase ^ complete;
					for (i = 0; i < SIZE; i = i + 1) begin
						if (!ins_valid)
							emitted[i] <= ~phase;
						else if (transmit[i] & outs_ready[i])
							emitted[i] <= phase;
					end
				end
			end
		end
	endgenerate

endmodule
