library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_TOP_EMU is
end tb_TOP_EMU;

architecture Behavioral of tb_TOP_EMU is

    -- =========================================================================
    -- Composant FPGA (le design à tester)
    -- =========================================================================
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

    -- =========================================================================
    -- Composant Émulateur DS18S20 (fourni par l'enseignant)
    -- =========================================================================
    component top_level_emu_ds12s20
    port (
        reset_n             : in  std_logic;
        one_wire_in         : in  std_logic;
        one_wire_out        : out std_logic;
        flag_error_no_init  : out std_logic;
        flag_error_init     : out std_logic;
        flag_error_write    : out std_logic;
        flag_error_rom      : out std_logic;
        flag_error_ram_44   : out std_logic;
        flag_error_ram_wait : out std_logic;
        flag_error_ram_be   : out std_logic;
        flag_error_read     : out std_logic;
        rom_command         : out std_logic_vector(7 downto 0);
        ram_command         : out std_logic_vector(7 downto 0);
        temp_reg            : in  std_logic_vector(8 downto 0);
        INIT_ANSWER         : in  time;
        PRESENCE_PULSE      : in  time;
        no_answer_to_init   : in  std_logic
    );
    end component;

    -- =========================================================================
    -- Signaux
    -- =========================================================================

    -- Horloge et Reset
    constant CLK_PERIOD : time := 10 ns;
    signal clk100       : STD_LOGIC := '0';
    signal reset        : STD_LOGIC := '0';
    signal reset_n      : STD_LOGIC := '1';

    -- Déclenchement
    signal start_cycle  : STD_LOGIC := '0';

    -- Bus 1-Wire partagé (open-drain avec pull-up)
    signal fpga_ow_out  : STD_LOGIC;     -- Sortie du FPGA (tristate : '0' ou 'Z')
    signal emu_ow_out   : STD_LOGIC;     -- Sortie de l'émulateur ('0' ou 'Z')
    signal onewire_bus  : STD_LOGIC;     -- Bus résolu (modèle du fil physique)

    -- Sorties FPGA
    signal data_read_leds : STD_LOGIC_VECTOR(8 downto 0);
    signal init_done_led  : STD_LOGIC;
    signal write_done_led : STD_LOGIC;
    signal read_done_led  : STD_LOGIC;
    signal cycle_done_led : STD_LOGIC;
    signal error_led      : STD_LOGIC;
    signal anodes         : STD_LOGIC_VECTOR(7 downto 0);
    signal segments       : STD_LOGIC_VECTOR(6 downto 0);
    signal dp_out         : STD_LOGIC;

    -- Drapeaux d'erreur de l'émulateur
    signal flag_error_no_init  : STD_LOGIC;
    signal flag_error_init     : STD_LOGIC;
    signal flag_error_write    : STD_LOGIC;
    signal flag_error_rom      : STD_LOGIC;
    signal flag_error_ram_44   : STD_LOGIC;
    signal flag_error_ram_wait : STD_LOGIC;
    signal flag_error_ram_be   : STD_LOGIC;
    signal flag_error_read     : STD_LOGIC;
    signal rom_command         : STD_LOGIC_VECTOR(7 downto 0);
    signal ram_command         : STD_LOGIC_VECTOR(7 downto 0);

    -- =========================================================================
    -- Configuration de la température de test
    -- =========================================================================
    -- 25.5°C => signe=0, magnitude=51 => "000110011"
    constant TEMP_TEST : std_logic_vector(8 downto 0) := "000110011";

    -- Paramètres de timing de l'émulateur (valeurs typiques du DS18S20)
    constant C_INIT_ANSWER    : time := 30 us;   -- Délai avant Presence Pulse (15-60 µs)
    constant C_PRESENCE_PULSE : time := 120 us;  -- Durée du Presence Pulse (60-240 µs)

begin

    -- =========================================================================
    -- Modèle Open-Drain du Bus 1-Wire avec Pull-Up
    -- Si l'un des deux côtés tire à '0', le bus est à '0'.
    -- Sinon le bus est à '1' (résistance de tirage).
    -- =========================================================================
    onewire_bus <= '0' when (fpga_ow_out = '0' or emu_ow_out = '0') else '1';

    -- Reset actif bas pour l'émulateur (inversé par rapport au Top FPGA)
    reset_n <= not reset;

    -- =========================================================================
    -- Instanciation du design FPGA (UUT)
    -- =========================================================================
    UUT_FPGA: Top port map (
        clk100         => clk100,
        reset          => reset,
        start_cycle    => start_cycle,
        onewire_in     => onewire_bus,      -- Le FPGA lit le bus partagé
        onewire_out    => fpga_ow_out,      -- Le FPGA écrit sur le bus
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

    -- =========================================================================
    -- Instanciation de l'émulateur DS18S20
    -- =========================================================================
    UUT_EMU: top_level_emu_ds12s20 port map (
        reset_n             => reset_n,
        one_wire_in         => onewire_bus,      -- L'émulateur lit le bus partagé
        one_wire_out        => emu_ow_out,       -- L'émulateur écrit sur le bus
        flag_error_no_init  => flag_error_no_init,
        flag_error_init     => flag_error_init,
        flag_error_write    => flag_error_write,
        flag_error_rom      => flag_error_rom,
        flag_error_ram_44   => flag_error_ram_44,
        flag_error_ram_wait => flag_error_ram_wait,
        flag_error_ram_be   => flag_error_ram_be,
        flag_error_read     => flag_error_read,
        rom_command         => rom_command,
        ram_command         => ram_command,
        temp_reg            => TEMP_TEST,        -- Température fixée à 25.5°C
        INIT_ANSWER         => C_INIT_ANSWER,
        PRESENCE_PULSE      => C_PRESENCE_PULSE,
        no_answer_to_init   => '0'               -- Le capteur répond toujours
    );

    -- =========================================================================
    -- Horloge 100 MHz
    -- =========================================================================
    process
    begin
        clk100 <= '0';
        wait for CLK_PERIOD/2;
        clk100 <= '1';
        wait for CLK_PERIOD/2;
    end process;

    -- =========================================================================
    -- Stimuli : Reset global puis déclenchement du cycle de mesure
    -- =========================================================================
    process
    begin
        -- Reset
        reset <= '1';
        wait for 200 ns;
        reset <= '0';
        wait for 500 ns;

        -- Déclenchement du cycle Master Protocol
        start_cycle <= '1';
        wait for 50 ns;
        start_cycle <= '0';

        -- Attente de la fin du cycle complet
        -- (Init -> Write 0xCC -> Write 0x44 -> WAIT_CONV -> Init -> Write 0xCC -> Write 0xBE -> Read 9 bits)
        wait until cycle_done_led = '1' for 20 ms;

        -- Vérifications
        if cycle_done_led = '1' then
            report "=== CYCLE TERMINE AVEC SUCCES ===" severity note;
            report "data_read_leds = " & integer'image(to_integer(unsigned(data_read_leds))) severity note;
        else
            report "=== TIMEOUT : LE CYCLE N'A PAS TERMINE DANS LES 20 ms ===" severity warning;
        end if;

        -- Vérification des erreurs côté émulateur
        if flag_error_no_init = '1' then
            report "ERREUR EMU : Pas d'init détectée" severity warning;
        end if;
        if flag_error_init = '1' then
            report "ERREUR EMU : Init incorrecte" severity warning;
        end if;
        if flag_error_write = '1' then
            report "ERREUR EMU : Écriture incorrecte" severity warning;
        end if;
        if flag_error_rom = '1' then
            report "ERREUR EMU : Commande ROM incorrecte" severity warning;
        end if;
        if flag_error_ram_44 = '1' then
            report "ERREUR EMU : Commande 0x44 incorrecte" severity warning;
        end if;
        if flag_error_ram_be = '1' then
            report "ERREUR EMU : Commande 0xBE incorrecte" severity warning;
        end if;
        if flag_error_read = '1' then
            report "ERREUR EMU : Lecture incorrecte" severity warning;
        end if;

        -- Vérification de la valeur lue
        if data_read_leds = TEMP_TEST then
            report "=== TEMPERATURE CORRECTEMENT LUE : 25.5 C ===" severity note;
        else
            report "=== TEMPERATURE INCORRECTE ! ===" severity warning;
        end if;

        wait for 1 ms;
        wait;
    end process;

end Behavioral;
