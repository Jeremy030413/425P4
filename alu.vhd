library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- this is the ALU
-- it does all the math + logic operations for the processor
-- also outputs a zero flag for things like branches
entity alu is
    port(
        a, b : in  std_logic_vector(31 downto 0);  -- inputs
        op   : in  std_logic_vector(3 downto 0);   -- tells ALU what to do
        res  : out std_logic_vector(31 downto 0);  -- result
        z    : out std_logic                       -- 1 if result is 0
    );
end alu;

architecture main of alu is
    -- temp signal to hold result before sending it out
    signal tmp : std_logic_vector(31 downto 0);
begin
    -- combinational logic, updates whenever inputs change
    process(a, b, op)
        -- using both signed and unsigned versions depending on operation
        variable s_a : signed(31 downto 0);
        variable s_b : signed(31 downto 0);
        variable u_a : unsigned(31 downto 0);
        variable u_b : unsigned(31 downto 0);

        -- shift amount comes from lower 5 bits of b (since 32-bit max shift)
        variable shf : integer;
    begin
        -- convert inputs once so we don?t keep casting everywhere
        s_a := signed(a);
        s_b := signed(b);
        u_a := unsigned(a);
        u_b := unsigned(b);
        shf := to_integer(u_b(4 downto 0));

        -- pick operation based on op code
        case op is
            when "0000" =>
                -- add
                tmp <= std_logic_vector(s_a + s_b);

            when "0001" =>
                -- subtract
                tmp <= std_logic_vector(s_a - s_b);

            when "0010" =>
                -- AND
                tmp <= a and b;

            when "0011" =>
                -- OR
                tmp <= a or b;

            when "0100" =>
                -- XOR
                tmp <= a xor b;

            when "0101" =>
                -- shift left (logical)
                tmp <= std_logic_vector(shift_left(u_a, shf));

            when "0110" =>
                -- shift right (logical)
                tmp <= std_logic_vector(shift_right(u_a, shf));

            when "0111" =>
                -- shift right (arithmetic, keeps sign)
                tmp <= std_logic_vector(shift_right(s_a, shf));

            when "1000" => 
                -- set less than (signed)
                if s_a < s_b then 
                    tmp <= x"00000001"; 
                else              
                    tmp <= x"00000000"; 
                end if;     

            when "1001" => 
                -- set less than (unsigned)
                if u_a < u_b then 
                    tmp <= x"00000001"; 
                else              
                    tmp <= x"00000000"; 
                end if;   

            when "1010" =>
                -- multiply (just keeping lower 32 bits)
                tmp <= std_logic_vector(resize(s_a * s_b, 32));

            when others =>
                -- default case
                tmp <= (others => '0');
        end case;
    end process;

    -- send result out
    res <= tmp;

    -- zero flag = 1 if result is all zeros
    z <= '1' when tmp = x"00000000" else '0';

end main;