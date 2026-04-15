library ieee;
use ieee.std_logic_1164.all;

package debug_types is
    type reg_array_t is array (0 to 31) of std_logic_vector(31 downto 0);
    type mem_array_t is array (0 to 32767) of std_logic_vector(7 downto 0);
end package;

package body debug_types is
end package body;