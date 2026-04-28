library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Top_Read_tb is
end Top_Read_tb;

architecture Behavioral of Top_Read_tb is

    -- Component Declaration
    component Top_Read
    Port (
        clk100            : IN  STD_LOGIC;
        Reset_sync_clk100 : IN  STD_LOGIC;
        clken_1us         : IN  STD_LOGIC;
        start_read_octet  : IN  STD_LOGIC;
        onewire_in_clk100 : IN  STD_LOGIC;
        data_byte_out     : OUT STD_LOGIC_VECTOR(7 downto 0);
        read_octet_done   : OUT STD_LOGIC;
        onewire_out_clk100: OUT STD_LOGIC
    );
    end component;

    -- Signals
    signal clk100            : STD_LOGIC := '0';
    signal Reset_sync_clk100 : STD_LOGIC := '0';
    signal clken_1us         : STD_LOGIC := '0';
    signal start_read_octet  : STD_LOGIC := '0';
    signal onewire_in_clk100 : STD_LOGIC := '1';
    
    signal data_byte_out     : STD_LOGIC_VECTOR(7 downto 0);
    signal read_octet_done   : STD_LOGIC;
    signal onewire_out_clk100: STD_LOGIC;

    -- Clock period
    constant CLK_PERIOD : time := 10 ns;

begin

    -- Instantiate the Unit Under Test (UUT)
    uut: Top_Read PORT MAP (
        clk100 => clk100,
        Reset_sync_clk100 => Reset_sync_clk100,
        clken_1us => clken_1us,
        start_read_octet => start_read_octet,
        onewire_in_clk100 => onewire_in_clk100,
        data_byte_out => data_byte_out,
        read_octet_done => read_octet_done,
        onewire_out_clk100 => onewire_out_clk100
    );

    -- Clock process
    clk_process :process
    begin
        clk100 <= '0';
        wait for CLK_PERIOD/2;
        clk100 <= '1';
        wait for CLK_PERIOD/2;
    end process;

    -- 1 µs Enable Signal Generation (Tous les 100 cycles d'horloge)
    clken_proc :process
        variable count : integer := 0;
    begin
        wait until rising_edge(clk100);
        if count = 99 then
            clken_1us <= '1';
            count := 0;
        else
            clken_1us <= '0';
            count := count + 1;
        end if;
    end process;

    -- Stimulus process
    stim_proc: process
    begin		
        -- Reset
        Reset_sync_clk100 <= '1';
        wait for 100 ns;
        Reset_sync_clk100 <= '0';
        wait for 100 ns;

        -- Déclenchement de la lecture
        wait until rising_edge(clk100);
        start_read_octet <= '1';
        wait until rising_edge(clk100);
        start_read_octet <= '0';


        
        wait for 1 ms;
        wait;
    end process;

end Behavioral;
