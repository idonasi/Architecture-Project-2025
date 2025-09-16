LIBRARY ieee;
USE ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
USE work.aux_package.all;


entity Timer is 
	port ( 
			rst_i				: IN std_logic;
			wdata_i		  		: IN std_logic_vector (31 downto 0);
			MCLK_i 	 		  	: IN std_logic;
			we_i		  		: IN std_logic;
		--	re_i				: IN std_logic;
			addr_i		  		: IN std_logic_vector(11 downto 0);
			BT_irq             	: OUT std_logic;
			PWM_out 	  		: OUT std_logic := '0';
			rdata_o				: OUT std_logic_vector(31 DOWNTO 0)
		);
end Timer;

architecture Inside of Timer is

	
	constant addr_BTCCR0 : STD_LOGIC_VECTOR(11 DOWNTO 0) := x"824";
	constant addr_BTCCR1 : STD_LOGIC_VECTOR(11 DOWNTO 0) := x"828";
	constant addr_BTCTL  : STD_LOGIC_VECTOR(11 DOWNTO 0) := x"81C";
	constant addr_BTCNT  : STD_LOGIC_VECTOR(11 DOWNTO 0) := x"820";
	
	
	
	signal clk         : std_logic;
	signal HEU0_o	   : std_logic;
	signal HEU0_i	   : std_logic_vector(31 downto 0);
	signal Q24,Q28,Q32 : std_logic := '0';
	signal BTCNT 	   : std_logic_vector (31 downto 0);
	signal BTCNT_temp  : std_logic_vector (31 downto 0) :=(others => '0');
	signal zeros       : std_logic_vector (31 downto 0):= (others => '0');
	signal IP_chosen   : std_logic;
	signal BTCTL       : std_logic_vector(7 downto 0);
	signal BTOUTMD 	   : std_logic;
	signal BTOUTEN     : std_logic;
	signal BTIP_i      : std_logic_vector(1 downto 0);
	signal BTCLR_i	   : std_logic;
	signal BTHOLD_i    : std_logic;
	signal BTSSEL_i	   : std_logic_vector(1 downto 0);
	signal PWM_temp    : std_logic; 
	signal BTCCR0_i, BTCCR1_i: std_logic_vector(31 downto 0);
--	signal BT_irq_temp  : std_logic;
	signal ADD_enb	   : std_logic := '1';
	-- signals for MCLK divider
	signal counter : std_logic_vector(2 downto 0) := "000";
	signal mclk_div2 : std_logic;
	signal mclk_div4 : std_logic;
	signal mclk_div8 : std_logic;
	signal bt_irq_prev : std_logic;
	signal bt_irq_his : std_logic_vector(1 DOWNTO 0);
	signal bt_irq_pulse : std_logic;
	signal bt_irq_res   : std_logic;
BEGIN

	-- Process to divide MCLK
	MCLK_divider: PROCESS(MCLK_i,rst_i)
	BEGIN 
		IF rst_i = '1' THEN 
			counter <= "000";
		ELSIF rising_edge(MCLK_i) THEN
			counter <= counter + 1;
		END IF;
	END PROCESS MCLK_divider;
	
	
	mclk_div2 <= counter(0);
	mclk_div4 <= counter(1);
	mclk_div8 <= counter(2);
/*	
	sync_history: PROCESS (MCLK_i,rst_i) 
	BEGIN 
		IF rst_i = '1' THEN	
			bt_irq_his <= (others => '0');
		ELSIF rising_edge(MCLK_i) THEN
			bt_irq_his(0) <= bt_irq_res;
			bt_irq_his(1) <= bt_irq_his(0);
		END IF;
	END PROCESS sync_history;

	pulse: PROCESS (MCLK_i,rst_i) 
	BEGIN 
		IF rst_i = '1' THEN	
			bt_irq_prev <= '0';
			BT_irq <= '0';
		ELSIF rising_edge(MCLK_i) THEN
			IF bt_irq_his(1) = '1'and bt_irq_prev = '0' THEN
				BT_irq <= '1';
			ELSE 
				BT_irq <= '0';
			END IF;
			bt_irq_prev <= bt_irq_his(1);
		END IF;
	END PROCESS pulse;	
*/	

	-- Write into Basic Timer registers
	
	Latch_update_Registers: PROCESS (MCLK_i,rst_i,we_i) 
	BEGIN 
		IF rst_i = '1' THEN	
			BTCCR0_i <= (others => '0');
			BTCCR1_i <= (others => '0');
			BTCTL    <= (others => '0');
			--BTCNT    <= (others => '0');
		ELSIF falling_edge(MCLK_i) and we_i = '1' THEN
			IF addr_i = addr_BTCCR0 THEN 
				BTCCR0_i <= wdata_i;
			ELSIF addr_i = addr_BTCCR1 THEN 
				BTCCR1_i <= wdata_i;
			ELSIF addr_i = addr_BTCTL THEN	
				BTCTL    <= wdata_i(7 downto 0);
			--ELSIF addr_i = addr_BTCNT THEN 
				--BTCNT    <= wdata_i;
			END IF;
		END IF;
	END PROCESS Latch_update_Registers;			

	--	Divide Basic Timer controller register
	
	BTIP_i 		<=			BTCTL(1 downto 0); 
	BTCLR_i		<=			BTCTL(2);		  
	BTSSEL_i 	<=			BTCTL(4 downto 3); 
	BTHOLD_i	<=			BTCTL(5);		  
	BTOUTEN     <=			BTCTL(6);
	BTOUTMD     <=			BTCTL(7);
	
	-- Initialize parameters

	HEU0_i <= BTCCR0_i;

	clk <=  MCLK_i 		when BTSSEL_i = "00" else
		    mclk_div2   when BTSSEL_i = "01" else
		    mclk_div4   when BTSSEL_i = "10" else
		    mclk_div8   when BTSSEL_i = "11";
													

	BT_irq <= 	HEU0_o when BTIP_i = "00" else
				Q24    when BTIP_i = "01" else
				Q28    when BTIP_i = "10" else
				Q32    when BTIP_i = "11";
				 
	Timer_vec_update : process(clk, BTHOLD_i,BTCLR_i,BTIP_i,zeros,ADD_enb)
	begin
		if (BTCLR_i='1') then
			BTCNT 	   <= zeros;
			BTCNT_temp <= zeros;
			HEU0_o     <= '0';
		elsif ADD_enb = '1' THEN
			if (rising_edge(clk) and BTHOLD_i = '0') then
			BTCNT_temp <= BTCNT_temp + '1';
				if 	(BTIP_i = "00" and BTCNT_temp = HEU0_i) THEN
					BTCNT <= zeros;
					BTCNT_temp <= zeros;
					HEU0_o <= '1';
				elsif (BTIP_i = "01" and BTCNT_temp(23) = '1') then 
					BTCNT <= zeros;
					BTCNT_temp <= zeros;
					Q24 <= '1';
				elsif (BTIP_i = "10" and BTCNT_temp(27) = '1') then 
					BTCNT <= zeros;
					BTCNT_temp <= zeros;
					Q28 <= '1';
				elsif (BTIP_i = "11" and BTCNT_temp(31) = '1') then 
					BTCNT <= zeros;
					BTCNT_temp <= zeros;
					Q32 <= '1';	
				else 
					BTCNT <=  BTCNT_temp;
					HEU0_o 	<= '0';
					Q24 	<= '0';
					Q28 	<= '0';
					Q32 	<= '0';	
				end if;
			end if;
		end if;
	end process;


 -- ========================================================
 --	               PWM OUTPUT
 -- ========================================================

	
	PWM_out <= PWM_temp when BTOUTEN = '1' else '0';

	PWM_temp <= '0' when ((BTOUTMD = '0' and BTCNT < BTCCR1_i) or (BTOUTMD = '1' and BTCCR1_i < BTCNT and BTCNT < BTCCR0_i)) else 
				'1' when ((BTOUTMD = '0' and BTCCR1_i < BTCNT and BTCNT < BTCCR0_i) or (BTOUTMD = '1' and BTCNT < BTCCR1_i)) else '0';

end Inside;