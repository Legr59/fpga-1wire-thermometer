library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_TOP is
end tb_TOP;

architecture Behavioral of tb_TOP is

    component Top
    Port ( 
        clk100            : in STD_LOGIC;
        reset             : in STD_LOGIC;
        start_cycle       : in STD_LOGIC;
        onewire_in        : in STD_LOGIC;
        onewire_out       : out STD_LOGIC;
        data_read_leds    : out STD_LOGIC_VECTOR(8 downto 0);
        init_done_led     : out STD_LOGIC;
        write_done_led    : out STD_LOGIC;
        read_done_led     : out STD_LOGIC;
        cycle_done_led    : out STD_LOGIC;
        error_led         : out STD_LOGIC;
        anodes            : out STD_LOGIC_VECTOR (7 downto 0);
        segments          : out STD_LOGIC_VECTOR (6 downto 0);
        dp_out            : out STD_LOGIC
    );
    end component;

    signal clk100      : STD_LOGIC := '0';
    signal reset       : STD_LOGIC := '0';
    signal start_cycle : STD_LOGIC := '0';
    signal onewire_in  : STD_LOGIC := '1';

    signal onewire_out    : STD_LOGIC;
    signal data_read_leds : STD_LOGIC_VECTOR(8 downto 0);
    signal init_done_led  : STD_LOGIC;
    signal write_done_led : STD_LOGIC;
    signal read_done_led  : STD_LOGIC;
    signal cycle_done_led : STD_LOGIC;
    signal error_led      : STD_LOGIC;
    signal anodes         : STD_LOGIC_VECTOR (7 downto 0);
    signal segments       : STD_LOGIC_VECTOR (6 downto 0);
    signal dp_out         : STD_LOGIC;

    constant CLK_PERIOD : time := 10 ns;

    -- Température de test : 25.5 °C => signe=0, magnitude=51 => "000110011"
    constant TEMP_DATA : std_logic_vector(8 downto 0) := "000110011";

begin

    uut: Top port map (
        clk100         => clk100,
        reset          => reset,
        start_cycle    => start_cycle,
        onewire_in     => onewire_in,
        onewire_out    => onewire_out,
        data_read_leds => data_read_leds,
        init_done_led  => init_done_led,
        write_done_led => write_done_led,
        read_done_led  => read_done_led,
        cycle_done_led => cycle_done_led,
        error_led      => error_led,
        anodes         => anodes,
        segments       => segments,
        dp_out         => dp_out
    );

    -- Horloge 100 MHz
    process
    begin
        clk100 <= '0';
        wait for CLK_PERIOD/2;
        clk100 <= '1';
        wait for CLK_PERIOD/2;
    end process;

    -- Stimuli : Reset + Déclenchement du cycle
    process
    begin
        reset <= '1';
        wait for 100 ns;
        reset <= '0';
        wait for 200 ns;

        start_cycle <= '1';
        wait for 50 ns;
        start_cycle <= '0';

        wait;
    end process;

    -- ================================================================
    -- Émulation du capteur DS18B20 (temps accélérés ×100)
    --
    -- Avec time_generation accéléré :
    --   "1 µs" réel = 10 ns simulé  (clken_1us chaque cycle)
    --   "10 µs" réel = 100 ns simulé (clken_10us tous les 10 cycles)
    --   "1 ms" réel = 1 µs simulé   (clken_1ms tous les 100 cycles)
    --
    -- Init WRITE tire la ligne basse 50×100ns = 5 µs
    -- Fenêtre de présence valide : 150-600 ns après relâchement
    -- Presence pulse valide : 600 ns à 2.4 µs
    -- ================================================================
    process
    begin
        onewire_in <= '1';

        -- ==========================================
        -- PHASE 1 : Premier Reset + Presence Pulse
        -- ==========================================
        wait until onewire_out = '0';        -- Le maître tire la ligne à 0
        wait for 4 us;                       -- On confirme : le Reset dure ~5 µs (accéléré)
        wait until onewire_out = '1';        -- Le maître relâche
        wait for 200 ns;                     -- Délai avant présence (fenêtre 150-600 ns)
        onewire_in <= '0';                   -- Presence Pulse
        wait for 1 us;                       -- Durée du pulse (fenêtre 600 ns - 2.4 µs)
        onewire_in <= '1';

        -- ==========================================
        -- PHASE 2 : Write 0xCC + Write 0x44 (16 bits)
        -- On laisse passer sans interférer
        -- ==========================================
        for i in 0 to 15 loop
            wait until onewire_out = '0';    -- Début du Write Time Slot
            wait until onewire_out = '1';    -- Fin du Write Time Slot
        end loop;

        -- ==========================================
        -- PHASE 3 : WAIT_CONV (quasi instantané)
        --           puis deuxième Reset + Presence
        -- ==========================================
        wait until onewire_out = '0';        -- 2ème Reset
        wait for 4 us;
        wait until onewire_out = '1';
        wait for 200 ns;
        onewire_in <= '0';                   -- Presence Pulse
        wait for 1 us;
        onewire_in <= '1';

        -- ==========================================
        -- PHASE 4 : Write 0xCC + Write 0xBE (16 bits)
        -- ==========================================
        for i in 0 to 15 loop
            wait until onewire_out = '0';
            wait until onewire_out = '1';
        end loop;

        -- ==========================================
        -- PHASE 5 : Read 9 bits de température
        -- Le maître tire brièvement (~20 ns) la ligne
        -- puis relâche et échantillonne à ~120 ns.
        -- L'esclave place son bit sur la ligne.
        -- ==========================================
        for i in 0 to 8 loop
            wait until onewire_out = '0';    -- Le maître initie un Read Time Slot
            wait for 30 ns;                  -- Petit délai de réaction
            onewire_in <= TEMP_DATA(i);      -- On place le bit (LSB first)
            wait for 500 ns;                 -- On maintient le bit
            onewire_in <= '1';               -- Relâchement
        end loop;

        -- ==========================================
        -- FIN : data_read_leds doit afficher "000110011"
        -- ==========================================
        wait for 5 us;

        wait;
    end process;

end Behavioral;
