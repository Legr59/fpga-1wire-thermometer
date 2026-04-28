library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Master_Protocol is
    Port (
        clk100             : in  std_logic;
        Reset_sync_clk100  : in  std_logic;
        clken_1ms          : in  std_logic;
        cycle_start        : in  std_logic;
        -- Interface INIT
        init_done          : in  std_logic;
        init_error         : in  std_logic;
        start_init         : out std_logic;
        -- Interface top_write
        write_octet_done   : in  std_logic;
        start_write_octet  : out std_logic;
        octet_in           : out std_logic_vector(7 downto 0);
        -- Interface Read_cmpl
        read_done          : in  std_logic;
        start_read         : out std_logic;
        -- Sorties
        cycle_done         : out std_logic;
        error_out          : out std_logic
    );
end Master_Protocol;

architecture Behavioral of Master_Protocol is

    type state_type is (IDLE, INIT, WRITE, WAIT_CONV, READ, ERROR);

    type rom_type is array (0 to 3) of std_logic_vector(7 downto 0);
    constant CMD_ROM : rom_type := (x"CC", x"44", x"CC", x"BE");

    signal current_state  : state_type;
    signal step           : integer range 0 to 3;
    signal ms_cnt         : integer range 0 to 799;
    
    signal init_started   : std_logic;
    signal write_started  : std_logic;
    signal read_started   : std_logic;

begin

    process(clk100, Reset_sync_clk100)
    begin
        if Reset_sync_clk100 = '1' then
            current_state     <= IDLE;
            step              <= 0;
            ms_cnt            <= 0;
            init_started      <= '0';
            write_started     <= '0';
            read_started      <= '0';
            start_init        <= '0';
            start_write_octet <= '0';
            start_read        <= '0';
            octet_in          <= (others => '0');
            cycle_done        <= '0';
            error_out         <= '0';

        elsif rising_edge(clk100) then
            -- Valeurs par défaut des impulsions
            start_init        <= '0';
            start_write_octet <= '0';
            start_read        <= '0';
            cycle_done        <= '0';

            case current_state is

                -- Attente du déclenchement global
                when IDLE =>
                    step          <= 0;
                    init_started  <= '0';
                    write_started <= '0';
                    read_started  <= '0';
                    if cycle_start = '1' then
                        current_state <= INIT;
                    end if;

                -- Lance l'init et attend la réponse
                when INIT =>
                    if init_started = '0' then
                        start_init   <= '1';   -- impulsion 1 cycle
                        init_started <= '1';
                    elsif init_error = '1' then
                        current_state <= ERROR;
                    elsif init_done = '1' then
                        init_started  <= '0';
                        write_started <= '0';
                        current_state <= WRITE;
                    end if;

                -- Envoie CMD_ROM(step) via top_write
                when WRITE =>
                    octet_in <= CMD_ROM(step);
                    if write_started = '0' then
                        start_write_octet <= '1';   -- impulsion 1 cycle
                        write_started     <= '1';
                    elsif write_octet_done = '1' then
                        write_started <= '0';
                        if step = 1 then
                            -- Fini d'écrire 0x44 (Convert T) → attendre 800ms
                            step          <= step + 1;
                            current_state <= WAIT_CONV;
                        elsif step = 3 then
                            -- Fini d'écrire 0xBE (Read Scratchpad) → On lance la lecture !
                            current_state <= READ;
                        else
                            -- Passer à l'octet suivant (step 0→1, step 2→3)
                            step <= step + 1;
                            -- reste en WRITE
                        end if;
                    end if;

                -- Attendre 800ms (Conversion température)
                when WAIT_CONV =>
                    if clken_1ms = '1' then
                        if ms_cnt = 0 then
                            ms_cnt        <= 0;
                            init_started  <= '0';
                            current_state <= INIT; -- Démarre le 2e cycle (Skip ROM + Read)
                        else
                            ms_cnt <= ms_cnt + 1;
                        end if;
                    end if;

                -- Lance la lecture des données via Read_cmpl
                when READ =>
                    if read_started = '0' then
                        start_read   <= '1';   -- Impulsion pour démarrer Read_cmpl
                        read_started <= '1';
                    elsif read_done = '1' then
                        read_started  <= '0';
                        cycle_done    <= '1';  -- Signale Fin Globale
                        current_state <= IDLE;
                    end if;

                -- Présence non détectée, seul un reset relance ou nouvel appui 
                -- (On peut aussi repasser en IDLE auto, mais ici on attend)
                when ERROR =>
                    error_out <= '1';

            end case;
        end if;
    end process;

end Behavioral;
