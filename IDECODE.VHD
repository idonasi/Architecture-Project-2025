---------------------------------------------------------------------------------------------
-- Copyright 2025 Hananya Ribo 
-- Advanced CPU architecture and Hardware Accelerators Lab 361-1-4693 BGU
---------------------------------------------------------------------------------------------
--  Idecode module (implements the register file for the MIPS computer
LIBRARY IEEE; 		
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;


ENTITY Idecode IS
	generic(
		DATA_BUS_WIDTH : integer := 32
	);
	PORT(	clk_i,rst_i				: IN 	STD_LOGIC;
			instruction_i 			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			dtcm_data_rd_i 			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			alu_result_i			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			RegWrite_ctrl_i 		: IN 	STD_LOGIC;
			MemtoReg_ctrl_i 		: IN 	STD_LOGIC;
			RegDst_ctrl_i 			: IN 	STD_LOGIC;
			jumper_ctrl_i   		: IN    STD_LOGIC_VECTOR(2 DOWNTO 0);
			pc_4_jump_i    			: IN    STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			Interrupt_ctrl_JAL_i	: IN 	STD_LOGIC;
			Interrupt_ctrl_LW_i		: IN 	STD_LOGIC;
			INTA_i					: IN 	STD_LOGIC;
			PC_Savein_k1_i			: IN	STD_LOGIC_VECTOR(9 DOWNTO 0);
			GIE_o					: OUT   STD_LOGIC;
			read_data1_o			: OUT 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			read_data2_o			: OUT 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			sign_extend_o 			: OUT 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			Type_PCAddr_after_LW	: OUT 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0)	
	);
END Idecode;


ARCHITECTURE behavior OF Idecode IS
TYPE register_file IS ARRAY (0 TO 31) OF STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);

	SIGNAL RF_q					: register_file := (others => (others => '0'));
	signal one					: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0) := X"0000000" & "0001" ;
	signal zeros 				: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0) := X"00000000" ;
	SIGNAL write_reg_addr_w 	: STD_LOGIC_VECTOR( 4 DOWNTO 0 );
	SIGNAL write_reg_data_w		: STD_LOGIC_VECTOR( 31 DOWNTO 0 );
	SIGNAL rs_register_w		: STD_LOGIC_VECTOR( 4 DOWNTO 0 );
	SIGNAL rt_register_w		: STD_LOGIC_VECTOR( 4 DOWNTO 0 );
	SIGNAL rd_register_w		: STD_LOGIC_VECTOR( 4 DOWNTO 0 );
	SIGNAL imm_value_w			: STD_LOGIC_VECTOR( 15 DOWNTO 0 );
	SIGNAL data_to_DMEMORY      : STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
	
	

BEGIN
	rs_register_w 			<= instruction_i(25 DOWNTO 21);
   	rt_register_w 			<= instruction_i(20 DOWNTO 16);
   	rd_register_w			<= instruction_i(15 DOWNTO 11);
   	imm_value_w 			<= instruction_i(15 DOWNTO 0);
	
	------------Expantion for Interrupt controller ---------------------------
	GIE_o <= RF_q(26)(0);
	
	-- Read Register 1 Operation
	read_data1_o <= RF_q(CONV_INTEGER(rs_register_w));
	
	-- Read Register 2 Operation		 
	read_data2_o <= RF_q(CONV_INTEGER(rt_register_w));
	
	-- Mux for Register Write Address
	write_reg_addr_w <= rs_register_w WHEN RegDst_ctrl_i = '1' and 	jumper_ctrl_i = "110" ELSE rd_register_w WHEN RegDst_ctrl_i = '1' ELSE
						"11111" when jumper_ctrl_i = "100" ELSE rt_register_w;
						
	
	-- Mux to bypass data memory for Rformat instructions
	write_reg_data_w <= alu_result_i(DATA_BUS_WIDTH-1 DOWNTO 0) WHEN (MemtoReg_ctrl_i = '0' AND Interrupt_ctrl_LW_i = '0') ELSE 
						dtcm_data_rd_i;
					
	data_to_DMEMORY  <= pc_4_jump_i when jumper_ctrl_i = "100" else X"00000" & "00" & PC_Savein_k1_i when jumper_ctrl_i = "000" else write_reg_data_w;
	
	-- Sign Extend 16-bits to 32-bits
    sign_extend_o <= 	X"0000" & imm_value_w WHEN imm_value_w(15) = '0' ELSE
						X"FFFF" & imm_value_w;


	process(clk_i,rst_i,Interrupt_ctrl_JAL_i,jumper_ctrl_i,Interrupt_ctrl_LW_i,RegWrite_ctrl_i,INTA_i)
	begin
		if (rst_i='1') then
			FOR i IN 0 TO 31 LOOP
				-- RF_q(i) <= CONV_STD_LOGIC_VECTOR(i,32);
				RF_q(i) <= CONV_STD_LOGIC_VECTOR(0,32);
			END LOOP;
		elsif (clk_i'event and clk_i='1') then
			if (Interrupt_ctrl_JAL_i = '1') THEN 
				RF_q(27) <= data_to_DMEMORY;
			elsif (Interrupt_ctrl_LW_i = '1') THEN 
				Type_PCAddr_after_LW <= write_reg_data_w;
				RF_q(26) <= zeros;
			elsif (RegWrite_ctrl_i = '1' AND write_reg_addr_w /= 0) then
				RF_q(CONV_INTEGER(write_reg_addr_w)) <= data_to_DMEMORY;
				if 	jumper_ctrl_i = "110" and write_reg_addr_w = "11011" THEN 
				RF_q(26) <= one;
				end if;
				-- index is integer type so we must use conv_integer for type casting
			end if;
		end if;
		--	IF(falling_edge(INTA_i)) then
			
		--	END IF;
end process;


--RF_q(26)(0) <= '1' WHEN jumper_ctrl_i = "110" and write_reg_addr_w = "11011" else unaffected;

/*
	PROCESS(INTA_i) 
	BEGIN 
	IF(falling_edge(INTA_i)) then
		RF_q(26) <= X"00000000";
	END IF;
	END PROCESS;

*/
END behavior;





