library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.debug_types.all;

entity registers is
    port(
        clk          : in  std_logic;
        write_enable : in  std_logic;
        addr1, addr2 : in  std_logic_vector(4 downto 0);
        write_addr   : in  std_logic_vector(4 downto 0);
        write_data   : in  std_logic_vector(31 downto 0);
        read1, read2 : out std_logic_vector(31 downto 0);
        dump_regs    : out reg_array_t
    );
end registers;

architecture structure of registers is
    signal registers : reg_array_t := (others => (others => '0'));
begin

    -- Synchronous write
    process(clk)
    begin
        if rising_edge(clk) then
            if write_enable = '1' and write_addr /= "00000" then
                registers(to_integer(unsigned(write_addr))) <= write_data;
            end if;
        end if;
    end process;

    -- Asynchronous read with WB-to-ID bypass
    -- If WB is writing the same register that ID is reading this cycle,
    -- return write_data directly instead of the old register value.
    read1 <= (others => '0') when addr1 = "00000" else
             write_data when (write_enable = '1' and write_addr = addr1 and write_addr /= "00000") else
             registers(to_integer(unsigned(addr1)));

    read2 <= (others => '0') when addr2 = "00000" else
             write_data when (write_enable = '1' and write_addr = addr2 and write_addr /= "00000") else
             registers(to_integer(unsigned(addr2)));

    dump_regs <= registers;

end structure;