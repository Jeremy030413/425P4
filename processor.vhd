library ieee; 
use ieee.std_logic_1164.all; 
use ieee.numeric_std.all; 
use work.debug_types.all;

-- Top-level processor entity: Only exposes clock and reset to the outside world. 
-- All internal pipeline signals are encapsulated in the architecture below 
entity processor is
    port( clk: in std_logic; -- 1 GHz clock per assignment description
            rst: in std_logic;  -- Active-high synchornous reset, initializes PC to 0x0
            reg_dump : out reg_array_t; -- Debug output
            mem_dump : out mem_array_t -- Debug output
    ); 
end processor; 

architecture structure of processor is


-- Component Declarations------------------------------------------------------------------------------------------------------------------------------------------
-- One for each submodule instantiated below
-- **Details on each signal are specified in their respective component files**

	-- Instruction Memory
	component inst_memory is
		port(
			clk : in std_logic; 
			addr : in std_logic_vector(31 downto 0); 
			rd_en : in std_logic;  
			inst : out std_logic_vector(31 downto 0) 
		); 
	end component; 
	
	-- Data Memory
	component data_memory is 
        port(
            clk: in std_logic; 
            addr : in std_logic_vector(31 downto 0); 
            wr_en : in std_logic; 
            rd_en : in std_logic; 
            funct3 : in std_logic_vector(2 downto 0); 
            wr_data : in std_logic_vector(31 downto 0); 
            rd_data : out std_logic_vector(31 downto 0);
            dump_ram : out mem_array_t
        ); 
    end component; 
	
	-- Register File
	-- Synchronous write on rising edge, asynchronous read
	component registers is 
        port(
            clk : in std_logic; 
            write_enable : in std_logic; 
            addr1, addr2 : in std_logic_vector(4 downto 0); 
            write_addr : in std_logic_vector(4 downto 0); 
            write_data : in std_logic_vector(31 downto 0); 
            read1, read2 : out std_logic_vector(31 downto 0);
            dump_regs : out reg_array_t
        ); 
    end component; 
	
	-- Immediate generator
	-- Handles all 5 formats: I, S, B, U, J with appropriate sign extension
	component immediate is
		port(
			instr : in std_logic_vector(31 downto 0); 
			imm : out std_logic_vector(31 downto 0)
		); 
	end component; 
	
	-- Arithmetic Logic Unit
	component alu is 
		port (
			a, b : in std_logic_vector(31 downto 0); 
			op : in std_logic_vector(3 downto 0); 
			res : out std_logic_vector(31 downto 0); 
			z : out std_logic
		); 
	end component; 
	
	-- ALU Control
	-- Takes teh full instruction and outputs op
	component alu_control is
		port(
			ins : in std_logic_vector(31 downto 0); 
			op : out std_logic_vector(3 downto 0)
		); 
	end component; 
	
	
	-- IF/ID pipeline register
	component if_id_reg is
		port(
			clk, rst, en, clr : in std_logic; 
			pc_in, inst_in : in std_logic_vector(31 downto 0); 
			pc_out, inst_out : out std_logic_vector(31 downto 0)
		); 
	end component; 
	
	
	-- ID/EX pipeline register
	component id_ex_reg is
		port (
			clk, rst, clr : in std_logic; 
			pc_in, r1_in, r2_in, imm_in, inst_in : in std_logic_vector(31 downto 0); 
			r1a_in, r2a_in, rda_in : in std_logic_vector(4 downto 0); 
			pc_out, r1_out, r2_out, imm_out, inst_out : out std_logic_vector(31 downto 0); 
			r1a_out, r2a_out, rda_out: out std_logic_vector(4 downto 0)
		); 
	end component; 
	
	-- EX/MEM pipeline register
	component ex_mem_reg is 
		port(
			clk, rst, clr : in std_logic; 
			alu_i, rs2_i : in std_logic_vector(31 downto 0); 
			ins_i : in std_logic_vector(31 downto 0); 
			rd_i : in std_logic_vector(4 downto 0); 
			npc_i : in std_logic_vector(31 downto 0); 
			cond_i : in std_logic; 
			alu_o, rs2_o : out std_logic_vector(31 downto 0); 
			ins_o : out std_logic_vector(31 downto 0); 
			rd_o : out std_logic_vector(4 downto 0); 
			npc_o : out std_logic_vector(31 downto 0); 
			cond_o : out std_logic
		);
	end component; 
	
	-- MEM/WB pipeline register
	component mem_wb_reg is 
		port(
			clk, rst, flush : in std_logic; 
			m_in, a_in, i_in : in std_logic_vector(31 downto 0); 
			r_in : in std_logic_vector(4 downto 0); 
			m_out, a_out, i_out : out std_logic_vector(31 downto 0); 
			r_out : out std_logic_vector(4 downto 0)
		); 
	end component; 
	
	-- Hazard detection unit
	component hazard is
		port(	
			if_id_rs1 : in std_logic_vector(4 downto 0); 
			if_id_rs2 : in std_logic_vector(4 downto 0); 
			if_id_opcode : in std_logic_vector(6 downto 0); 
			id_ex_rd : in std_logic_vector(4 downto 0); 
			id_ex_opcode : in std_logic_vector(6 downto 0); 
			ex_mem_rd : in std_logic_vector(4 downto 0); 
			ex_mem_opcode : in std_logic_vector(6 downto 0); 
			mem_wb_rd : in std_logic_vector(4 downto 0); 
			mem_wb_opcode : in std_logic_vector(6 downto 0); 
			branch_taken : in std_logic; 
			pc_write : out std_logic; 
			if_id_write : out std_logic; 
			id_ex_flush : out std_logic; 
			if_id_flush : out std_logic; 
			ex_mem_flush : out std_logic
		); 
	end component; 
	
	
	-- Opcode constants
	constant OP_RTYPE :std_logic_vector (6 downto 0) := "0110011"; 
	constant OP_ITYPE : std_logic_vector(6 downto 0) := "0010011"; 
	constant OP_LOAD : std_logic_vector(6 downto 0) := "0000011"; 
	constant OP_STORE : std_logic_vector(6 downto 0) := "0100011";
	constant OP_BRANCH : std_logic_vector(6 downto 0) := "1100011";
	constant OP_JAL : std_logic_vector(6 downto 0) := "1101111"; 
	constant OP_JALR : std_logic_vector(6 downto 0) := "1100111"; 
	constant OP_LUI : std_logic_vector(6 downto 0) := "0110111"; 
	constant OP_AUIPC : std_logic_vector(6 downto 0) := "0010111"; 
	
	-- IF state signals
	signal pc: std_logic_vector(31 downto 0) := (others => '0'); 
	signal pc_plus4 : std_logic_vector(31 downto 0); 
	signal pc_next :std_logic_vector(31 downto 0); 
	signal if_inst : std_logic_vector(31 downto 0); 
	
	-- IF/ID register outputs
	signal ifid_pc : std_logic_vector(31 downto 0); 
	signal ifid_inst : std_logic_vector(31 downto 0); 
	
	-- Aliases for convenience (bit positions from ref card)
	alias ifid_opcode : std_logic_vector(6 downto 0) is ifid_inst(6 downto 0); 
	alias ifid_rs1 : std_logic_vector(4 downto 0) is ifid_inst(19 downto 15); 
	alias ifid_rs2 : std_logic_vector(4 downto 0) is ifid_inst(24 downto 20); 
	alias ifid_rd : std_logic_vector(4 downto 0) is ifid_inst(11 downto 7); 
	
	-- ID stage signals
	signal id_imm :std_logic_vector(31 downto 0); 
	signal id_r1: std_logic_vector(31 downto 0); 
	signal id_r2 : std_logic_vector(31 downto 0); 
	signal if_id_en : std_logic; 
	signal if_id_clr : std_logic; 
	
	-- ID/EX register outputs
	signal idex_pc : std_logic_vector(31 downto 0); 
	signal idex_r1 : std_logic_vector(31 downto 0); 
	signal idex_r2 : std_logic_vector(31 downto 0); 
	signal idex_imm : std_logic_vector(31 downto 0); 
	signal idex_inst : std_logic_vector(31 downto 0); 
	signal idex_r1a : std_logic_vector(4 downto 0); 
	signal idex_r2a : std_logic_vector(4 downto 0); 
	signal idex_rda : std_logic_vector(4 downto 0); 
	signal id_ex_clr : std_logic; 
	
	-- Aliases into idex_inst 
	alias idex_opcode : std_logic_vector(6 downto 0) is idex_inst(6 downto 0); 
	alias idex_funct3 : std_logic_vector(2 downto 0) is idex_inst(14 downto 12); 
	
	-- EX stage signals
	signal ex_alu_b : std_logic_vector(31 downto 0); 
	signal ex_alu_a : std_logic_vector(31 downto 0); 
	signal ex_alu_res : std_logic_vector(31 downto 0); 
	signal ex_alu_op : std_logic_vector(3 downto 0); 
	signal ex_alu_z : std_logic; 
	signal ex_branch_target : std_logic_vector(31 downto 0); 
	signal ex_cond : std_logic; 
	
	-- EX/MEM register outputs
	signal exmem_alu :std_logic_vector(31 downto 0);
	signal exmem_rs2 : std_logic_vector(31 downto 0); 
	signal exmem_inst :std_logic_vector(31 downto 0); 
	signal exmem_rd : std_logic_vector(4 downto 0); 
	signal exmem_npc : std_logic_vector(31 downto 0); 
	signal exmem_cond : std_logic; 
	signal ex_mem_clr : std_logic; 
	
	-- Aliases into exmem_inst
	alias exmem_opcode : std_logic_vector(6 downto 0) is exmem_inst(6 downto 0); 
	alias exmem_funct3 : std_logic_vector(2 downto 0) is exmem_inst(14 downto 12); 
	
	-- MEM stage signals
	signal mem_rd_data : std_logic_vector(31 downto 0); 
	signal mem_wr_en : std_logic; 
	signal mem_rd_en : std_logic; 
	signal branch_taken: std_logic; 
	
	-- MEM/WB register outputs
	signal memwb_mem :std_logic_vector(31 downto 0); 
	signal memwb_alu : std_logic_vector(31 downto 0); 
	signal memwb_inst : std_logic_vector(31 downto 0); 
	signal memwb_rd : std_logic_vector(4 downto 0); 
	
	-- Alias into memwb_inst
	alias memwb_opcode :std_logic_vector(6 downto 0) is memwb_inst(6 downto 0); 
	
	
	-- WB stage signals
	signal wb_data : std_logic_vector(31 downto 0); 
	signal wb_wr_en : std_logic; 
	
	-- Hazard control signals
	signal pc_write : std_logic;
	signal if_id_write : std_logic; 
	signal id_ex_flush :std_logic; 
	signal if_id_flush: std_logic; 
	signal ex_mem_flush :std_logic; 
	
	-- mem signals
	signal reg_dump_int : reg_array_t;
   signal mem_dump_int : mem_array_t;
	
	
begin 
	
	pc_plus4 <= std_logic_vector(unsigned(pc) + 4); -- Next sequential instruction address (PC+4)
	
	-- PC mux. Selects branch/jump target if branch_taken, otherwise advances sequentially (pc_plus4)
	pc_next <= exmem_npc when branch_taken = '1' else pc_plus4; 

	-- PC register: ---------------------------------------------------------------------------------------------------------------
		-- Updates every cycle unless it's stalled by the hazard unit
	process(clk, rst) 
	begin
		if rst = '1' then 
			pc <= (others => '0'); -- Reset PC to 0x0 as per instructions
		elsif rising_edge(clk) then 
			if pc_write = '1' then -- pc_write is low on stall which will freeze the PC
				pc <= pc_next; 
			end if;
		end if; 
	end process; 
	
	--Instruction Fetch stage------------------------------------------------------------------------------
		-- Fetch instruction from memory w/ current PC
	
	IMEM : inst_memory
		port map(
			clk => clk, 
			addr => pc, -- Current PC drives the instruction memory address
			rd_en => '1', -- Always reading
			inst => if_inst -- Fetched instructino goes into IF/ID register next cycle
			
		); 
		
	-- Wire hazard unit outputs to IF/ID control ports
	if_id_en <= if_id_write; 	-- Low on stall freezes IF/ID so same instruction stays in ID
	if_id_clr <= if_id_flush;  -- High on branch flushed IF/ID to discard wrongly-fetched instruction
	
	-- IF/ID pipeline register -------------------------------------------------------------------------------
		-- Latches PC and instruction at end of IF stage
	IFID : if_id_reg
		port map(
			clk => clk, 
			rst => rst, 
			en => if_id_en, -- Freeze on stall
			clr => if_id_clr, -- Flush on branch
			pc_in => pc, -- PC of the fetched instruction
			inst_in => if_inst, -- Instruction from instructino memory
			pc_out => ifid_pc, -- PC available in ID stage
			inst_out => ifid_inst -- Instruction available in ID stage (aliased)
		); 
		
	-- Instruction Decode stage: ----------------------------------------------------------------------------------------------
		-- Decode immediate from instruction
	
	IMM : immediate
		port map(
			instr => ifid_inst, -- Full instructino from IF/ID
			imm => id_imm -- Decoded immediate (sign/zero extended)
		); 
	-- Read register file
    REGS : registers
       port map(
          clk => clk, 
          write_enable => wb_wr_en, -- From WB. High when result should be written back
          addr1 => ifid_rs1,  -- rs1 address from instruction in ID
          addr2 => ifid_rs2, -- rs2 address from instruction in ID
          write_addr => memwb_rd, -- rd address from instruction in WB
          write_data => wb_data,  -- Data to write back (ALI result or load data)
          read1 => id_r1, -- rs1 value read out to ID/EX
          read2 => id_r2, -- rs2 value read out to ID/EX
          dump_regs => reg_dump_int
      );  
		
	-- Wire hazard unit flush output to ID/EX clear port
	id_ex_clr <= id_ex_flush; -- High on stall or branch (inserts NOP into EX)
	
	-- ID/EX pipeline register ------------------------------------------------------------------------------------------------
		-- Latches all ID stage outputs at end of ID stage
	IDEX : id_ex_reg
		port map(
			clk => clk, 
			rst => rst, 
			clr => id_ex_clr, --Flush: insert bubble into EX on stall or branch
			pc_in => ifid_pc, -- PC of instruction moving from ID to EX
			r1_in => id_r1, -- rs1 value
			r2_in => id_r2, -- rs2 value
			imm_in => id_imm,  -- Decoded immediate
			inst_in => ifid_inst, --Full instruction
			r1a_in => ifid_rs1, -- rs1 address
			r2a_in => ifid_rs2, -- rs2 address
			rda_in => ifid_rd, -- rd address
			pc_out => idex_pc, 
			r1_out => idex_r1, 
			r2_out => idex_r2, 
			imm_out => idex_imm, 
			inst_out => idex_inst,
			r1a_out => idex_r1a, 
			r2a_out => idex_r2a, 
			rda_out => idex_rda
		);
	-- Execute Stage ---------------------------------------------------------------------------------------------
	
	-- ALU Control
	ALUCTRL : alu_control
		port map(
			ins => idex_inst, -- Full instruction
			op => ex_alu_op	-- 4-bit operation code to ALU
		);
		
	-- ALU input A mux
		-- AUIPC: Use PC as operand A so ALU comutes PC + (imm << 12)
		-- JAL/JALR: use PC so ALU computes PC + 4 (return address)
		-- Everything else: Use rs1
	ex_alu_a <= idex_pc when idex_opcode = OP_AUIPC or idex_opcode = OP_JAL or idex_opcode = OP_JALR else idex_r1; 
	
	-- ALU input B mux
		-- R-type: use ts2 as operand B
		-- JAL/JALR: use constant 4 so ALU computes PC + 4 (return address)
		-- Everything Else: Use immediate
	ex_alu_b <= idex_r2 when (idex_opcode = OP_RTYPE or idex_opcode = OP_BRANCH)
								else std_logic_vector(to_unsigned(4, 32)) when (idex_opcode = OP_JAL or idex_opcode = OP_JALR)
								else idex_imm;  
	
	ALU_INST : alu 
		port map(
			a => ex_alu_a, -- Operand A
			b => ex_alu_b,  -- Operand B
			op => ex_alu_op, -- OPeration from alu_control
			res => ex_alu_res, -- Result: flows to EX/MEM and eventually wb_data
			z => ex_alu_z	-- Zero flag: used for beq/bne condition check
		);
	
	-- Branch Condition Evaluation for Execute Stage
	process(idex_opcode, idex_funct3, idex_r1, idex_r2, ex_alu_z, ex_alu_res)
	begin
		ex_cond <= '0'; -- Not taken as default
		if idex_opcode = OP_BRANCH then 
			case idex_funct3 is
				when "000" => ex_cond <=ex_alu_z; --beq (rs1 == rs2)
				when "001" => ex_cond <= not ex_alu_z; -- bne (rs1 != rs2)
				when "100" => ex_cond <= ex_alu_res(0); -- blt (rs1 < rs2)
				when "101" => ex_cond <= not ex_alu_res(0); -- bge (rs1 >= rs2)
				when "110" => ex_cond <= ex_alu_res(0); -- blt (rs1 < rs2)
				when "111" => ex_cond <= not ex_alu_res(0); -- bgeu (rs1 >= ts2)
				when others => ex_cond <= '0'; 
			end case; 
		end if; 
	end process; 
	
	-- Branch taget address computation
	ex_branch_target <= std_logic_vector(unsigned(idex_r1) + unsigned(idex_imm))
								when idex_opcode = OP_JALR
								else std_logic_vector(unsigned(idex_pc) + unsigned(idex_imm)); 
	
	-- EX/MEM pipeline register -----------------------------------------------------------------
		-- Latches EX stage outputs at end of EX stage
	EXMEM : ex_mem_reg
		port map(
			clk => clk, 
			rst => rst, 
			clr => ex_mem_clr, -- Flush on branch taken
			alu_i => ex_alu_res,  -- ALU result
			rs2_i => idex_r2,  -- rs2 value
			ins_i => idex_inst,  -- Instruction
			rd_i => idex_rda,  -- rd address
			npc_i => ex_branch_target, -- Branch/jump target PC
			cond_i => ex_cond, -- Bracnh condition result
			alu_o => exmem_alu, 
			rs2_o => exmem_rs2, 
			ins_o => exmem_inst, 
			rd_o => exmem_rd, 
			npc_o => exmem_npc, -- Feeds into pc_next mux when branch_taken
			cond_o => exmem_cond
		); 
		
	-- High when a branch condition iis met OR unconditional JAL/JALR
	-- Drives pc_next mux to redirect the PC to exmem_npc
	-- JAL and JALR are always taken regardless
	branch_taken <= '1' when((exmem_opcode = OP_BRANCH and exmem_cond = '1') or exmem_opcode = OP_JAL or exmem_opcode = OP_JALR) else '0'; 
	
	-- Memory control signals: decoded from opcode of instruction in MEM stage
	mem_wr_en <= '1' when exmem_opcode = OP_STORE else '0'; -- Enable write for store instructions
	mem_rd_en <= '1' when exmem_opcode = OP_LOAD else '0'; -- Enable read for load instructions
	
	
	-- MEMORY STAGE------------------------------------------------------------------------------------------------------
	
    DMEM : data_memory 
       port map(
          clk => clk, 
          addr => exmem_alu, -- Address computed by ALU (rs1 + imm)
          wr_en => mem_wr_en, -- HIgh for stores (sb, sh, sw)
          rd_en => mem_rd_en, -- High for loads (lb, lh, lw, lbu, lhu)
          funct3 => exmem_funct3, -- Encodes access width and sign extension
          wr_data => exmem_rs2,  -- Data to write
          rd_data => mem_rd_data, -- Data to read out
          dump_ram => mem_dump_int
       ); 
		
	-- Wire hazard unit flush output to EX/MEM clear port
	ex_mem_clr <= ex_mem_flush; -- High on branch taken: flushes EX/MEM
	
	
	-- MEM/WB pipeline register --------------------------------------------
		-- Latches MEM stage outputs at end of MEM stage
	MEMWB : mem_wb_reg 
		port map(
			clk => clk, 
			rst => rst, 
			flush => '0', -- MEM/WB is never flushed (branches are resolved before we get here)
			m_in => mem_rd_data, -- Data from memory read for load writeback
			a_in => exmem_alu, -- ALU result 
			i_in => exmem_inst, -- Instruction
			r_in => exmem_rd, -- rd address
			m_out => memwb_mem, -- Memory data out to WB
			a_out => memwb_alu, -- ALU result out to WB
			i_out => memwb_inst, -- Instructino out to WB
			r_out => memwb_rd -- rd address out to WB
		); 
		
		-- WriteBack Stage -------------------------------------------------------------------------------------------
			-- Select writeback data and drive register file
		-- Writeback data mux
			-- For loads use data from memory
			-- For everything else use ALU result
		wb_data <= memwb_mem when memwb_opcode = OP_LOAD else memwb_alu; 
		
		
		-- Writeback Enable
			-- High for all instructions that write a register
			-- Disabled for stores and branches
		wb_wr_en <= '0' when (memwb_opcode = OP_STORE or memwb_opcode = OP_BRANCH or memwb_rd = "00000") else '1'; 
		
	-- Hazard Detection Unit
		-- Monitors pipeline for data and control hazards
	HAZARD_UNIT:hazard
		port map(
			if_id_rs1 => ifid_rs1, -- rs1 of instruction in ID
			if_id_rs2 => ifid_rs2, -- rs2 of instruction in ID
			if_id_opcode => ifid_opcode, -- opcode of instruction in ID
			id_ex_rd => idex_rda,  -- rd of instruction in EX
			id_ex_opcode => idex_opcode, -- opcode of instruction in EX
			ex_mem_rd => exmem_rd, -- rd of instruction in MEM
			ex_mem_opcode => exmem_opcode, -- opcode of instruction in MEM
			mem_wb_rd => memwb_rd, -- rd of instruction in WB
			mem_wb_opcode => memwb_opcode, -- opcode of instruction in WB
			branch_taken => branch_taken, -- high when branch/jump taken
			pc_write => pc_write, -- Low to freeze PC on stall
			if_id_write => if_id_write, -- Low to freeze IF/ID on stall
			id_ex_flush => id_ex_flush, -- Insert bubble into EX on stall or branch
			if_id_flush => if_id_flush, -- flush IF/ID on branch
			ex_mem_flush => ex_mem_flush -- flush EX/MEM on branch
		);
		
    reg_dump <= reg_dump_int;
    mem_dump <= mem_dump_int;
	 
end structure; 