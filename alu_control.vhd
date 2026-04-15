library ieee;
use ieee.std_logic_1164.all;

-- this block decides what ALU operation to use
-- it looks at parts of the instruction and outputs a 4-bit control signal
entity alu_control is
    port(
        ins : in  std_logic_vector(31 downto 0);  -- full instruction
        op  : out std_logic_vector(3 downto 0)    -- ALU operation code
    );
end alu_control;

architecture structure of alu_control is
    -- breaking the instruction into useful fields
    signal opc : std_logic_vector(6 downto 0);  -- opcode
    signal f3  : std_logic_vector(2 downto 0);  -- funct3
    signal f7  : std_logic_vector(6 downto 0);  -- funct7
	 
begin
    -- extract fields from instruction
    opc <= ins(6 downto 0);
    f3  <= ins(14 downto 12);
    f7  <= ins(31 downto 25);

    -- combinational logic to decide ALU operation
    process(opc, f3, f7)
    begin

        op <= "0000";  -- default to add

        -- R-type and I-type instructions (normal ALU ops)
        if opc = "0110011" or opc = "0010011" then 
            case f3 is
                when "111" => op <= "0010";  -- AND
                when "110" => op <= "0011";  -- OR
                when "100" => op <= "0100";  -- XOR
                when "001" => op <= "0101";  -- shift left
                when "010" => op <= "1000";  -- set less than (signed)
                when "011" => op <= "1001";  -- set less than (unsigned)

                when "000" => 
                    -- add / sub / mul all share same funct3
                    if opc = "0110011" and f7 = "0100000" then
                        op <= "0001";  -- subtract
                    elsif opc = "0110011" and f7 = "0000001" then
                        op <= "1010";  -- multiply
                    end if;

                when "101" =>
                    -- shift right (logical vs arithmetic)
                    if f7 = "0100000" then
                        op <= "0111";  -- arithmetic shift right
                    else
                        op <= "0110";  -- logical shift right
                    end if;

                when others => null;	
            end case;

        -- branch instructions
        -- here we reuse ALU for comparisons
        elsif opc = "1100011" then 
            case f3 is
				
                when "000" | "001" => op <= "0001";  -- beq / bne (use subtraction)
                when "100" | "101" => op <= "1000";  -- blt / bge (signed compare)
                when "110" | "111" => op <= "1001";  -- bltu / bgeu (unsigned compare)

                when others => null;
            end case;
        end if;

    end process;
end structure;