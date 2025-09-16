---------------------------------------------------------------------------------------------
-- Copyright 2025 Hananya Ribo 
-- Advanced CPU architecture and Hardware Accelerators Lab 361-1-4693 BGU
---------------------------------------------------------------------------------------------
--  Dmemory module (implements the data memory for the MIPS computer)
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_SIGNED.ALL;

LIBRARY altera_mf;
USE altera_mf.altera_mf_components.all;

ENTITY dmemory IS
	generic(
		DATA_BUS_WIDTH : integer := 32;
		DTCM_ADDR_WIDTH : integer := 8;
		WORDS_NUM : integer := 256
	);
	PORT(	clk_i,rst_i			: IN 	STD_LOGIC;
			dtcm_addr_i 		: IN 	STD_LOGIC_VECTOR(DTCM_ADDR_WIDTH-1 DOWNTO 0);
			dtcm_data_wr_i 		: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			MemRead_ctrl_i  	: IN 	STD_LOGIC;
			MemWrite_ctrl_i 	: IN 	STD_LOGIC;
			peri                : IN 	STD_LOGIC;
			data_from_peri      : IN    STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			data_2_peri         : OUT   STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			dtcm_data_rd_o 		: OUT 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0)
	);
END dmemory;


ARCHITECTURE behavior OF dmemory IS
	SIGNAL wrclk_w : STD_LOGIC;
	signal mem_en           : std_logic;  -- '1' when this is a RAM access (NOT IO)
	signal sw_en            : std_logic;  -- write enable into RAM
	signal address_safe   : std_logic_vector(DTCM_ADDR_WIDTH-1 downto 0);
	signal data_from_memory : std_logic_vector(DATA_BUS_WIDTH-1 downto 0);
BEGIN
	
	mem_en <= not(peri);
	sw_en <= MemWrite_ctrl_i and mem_en;
	address_safe <= dtcm_addr_i when mem_en = '1' else (others => '0');
	dtcm_data_rd_o <= data_from_peri when ( peri='1' and MemRead_ctrl_i = '1') else data_from_memory; 
	data_2_peri <= dtcm_data_wr_i;
	
	data_memory : altsyncram
	GENERIC MAP  (
		operation_mode => "SINGLE_PORT",
		width_a => DATA_BUS_WIDTH,
		widthad_a => DTCM_ADDR_WIDTH,
		numwords_a => WORDS_NUM,
		lpm_hint => "ENABLE_RUNTIME_MOD = YES,INSTANCE_NAME = DTCM",
		lpm_type => "altsyncram",
		outdata_reg_a => "UNREGISTERED",
		init_file => "D:\project\Architecture lab\Final project\New version\Working files in Model sim\DTCM.hex",
		intended_device_family => "Cyclone"
	)
	PORT MAP (
		wren_a => sw_en,
		clock0 => wrclk_w,
		address_a => address_safe,
		data_a => dtcm_data_wr_i,
		q_a => data_from_memory	
	);

	wrclk_w <= NOT clk_i;	-- Load memory address register with write clock
END behavior;

