
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.aux_package.all;

ENTITY FIR_Accelerator IS
    GENERIC (
        DATA_WIDTH : INTEGER := 32;
        ADDR_WIDTH : INTEGER := 12
    );
    PORT (
        -- Bus Interface (runs on MCLK)
        mclk_i  : IN STD_LOGIC; -- Main system clock for bus interface
        rst_i   : IN STD_LOGIC;
        addr_i  : IN  STD_LOGIC_VECTOR(ADDR_WIDTH-1 DOWNTO 0);
        wdata_i : IN  STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
        we_i    : IN  STD_LOGIC; -- Write Enable
        re_i    : IN  STD_LOGIC; -- Read Enable
        rdata_o : OUT STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);

        -- FIR Core Clock (potentially slower)
        fir_clk_i : IN STD_LOGIC;
        
        -- Interrupt to CPU
        irq_o    : OUT STD_LOGIC;
		firout_o : OUT STD_LOGIC;
		fifoempty_o : OUT STD_LOGIC
    );
END FIR_Accelerator;

ARCHITECTURE rtl OF FIR_Accelerator IS

    -- Register Address Map 
	constant ADDR_FIRCTL  : natural := 16#82C#;
	constant ADDR_FIRIN   : natural := 16#830#;
	constant ADDR_FIROUT  : natural := 16#834#;
	constant ADDR_COEF0_3 : natural := 16#838#;
	constant ADDR_COEF4_7 : natural := 16#83C#;
	CONSTANT FIROUT_address : STD_LOGIC_VECTOR(11 DOWNTO 0) := x"834";
	--fifo constants
	CONSTANT FIFO_DEPTH      : INTEGER := 8;
    CONSTANT FIFO_ADDR_WIDTH : INTEGER := 3;

    -- Registers
    SIGNAL firctl_reg   : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL coef0_3_reg  : STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
    SIGNAL coef4_7_reg  : STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
	SIGNAL firin_reg    : STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
	
	--bus mux out
	signal rdata_mux_s : std_logic_vector(DATA_WIDTH-1 downto 0);
	   
    --  Signals for controlling fir 
    SIGNAL fir_ena            : STD_LOGIC;
	SIGNAL fir_rst            : STD_LOGIC;
	SIGNAL fifo_empty         : STD_LOGIC := '0';
	SIGNAL fifo_empty_prev    : STD_LOGIC;
	SIGNAL fifo_empty_pulse   : STD_LOGIC;
	SIGNAL fifo_full          : STD_LOGIC;
	SIGNAL fifo_rst           : STD_LOGIC;
    SIGNAL fifo_wen           : STD_LOGIC;
	SIGNAL fifo_ren           : STD_LOGIC := '0';
	SIGNAL fifo_ren_synced    : STD_LOGIC;
	

	
	-- FIFO internal memory
    TYPE fifo IS ARRAY (0 TO FIFO_DEPTH-1) OF STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
    SIGNAL fifo_array_data : fifo;

    -- FIFO Pointers and counter
    SIGNAL wr_ptr  : UNSIGNED(FIFO_ADDR_WIDTH-1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL rd_ptr  : UNSIGNED(FIFO_ADDR_WIDTH-1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL count   : INTEGER RANGE 0 TO FIFO_DEPTH := 0;
    
    -- Data from FIFO to FIR core
    SIGNAL data_from_fifo_to_fir : STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0); -- Data from FIFO to FIR core
	SIGNAL data_from_fifo_to_fir_temp  : STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0); 

    -- Shift register for sample history
    TYPE history_t IS ARRAY (0 TO 7) OF UNSIGNED(23 DOWNTO 0);
    SIGNAL history_s : history_t := (OTHERS => (OTHERS => '0'));
    
    -- Unpacked coefficients
    TYPE coeffs_t IS ARRAY (0 TO 7) OF UNSIGNED(7 DOWNTO 0);
    SIGNAL coeffs : coeffs_t;

    -- Intermediate products from multipliers
    TYPE products_t IS ARRAY (0 TO 7) OF UNSIGNED(31 DOWNTO 0);
    SIGNAL products : products_t;
    
    -- Adder tree intermediate sums
    TYPE sum_array_4_t IS ARRAY (0 TO 3) OF UNSIGNED(31 DOWNTO 0);
    SIGNAL sum_stage1_s : sum_array_4_t;
    
    TYPE sum_array_2_t IS ARRAY (0 TO 1) OF UNSIGNED(31 DOWNTO 0);
    SIGNAL sum_stage2_s : sum_array_2_t;
    
    SIGNAL final_sum_s : UNSIGNED(31 DOWNTO 0); -- This is also a 32-bit unsigned
	
    SIGNAL fir_output : STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
	SIGNAL y_valid : STD_LOGIC := '1';
	
	SIGNAL firifg        : STD_LOGIC := '0';
	signal firifg_prev   : STD_LOGIC := '0';
	SIGNAL FIR_IFG       : STD_LOGIC;
	signal Check		 : STD_LOGIC := '0' ;
	signal fifo_empty_temp : STD_LOGIC;
	

BEGIN
    
	
	-- Instantiation of the clock synchronizer component
    U_CLK_SYNC : clk_synchronizer
	PORT MAP (
        -- Source Domain Connections
        firclk_s_i => fir_clk_i,   
        data_unsync_i   => fir_ena,   
        
        -- Destination Domain Connections
        fifoclk_f_i      => mclk_i,       
        data_sync_o => fifo_ren_synced, 
        
        -- General Connection
        rst_i => rst_i
    );

    ----------------------------------------------------------------
    -- Process 1: Bus Write Logic (on MCLK)
    --  writes from the CPU to the FIR's registers.
    ----------------------------------------------------------------
    Bus_Write_Proc : PROCESS(mclk_i, rst_i)
    BEGIN
        IF rst_i = '1' THEN
            firctl_reg  <= (OTHERS => '0');
            coef0_3_reg <= (OTHERS => '0');
            coef4_7_reg <= (OTHERS => '0');
			firin_reg   <= (OTHERS => '0');
			-------------------------------------------
        ELSIF falling_edge(mclk_i) THEN
            IF we_i = '1' THEN
				case to_integer(unsigned(addr_i)) is
					when ADDR_FIRCTL =>
						  firctl_reg(7 downto 4) <= wdata_i(7 downto 4);
						  firctl_reg(1 downto 0) <= wdata_i(1 downto 0);
					when ADDR_FIRIN   => firin_reg   <= wdata_i;
					when ADDR_COEF0_3 => coef0_3_reg <= wdata_i;
					when ADDR_COEF4_7 => coef4_7_reg <= wdata_i;
					when others => null;
				end case;    
			ELSIF firctl_reg(5) = '1' then 
				firctl_reg(5) <= '0';
			end if;
        END IF;
    END PROCESS Bus_Write_Proc;
	
	fir_ena     <= firctl_reg(0);
	fir_rst     <= firctl_reg(1);
	fifo_rst    <= firctl_reg(4);
    fifo_wen    <= firctl_reg(5);
	
	with to_integer(unsigned(addr_i)) select
		rdata_mux_s <=  (DATA_WIDTH-1 downto 8 => '0') &firctl_reg(7 downto 4) & fifo_full & fifo_empty & firctl_reg(1 downto 0)     when ADDR_FIRCTL,
						fir_output                                        when ADDR_FIROUT,
						coef0_3_reg                                       when ADDR_COEF0_3,
						coef4_7_reg                                       when ADDR_COEF4_7,
						firin_reg                                         when ADDR_FIRIN,
						(others => 'Z')                                   when others;
						
		rdata_o <= rdata_mux_s when re_i = '1' else (others => 'Z');
	 ----------------------------------------------------------------
    --  FIFO Logic (on MCLK)
    ----------------------------------------------------------------
    fifo_proc : PROCESS(mclk_i, rst_i)
    BEGIN
        IF rst_i = '1' THEN
            wr_ptr <= (OTHERS => '0');
            rd_ptr <= (OTHERS => '0');
            count  <= 0;
			fifo_empty_prev <= '1';
			fifo_array_data <= (OTHERS => (OTHERS => '0')); 
        ELSIF rising_edge(mclk_i) THEN
            IF fifo_rst = '1' THEN -- Check for FIFO reset bit from control register
                wr_ptr <= (OTHERS => '0');
                rd_ptr <= (OTHERS => '0');
                count  <= 0;
            ELSE 
				fifo_empty_prev <= fifo_empty;
				
                -- Write operation
                IF (fifo_wen = '1' AND fifo_full = '0') THEN
                    fifo_array_data(to_integer(wr_ptr)) <= firin_reg;
                    wr_ptr <= wr_ptr + 1;
                END IF;

                -- Read operation
                IF (fifo_ren_synced = '1' AND fifo_empty = '0') THEN
                    rd_ptr <= rd_ptr + 1;	
                END IF;
            
                -- Counter logic
                IF (fifo_wen = '1' AND fifo_full = '0' AND (fifo_ren_synced = '0' OR fifo_empty = '1')) THEN
                    count <= count + 1;
                ELSIF (fifo_ren_synced = '1' AND fifo_empty = '0' AND (fifo_wen = '0' OR fifo_full = '1')) THEN
                    count <= count - 1;
                END IF;
				
            END IF;
        END IF;
    END PROCESS fifo_proc;

    -- Combinational logic for FIFO outputs
    data_from_fifo_to_fir_temp <= fifo_array_data(to_integer(rd_ptr));
    data_from_fifo_to_fir <= data_from_fifo_to_fir_temp when data_from_fifo_to_fir_temp(24) = '0' else X"FFFFFFFF";
    fifo_full  <= '1' WHEN count = FIFO_DEPTH ELSE '0';

---Calculate coefficients-------------
	coeffs(0) <= unsigned(coef0_3_reg(7  downto 0));
	coeffs(1) <= unsigned(coef0_3_reg(15 downto 8));
	coeffs(2) <= unsigned(coef0_3_reg(23 downto 16));
	coeffs(3) <= unsigned(coef0_3_reg(31 downto 24));
	coeffs(4) <= unsigned(coef4_7_reg(7  downto 0));
	coeffs(5) <= unsigned(coef4_7_reg(15 downto 8));
	coeffs(6) <= unsigned(coef4_7_reg(23 downto 16));
	coeffs(7) <= unsigned(coef4_7_reg(31 downto 24));



    ----------------------------------------------------------------
    -- FIR Core Synchronous Logic (on FIRCLK)
    ----------------------------------------------------------------
FIR_Core_Proc : PROCESS(fir_clk_i, rst_i,addr_i,re_i,count,fir_rst)
    variable products_v   : products_t    := (others => (others => '0'));
    variable sum_stage1_v : sum_array_4_t := (others => (others => '0'));
    variable sum_stage2_v : sum_array_2_t := (others => (others => '0'));
    variable final_sum_v  : UNSIGNED(31 DOWNTO 0) := (others => '0');
	variable history_temp : history_t     := (others => (others => '0'));
	variable firifg_temp  : STD_LOGIC := '0';
	variable fifo_empty_temp : STD_LOGIC := '0';
begin
    if rst_i = '1' or fir_rst = '1' then
        history_s <= (others => (others => '0'));
		fifo_empty_temp := '0';
	elsif addr_i = FIROUT_address and re_i = '1' THEN
			firifg_temp := '0';	
			if count = 0 THEN
			fifo_empty_temp := '1' ;
			else 
			fifo_empty_temp := '0' ;
			END IF;
    elsif rising_edge(fir_clk_i) then

		if (fir_ena = '1' and fifo_empty_temp = '0') then

			--history_s(0) <= unsigned(data_from_fifo_to_fir(23 downto 0));
			--history_s(1 to 7) <= history_s(0 to 6);
			history_temp(0) := unsigned(data_from_fifo_to_fir(23 downto 0));
			history_temp(1 to 7) := history_s(0 to 6);
			
			products_v(0) := history_temp(0) * coeffs(0);
			products_v(1) := history_temp(1) * coeffs(1);
			products_v(2) := history_temp(2) * coeffs(2);
			products_v(3) := history_temp(3) * coeffs(3);
			products_v(4) := history_temp(4) * coeffs(4);
			products_v(5) := history_temp(5) * coeffs(5);
			products_v(6) := history_temp(6) * coeffs(6);
			products_v(7) := history_temp(7) * coeffs(7);
			
			Check <= '1';
			sum_stage1_v(0) := resize(products_v(0) + products_v(1), 32);
			sum_stage1_v(1) := resize(products_v(2) + products_v(3), 32);
			sum_stage1_v(2) := resize(products_v(4) + products_v(5), 32);
			sum_stage1_v(3) := resize(products_v(6) + products_v(7), 32);

			sum_stage2_v(0) := resize(sum_stage1_v(0) + sum_stage1_v(1), 32);
			sum_stage2_v(1) := resize(sum_stage1_v(2) + sum_stage1_v(3), 32);

			final_sum_v := resize(sum_stage2_v(0) + sum_stage2_v(1), 32);
			
			if final_sum_v /= X"00000000" then
				firifg_temp := '1';
			else 
				firifg_temp := '0';
			end if;

			fir_output(23 downto 0) <= std_logic_vector(final_sum_v(31 downto 8));
			fir_output(31  downto 24) <= (others => '0');
			--y_valid <= '0';
			history_s(0 to 7) <= history_temp(0 to 7);
		end if;
       -- end if;
	  else 
    end if;
	IF count /= 0 THEN 
			fifo_empty_temp := '0';
	END IF;
	firifg <= firifg_temp;
	fifo_empty <= fifo_empty_temp;
end process;
	
	FIRIFG_pro:
	process( mclk_i)
	BEGIN
		IF rising_edge(mclk_i) then
			firifg_prev <=  firifg;
		END if;
	end process;
	
	FIR_IFG <= '1' when (firifg ='1' AND firifg_prev = '0') ELSE '0';
	
	fifo_empty_pulse <= '1' WHEN (fifo_empty = '1' AND fifo_empty_prev = '0') ELSE '0';
	
	irq_o <= FIR_IFG or fifo_empty_pulse;
	fifoempty_o <= fifo_empty;
	firout_o <= firifg;
    

END  rtl;