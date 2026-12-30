// RUN: %export-vhdl
// RUN: FileCheck %s -input-file %t/test.vhd

// The address and data ports of memories are vectors even if they have one bit.
// The array may have a name that contains the name of such a port.

module {
  // CHECK-LABEL: entity test is
  // CHECK:         x_loadData_din0 : in std_logic_vector(0 downto 0);
  // CHECK:         x_loadData_ce0 : out std_logic;
  // CHECK:         x_loadData_address0 : out std_logic_vector(0 downto 0);
  // CHECK:         x_loadData_dout0 : out std_logic_vector(0 downto 0)
  // CHECK-LABEL: architecture behavioral of test is
  // CHECK:         signal ram_loadData : std_logic_vector(0 downto 0);
  hw.module @test(in %x_loadData_din0 : i1, in %loadEn : i1, in %storeEn : i1, in %addr_storeAddr : i1, in %clk : i1, in %rst : i1, out x_loadData_ce0 : i1, out x_loadData_address0 : i1, out x_loadData_dout0 : i1) {
    %ram.loadData = hw.instance "ram" @handshake_ram_0(loadEn: %loadEn: i1, loadAddr: %addr_storeAddr: i1, storeEn: %storeEn: i1, storeAddr: %addr_storeAddr: i1, storeData: %x_loadData_din0: i1, clk: %clk: i1, rst: %rst: i1) -> (loadData: i1)
    hw.output %loadEn, %addr_storeAddr, %ram.loadData : i1, i1, i1
  }

  hw.module.extern @handshake_ram_0(in %loadEn : i1, in %loadAddr : i1, in %storeEn : i1, in %storeAddr : i1, in %storeData : i1, in %clk : i1, in %rst : i1, out loadData : i1) attributes {hw.name = "handshake.ram", hw.parameters = {ADDR_WIDTH = 1 : ui32, DATA_WIDTH = 1 : ui32, INITIAL_VALUES = "0,1", SIZE = 2 : ui32}}
}
