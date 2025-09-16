LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE ieee.std_logic_unsigned.all;
-- USE IEEE.STD_LOGIC_UNPORTNED.ALL;

ENTITY GPIO IS
	PORT(	 
			rst_i   : IN  STD_LOGIC;
			clk_i	: IN  STD_LOGIC;
			addr_i  : IN  STD_LOGIC_VECTOR(11 DOWNTO 0);
			wdata_i : IN  STD_LOGIC_VECTOR(31 DOWNTO 0);
			we_i    : IN  STD_LOGIC; -- Write Enable
			re_i    : IN  STD_LOGIC; -- Read Enable
			rdata_o : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);
		
			Switches            	: IN   		STD_LOGIC_VECTOR(7 DOWNTO 0);
			LED_R 		        	: OUT   	STD_LOGIC_VECTOR(7 DOWNTO 0);
			HEX0,HEX1,HEX2,HEX3,HEX4,HEX5 	: OUT   	STD_LOGIC_VECTOR(6 DOWNTO 0)
	);
END GPIO;

ARCHITECTURE behavior OF GPIO IS
		SIGNAL CSLEDR       : STD_LOGIC;
		SIGNAL CSHEX0		: STD_LOGIC;
		SIGNAL CSHEX1		: STD_LOGIC;
		SIGNAL CSHEX2		: STD_LOGIC;
		SIGNAL CSHEX3		: STD_LOGIC;
		SIGNAL CSHEX4		: STD_LOGIC;
		SIGNAL CSHEX5	    : STD_LOGIC;
		SIGNAL CSSW			: STD_LOGIC;
		SIGNAL CSKEY       : STD_LOGIC;
			
		SIGNAL SW_PORT            		: STD_LOGIC_VECTOR(7 DOWNTO 0);
		SIGNAL LED_R_PORT               : STD_LOGIC_VECTOR(7 DOWNTO 0);
		SIGNAL PORT_HEX0, PORT_HEX1     : STD_LOGIC_VECTOR(3 DOWNTO 0);
		SIGNAL PORT_HEX2, PORT_HEX3     : STD_LOGIC_VECTOR(3 DOWNTO 0);
		SIGNAL PORT_HEX4, PORT_HEX5     : STD_LOGIC_VECTOR(3 DOWNTO 0);

BEGIN
	CSKEY	<=	'1' WHEN addr_i = X"81C" ELSE '0';
	CSSW	<=	'1' WHEN addr_i = X"810" ELSE '0';
	CSHEX5  <=  '1' WHEN addr_i = X"80D" ELSE '0';
	CSHEX4  <=  '1' WHEN addr_i = X"80C" ELSE '0';
	CSHEX3	<=	'1' WHEN addr_i = X"809" ELSE '0';
	CSHEX2	<=	'1' WHEN addr_i = X"808" ELSE '0';
	CSHEX1	<=	'1' WHEN addr_i = X"805" ELSE '0';
	CSHEX0	<=	'1' WHEN addr_i = X"804" ELSE '0';
	CSLEDR	<=	'1' WHEN addr_i = X"800" ELSE '0';
	
	-- Input Mode (Switch)
	SW_PORT	<= Switches;
	rdata_o <= 	X"000000"& SW_PORT WHEN (re_i = '1' AND CSSW = '1') ELSE (OTHERS => 'Z');  --- reading from the switches

	
	
	-- Output Mode (LEDs + 7-Segment)
	PROCESS (rst_i,wdata_i,clk_i)	
	begin 
			--LED_R_PORT <= (OTHERS => '0');
		if(falling_edge(clk_i)) then
			if (CSLEDR = '1' AND we_i = '1') then  
				LED_R_PORT	<= wdata_i(7 DOWNTO 0);
			elsif (CSHEX0 = '1' AND we_i = '1') then 
				PORT_HEX0	<= wdata_i(3 DOWNTO 0);
			elsif (CSHEX1 = '1' AND we_i = '1') then 
				PORT_HEX1	<= wdata_i(3 DOWNTO 0); 
			elsif (CSHEX2 = '1' AND we_i = '1') then 
				PORT_HEX2	<= wdata_i(3 DOWNTO 0);			
			elsif (CSHEX3 = '1' AND we_i = '1') then 
				PORT_HEX3	<= wdata_i(3 DOWNTO 0);
			elsif (CSHEX4 = '1' AND we_i = '1') then 
				PORT_HEX4	<= wdata_i(3 DOWNTO 0);
			elsif (CSHEX5 = '1' AND we_i = '1') then 
				PORT_HEX5	<= wdata_i(3 DOWNTO 0);
			end if;
		end if; 
	end process;
			
	LED_R <= LED_R_PORT;	

	HEX0 <= "1000000" when PORT_HEX0 = "0000" else -- '0'
		"1111001" when PORT_HEX0 = "0001" else -- '1'
		"0100100" when PORT_HEX0 = "0010" else -- '2'
		"0110000" when PORT_HEX0 = "0011" else -- '3'
		"0011001" when PORT_HEX0 = "0100" else -- '4'
		"0010010" when PORT_HEX0 = "0101" else -- '5'
		"0000010" when PORT_HEX0 = "0110" else -- '6'
		"1111000" when PORT_HEX0 = "0111" else -- '7'
		"0000000" when PORT_HEX0 = "1000" else -- '8'
		"0011000" when PORT_HEX0 = "1001" else -- '9'
		"0001000" when PORT_HEX0 = "1010" else -- 'A'
		"0000011" when PORT_HEX0 = "1011" else -- 'B'
		"1000110" when PORT_HEX0 = "1100" else -- 'C'
		"0100001" when PORT_HEX0 = "1101" else -- 'D'
		"0000110" when PORT_HEX0 = "1110" else -- 'E'
		"0001110" when PORT_HEX0 = "1111" else -- 'F'
		"1111111"; -- screen char off
	  
	  
	HEX1 <= "1000000" when PORT_HEX1 = "0000" else -- '0'
		"1111001" when PORT_HEX1 = "0001" else -- '1'
		"0100100" when PORT_HEX1 = "0010" else -- '2'
		"0110000" when PORT_HEX1 = "0011" else -- '3'
		"0011001" when PORT_HEX1 = "0100" else -- '4'
		"0010010" when PORT_HEX1 = "0101" else -- '5'
		"0000010" when PORT_HEX1 = "0110" else -- '6'
		"1111000" when PORT_HEX1 = "0111" else -- '7'
		"0000000" when PORT_HEX1 = "1000" else -- '8'
		"0011000" when PORT_HEX1 = "1001" else -- '9'
		"0001000" when PORT_HEX1 = "1010" else -- 'A'
		"0000011" when PORT_HEX1 = "1011" else -- 'B'
		"1000110" when PORT_HEX1 = "1100" else -- 'C'
		"0100001" when PORT_HEX1 = "1101" else -- 'D'
		"0000110" when PORT_HEX1 = "1110" else -- 'E'
		"0001110" when PORT_HEX1 = "1111" else -- 'F'
		"1111111"; -- screen char off
	  
	HEX2 <= "1000000" when PORT_HEX2 = "0000" else -- '0'
		"1111001" when PORT_HEX2 = "0001" else -- '1'
		"0100100" when PORT_HEX2 = "0010" else -- '2'
		"0110000" when PORT_HEX2 = "0011" else -- '3'
		"0011001" when PORT_HEX2 = "0100" else -- '4'
		"0010010" when PORT_HEX2 = "0101" else -- '5'
		"0000010" when PORT_HEX2 = "0110" else -- '6'
		"1111000" when PORT_HEX2 = "0111" else -- '7'
		"0000000" when PORT_HEX2 = "1000" else -- '8'
		"0011000" when PORT_HEX2 = "1001" else -- '9'
		"0001000" when PORT_HEX2 = "1010" else -- 'A'
		"0000011" when PORT_HEX2 = "1011" else -- 'B'
		"1000110" when PORT_HEX2 = "1100" else -- 'C'
		"0100001" when PORT_HEX2 = "1101" else -- 'D'
		"0000110" when PORT_HEX2 = "1110" else -- 'E'
		"0001110" when PORT_HEX2 = "1111" else -- 'F'
		"1111111"; -- screen char off
	  
	HEX3 <= "1000000" when PORT_HEX3 = "0000" else -- '0'
		"1111001" when PORT_HEX3 = "0001" else -- '1'
		"0100100" when PORT_HEX3 = "0010" else -- '2'
		"0110000" when PORT_HEX3 = "0011" else -- '3'
		"0011001" when PORT_HEX3 = "0100" else -- '4'
		"0010010" when PORT_HEX3 = "0101" else -- '5'
		"0000010" when PORT_HEX3 = "0110" else -- '6'
		"1111000" when PORT_HEX3 = "0111" else -- '7'
		"0000000" when PORT_HEX3 = "1000" else -- '8'
		"0011000" when PORT_HEX3 = "1001" else -- '9'
		"0001000" when PORT_HEX3 = "1010" else -- 'A'
		"0000011" when PORT_HEX3 = "1011" else -- 'B'
		"1000110" when PORT_HEX3 = "1100" else -- 'C'
		"0100001" when PORT_HEX3 = "1101" else -- 'D'
		"0000110" when PORT_HEX3 = "1110" else -- 'E'
		"0001110" when PORT_HEX3 = "1111" else -- 'F'
		"1111111"; -- screen char off
		
	HEX4 <= "1000000" when PORT_HEX4 = "0000" else -- '0'
		"1111001" when PORT_HEX4 = "0001" else -- '1'
		"0100100" when PORT_HEX4 = "0010" else -- '2'
		"0110000" when PORT_HEX4 = "0011" else -- '3'
		"0011001" when PORT_HEX4 = "0100" else -- '4'
		"0010010" when PORT_HEX4 = "0101" else -- '5'
		"0000010" when PORT_HEX4 = "0110" else -- '6'
		"1111000" when PORT_HEX4 = "0111" else -- '7'
		"0000000" when PORT_HEX4 = "1000" else -- '8'
		"0011000" when PORT_HEX4 = "1001" else -- '9'
		"0001000" when PORT_HEX4 = "1010" else -- 'A'
		"0000011" when PORT_HEX4 = "1011" else -- 'B'
		"1000110" when PORT_HEX4 = "1100" else -- 'C'
		"0100001" when PORT_HEX4 = "1101" else -- 'D'
		"0000110" when PORT_HEX4 = "1110" else -- 'E'
		"0001110" when PORT_HEX4 = "1111" else -- 'F'
		"1111111"; -- screen char off
		
	HEX5 <= "1000000" when PORT_HEX5 = "0000" else -- '0'
		"1111001" when PORT_HEX5 = "0001" else -- '1'
		"0100100" when PORT_HEX5 = "0010" else -- '2'
		"0110000" when PORT_HEX5 = "0011" else -- '3'
		"0011001" when PORT_HEX5 = "0100" else -- '4'
		"0010010" when PORT_HEX5 = "0101" else -- '5'
		"0000010" when PORT_HEX5 = "0110" else -- '6'
		"1111000" when PORT_HEX5 = "0111" else -- '7'
		"0000000" when PORT_HEX5 = "1000" else -- '8'
		"0011000" when PORT_HEX5 = "1001" else -- '9'
		"0001000" when PORT_HEX5 = "1010" else -- 'A'
		"0000011" when PORT_HEX5 = "1011" else -- 'B'
		"1000110" when PORT_HEX5 = "1100" else -- 'C'
		"0100001" when PORT_HEX5 = "1101" else -- 'D'
		"0000110" when PORT_HEX5 = "1110" else -- 'E'
		"0001110" when PORT_HEX5 = "1111" else -- 'F'
		"1111111"; -- screen char off
	
	
END behavior;


