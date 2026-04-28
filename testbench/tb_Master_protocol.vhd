library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Master_Protocol_tb is
end Master_Protocol_tb;

architecture Behavioral of Master_Protocol_tb is

    -- Component Declaration
    component Master_Protocol
    Port (
        clk100             : in  std_logic;
        Reset_sync_clk100  : in  std_logic;
        clken_1ms          : in  std_logic;
        cycle_start        : in  std_logic;
        init_done          : in  std_logic;
        init_error         : in  std_logic;
        start_init         : out std_logic;
        write_octet_done   : in  std_logic;
        start_write_octet  : out std_logic;
        octet_in           : out std_logic_vector(7 downto 0);
        read_done          : in  std_logic;
        start_read         : out std_logic;
        cycle_done         : out std_logic;
        error_out          : out std_logic
    );
    end component;

    -- Signals
    signal clk100             : std_logic := '0';
    signal Reset_sync_clk100  : std_logic := '0';
    signal clken_1ms          : std_logic := '0';
    signal cycle_start        : std_logic := '0';
    
    signal init_done          : std_logic := '0';
    signal init_error         : std_logic := '0';
    signal start_init         : std_logic;
    
    signal write_octet_done   : std_logic := '0';
    signal start_write_octet  : std_logic;
    signal octet_in           : std_logic_vector(7 downto 0);
    
    signal read_done          : std_logic := '0';
    signal start_read         : std_logic;
    
    signal cycle_done         : std_logic;
    signal error_out          : std_logic;

    -- Constants
    constant CLK_PERIOD : time := 10 ns;

begin

    -- Instantiate the Unit Under Test (UUT)
    uut: Master_Protocol PORT MAP (
        clk100 => clk100,
        Reset_sync_clk100 => Reset_sync_clk100,
        clken_1ms => clken_1ms,
        cycle_start => cycle_start,
        init_done => init_done,
        init_error => init_error,
        start_init => start_init,
        write_octet_done => write_octet_done,
        start_write_octet => start_write_octet,
        octet_in => octet_in,
        read_done => read_done,
        start_read => start_read,
        cycle_done => cycle_done,
        error_out => error_out
    );

    -- Clock process definitions
    clk_process :process
    begin
        clk100 <= '0';
        wait for CLK_PERIOD/2;
        clk100 <= '1';
        wait for CLK_PERIOD/2;
    end process;

    -- Stimulus process
    stim_proc: process
    begin		
        -- Reset
        Reset_sync_clk100 <= '1';
        wait for 2 * CLK_PERIOD;
        Reset_sync_clk100 <= '0';
        wait for 2 * CLK_PERIOD;

        -- Démarrage du cycle
        cycle_start <= '1';
        wait for CLK_PERIOD;
        cycle_start <= '0';

        -- Observation de la requête d'init
        wait until rising_edge(clk100) and start_init = '1';
        wait for 2 * CLK_PERIOD;
        
        -- Simulation de la fin de l'init
        init_done <= '1';
        wait for CLK_PERIOD;
        init_done <= '0';

        -- Observation de la requête d'écriture (Skip ROM : x"CC")
        wait until rising_edge(clk100) and start_write_octet = '1';
        wait for 2 * CLK_PERIOD;
        write_octet_done <= '1';
        wait for CLK_PERIOD;
        write_octet_done <= '0';

        -- Observation de la requête d'écriture (Convert T : x"44")
        wait until rising_edge(clk100) and start_write_octet = '1';
        wait for 2 * CLK_PERIOD;
        write_octet_done <= '1';
        wait for CLK_PERIOD;
        write_octet_done <= '0';

        -- Période d'attente de conversion (Génération rapide de 800 coups de clken_1ms)
        for i in 0 to 799 loop
            clken_1ms <= '1';
            wait for CLK_PERIOD;
            clken_1ms <= '0';
            wait for CLK_PERIOD;
        end loop;

        -- Observation de la 2nde requête d'init
        wait until rising_edge(clk100) and start_init = '1';
        wait for 2 * CLK_PERIOD;
        
        -- Fin de la 2nde init
        init_done <= '1';
        wait for CLK_PERIOD;
        init_done <= '0';

        -- Requête d'écriture (Skip ROM : x"CC")
        wait until rising_edge(clk100) and start_write_octet = '1';
        wait for 2 * CLK_PERIOD;
        write_octet_done <= '1';
        wait for CLK_PERIOD;
        write_octet_done <= '0';

        -- Requête d'écriture (Read Scratchpad : x"BE")
        wait until rising_edge(clk100) and start_write_octet = '1';
        wait for 2 * CLK_PERIOD;
        write_octet_done <= '1';
        wait for CLK_PERIOD;
        write_octet_done <= '0';

        -- Observation de la requête de lecture
        wait until rising_edge(clk100) and start_read = '1';
        wait for 2 * CLK_PERIOD;
        
        -- Simulation de la fin de lecture
        read_done <= '1';
        wait for CLK_PERIOD;
        read_done <= '0';

        -- Attente observation cycle_done
        wait for 50 ns;

        wait;
    end process;

end Behavioral;
