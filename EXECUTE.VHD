---------------------------------------------------------------------------------------------
-- Copyright 2025 Hananya Ribo 
-- Advanced CPU architecture and Hardware Accelerators Lab 361-1-4693 BGU
---------------------------------------------------------------------------------------------
--  Execute module (implements the data ALU and Branch Address Adder  
--  for the MIPS computer)
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_SIGNED.ALL;
USE work.aux_package.ALL;

ENTITY  Execute IS
	generic(
		DATA_BUS_WIDTH : integer := 32;
		FUNCT_WIDTH : integer := 6;
		PC_WIDTH : integer := 10
	);
	PORT(	read_data1_i 			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			read_data2_i 			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			sign_extend_i 			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			funct_i 				: IN 	STD_LOGIC_VECTOR(FUNCT_WIDTH-1 DOWNTO 0);
			OPCODE_i        		: IN    STD_LOGIC_VECTOR(FUNCT_WIDTH-1 DOWNTO 0);
			ALUOp_ctrl_i 			: IN 	STD_LOGIC_VECTOR(1 DOWNTO 0);
			ALUSrc_ctrl_i 			: IN 	STD_LOGIC;
			pc_plus4_i 				: IN 	STD_LOGIC_VECTOR(PC_WIDTH-1 DOWNTO 0);
			Type_name				: IN	STD_LOGIC_VECTOR(7 DOWNTO 0);
			Interrupt_ctrl_LW_i		: IN 	STD_LOGIC;
			zero_o 					: OUT	STD_LOGIC;
			alu_res_o 				: OUT	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			addr_res_o 				: OUT	STD_LOGIC_VECTOR( 7 DOWNTO 0 );
			peri            		: OUT   STD_LOGIC
	);
END Execute;


ARCHITECTURE behavior OF Execute IS
SIGNAL a_input_w, b_input_w 	: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
SIGNAL alu_out_mux_w			: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
SIGNAL branch_addr_r 			: STD_LOGIC_VECTOR(7 DOWNTO 0);
SIGNAL alu_ctl_w				: STD_LOGIC_VECTOR(3 DOWNTO 0);
SIGNAL Shifter_out              : STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
SIGNAL Multi                    : STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
BEGIN
	a_input_w <= 	X"00000000" when (ALUOp_ctrl_i = "10" and funct_i = "100001") else read_data1_i;
	-- ALU input mux
	b_input_w <= 	read_data2_i WHEN (ALUSrc_ctrl_i = '0') ELSE
					sign_extend_i(DATA_BUS_WIDTH-1 DOWNTO 0);
--------------------------------------------------------------------------------------------------------
--  Generate ALU control bits
--------------------------------------------------------------------------------------------------------
	alu_ctl_w <= "0000" when ((ALUOp_ctrl_i = "10" and funct_i = "100100") OR (ALUOp_ctrl_i = "00" and OPCODE_i = "001100")) else
				 "0001" when ((ALUOp_ctrl_i = "10" and funct_i = "100101") OR (ALUOp_ctrl_i = "00" and OPCODE_i = "001101")) else
				 "0010" when ((ALUOp_ctrl_i = "10" and funct_i = "100000") OR (ALUOp_ctrl_i = "00" and OPCODE_i = "001000") OR (ALUOp_ctrl_i = "10" and funct_i = "100001") OR 
				 (ALUOp_ctrl_i = "00" and OPCODE_i = "001001")) else
				 "0011" when (ALUOp_ctrl_i = "10" and funct_i = "011000") else 
				 "0100" when ((ALUOp_ctrl_i = "10" and funct_i = "100110") OR (ALUOp_ctrl_i = "00" and OPCODE_i = "001110")) else 
				 "0101" when (ALUOp_ctrl_i = "00" and OPCODE_i = "000101") else 
				 "0110" when ((ALUOp_ctrl_i = "10" and funct_i = "100010")) else 
				 "0111" when (ALUOp_ctrl_i = "01" and OPCODE_i = "000100") else 
				 "1000" when ((ALUOp_ctrl_i = "00" and OPCODE_i = "100011") or (ALUOp_ctrl_i = "00" and OPCODE_i = "101011"))  else 
				 "1001" when (ALUOp_ctrl_i = "10" and funct_i = "000000") else 
				 "1010" when (ALUOp_ctrl_i = "00" and OPCODE_i = "001111") else 
				 "1011" when (ALUOp_ctrl_i = "10" and funct_i = "000010") else 
				 "1100" when (ALUOp_ctrl_i = "01" and OPCODE_i = "000010") else 
				 "1101" when (ALUOp_ctrl_i = "10" and funct_i = "001000") else 
				 "1110" when (ALUOp_ctrl_i = "01" and OPCODE_i = "000011") else
				 "1111" when ((ALUOp_ctrl_i = "10" and funct_i = "101010") or (ALUOp_ctrl_i = "00" and funct_i = "001010")) else unaffected;
				 
--------------------------------------------------------------------------------------------------------
	peri <= alu_out_mux_w(11);
	-- Generate Zero Flag
	zero_o <= 	'1' WHEN (((alu_out_mux_w(DATA_BUS_WIDTH-1 DOWNTO 0) = X"00000000") and ALUOp_ctrl_i = "01" and OPCODE_i = "000100") or ((alu_out_mux_w(DATA_BUS_WIDTH-1 DOWNTO 0) /= X"00000000") and ALUOp_ctrl_i = "01" and OPCODE_i = "000101") or 
						 ((alu_out_mux_w(31) = '0') and (ALUOp_ctrl_i = "01" and OPCODE_i = "000111")) or ((alu_out_mux_w(31) = '1') and (ALUOp_ctrl_i = "01" and OPCODE_i = "000110"))) ELSE
				'0';    
	
	-- Select ALU output        
	alu_res_o <= X"000000" & Type_name WHEN Interrupt_ctrl_LW_i = '1' ELSE X"0000000" & B"000"  & alu_out_mux_w(31) WHEN  alu_ctl_w = "1111" ELSE 
					alu_out_mux_w;
					
	-- Adder to compute Branch Address
	branch_addr_r	<= pc_plus4_i(PC_WIDTH-1 DOWNTO 2) + sign_extend_i(7 DOWNTO 0) ;
	addr_res_o 		<= branch_addr_r(7 DOWNTO 0);
	
    -- Shifter Port Map 
	shift : Shifter generic map  (32,5) port map (funct_i,sign_extend_i(10 DOWNTO 6),b_input_w,Shifter_out);
	Multi  <= a_input_w(DATA_BUS_WIDTH/2 -1 DOWNTO 0) * b_input_w(DATA_BUS_WIDTH/2 -1 DOWNTO 0);
	PROCESS (alu_ctl_w, a_input_w, b_input_w,Shifter_out,sign_extend_i,Multi,alu_out_mux_w)
	BEGIN		
		CASE alu_ctl_w IS	-- Select ALU operation
						-- ALU performs ALUresult = A_input AND B_input
			WHEN "0000" 	=>	alu_out_mux_w 	<= a_input_w AND b_input_w; 
						-- ALU performs ALUresult = A_input OR B_input
			WHEN "0001" 	=>	alu_out_mux_w 	<= a_input_w OR b_input_w;
						
			WHEN "0010" 	=>	alu_out_mux_w 	<= a_input_w + b_input_w; --ADD
		
			WHEN "0011" 	=>	alu_out_mux_w <= Multi; ---- Multiply
						
			WHEN "0100" 	=>	alu_out_mux_w 	<= a_input_w XOR b_input_w; --- XOR
			
			WHEN "0101"     => alu_out_mux_w   <=  a_input_w - b_input_w; -- Branch not Equal
						
			WHEN "0110" 	=>	alu_out_mux_w 	<= a_input_w - b_input_w; --Substract
		
			WHEN "0111"     => alu_out_mux_w   <=   a_input_w - b_input_w;-- Branch on Equal
		
			WHEN "1000"     => alu_out_mux_w   <=  a_input_w + b_input_w;
		
			WHEN "1001" 	=>	alu_out_mux_w 	<= Shifter_out; --- Shift Left
			
			
			WHEN "1010"     =>  alu_out_mux_w  <=   sign_extend_i(15 DOWNTO 0) & X"0000" ;-- Load upper immediate 
		
			WHEN "1011"     =>  alu_out_mux_w  <=   Shifter_out;--Shift Right
		
			WHEN "1111"     => alu_out_mux_w   <=  a_input_w - b_input_w;  -- Set less then immediate
		
			WHEN OTHERS	=>	alu_out_mux_w 	<= X"00000000" ;
		END CASE;
	END PROCESS;
  
END behavior;

