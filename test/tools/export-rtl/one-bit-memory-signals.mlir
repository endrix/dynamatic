// RUN: rm -rf %t && split-file %s %t
// RUN: export-rtl %t/hw.mlir %t/rtl %t/config.json --dynamatic-path %S/../../.. --hdl vhdl
// RUN: FileCheck %s --input-file=%t/rtl/test.vhd

// The address and data signals of a memory are vectors at one bit too, as its
// unit declares them. The port's name tells them, not the instance's in front
// of it: the enable of a memory named after an address is a wire.

// CHECK-DAG: signal the_loadAddr_loadEn : std_logic;
// CHECK-DAG: signal the_loadAddr_storeEn : std_logic;
// CHECK-DAG: signal the_loadAddr_loadAddr : std_logic_vector(0 downto 0);
// CHECK-DAG: signal the_loadAddr_storeData : std_logic_vector(0 downto 0);
// CHECK-DAG: signal ram0_loadData : std_logic_vector(0 downto 0);

// So are those of an external memory's interface.

// CHECK-DAG: mem_din0 : in std_logic_vector(0 downto 0);
// CHECK-DAG: mem_dout0 : out std_logic_vector(0 downto 0)

//--- config.json
[
  {
    "name": "handshake.ram",
    "parameters": [
      { "name": "SIZE", "type": "unsigned" },
      { "name": "INITIAL_VALUES", "type": "string" }
    ],
    "generator": "touch $OUTPUT_DIR/$MODULE_NAME.vhd"
  }
]

//--- hw.mlir
hw.module @test(in %mem_din0 : i1, in %clk : i1, in %rst : i1, out loadData : i1, out mem_dout0 : i1) {
  %the_loadAddr:5 = hw.instance "the_loadAddr" @wires(clk: %clk: i1, rst: %rst: i1) -> (loadEn: i1, loadAddr: i1, storeEn: i1, storeAddr: i1, storeData: i1)
  %ram0.loadData = hw.instance "ram0" @handshake_ram_0(loadEn: %the_loadAddr#0: i1, loadAddr: %the_loadAddr#1: i1, storeEn: %the_loadAddr#2: i1, storeAddr: %the_loadAddr#3: i1, storeData: %the_loadAddr#4: i1, clk: %clk: i1, rst: %rst: i1) -> (loadData: i1)
  hw.output %ram0.loadData, %mem_din0 : i1, i1
}
hw.module @wires(in %clk : i1, in %rst : i1, out loadEn : i1, out loadAddr : i1, out storeEn : i1, out storeAddr : i1, out storeData : i1) {
  hw.output %clk, %clk, %clk, %clk, %clk : i1, i1, i1, i1, i1
}
hw.module.extern @handshake_ram_0(in %loadEn : i1, in %loadAddr : i1, in %storeEn : i1, in %storeAddr : i1, in %storeData : i1, in %clk : i1, in %rst : i1, out loadData : i1) attributes {hw.name = "handshake.ram", hw.parameters = {ADDR_WIDTH = 1 : ui32, DATA_WIDTH = 1 : ui32, INITIAL_VALUES = "0,0", SIZE = 2 : ui32}}
