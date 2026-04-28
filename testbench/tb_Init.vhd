library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_Init is
end tb_Init;

architecture Behavioral of tb_Init is

    -- Constantes
    constant clk100_period : time := 10 ns;

    -- Signaux internes
    signal clk100            : std_logic := '0';
    signal Reset_sync_clk100 : std_logic := '0';
    signal onewire_in_clk100 : std_logic := '1';
    signal enable_init       : std_logic := '0';
    signal clken_10us        : std_logic := '0';
    signal clken_1us         : std_logic := '0';
    signal INIT_DONE         : std_logic;
    signal onewire_out_clk100: std_logic;
    signal etat_dbg          : std_logic_vector(2 downto 0);

    -- Compteurs pour signaux enable
    signal cnt_1us  : integer range 0 to 99 := 0;
    signal cnt_10us : integer range 0 to 999 := 0;

begin

    -- Instanciation du module Init
    uut: entity work.Init
        port map (
            clk100             => clk100,
            Reset_sync_clk100  => Reset_sync_clk100,
            onewire_in_clk100  => onewire_in_clk100,
            enable_init        => enable_init,
            clken_10us         => clken_10us,
            clken_1us          => clken_1us,
            INIT_DONE          => INIT_DONE,
            onewire_out_clk100 => onewire_out_clk100,
            etat_dbg           => etat_dbg
        );

    -- Horloge 100 MHz
    clk_process : process
    begin
        clk100 <= '0';
        wait for clk100_period/2;
        clk100 <= '1';
        wait for clk100_period/2;
    end process;

    -- Génération des signaux pulse (clken_1us et clken_10us)
    process(clk100)
    begin
        if rising_edge(clk100) then
            if cnt_1us = 99 then
                cnt_1us <= 0;
                clken_1us <= '1';
            else
                cnt_1us <= cnt_1us + 1;
                clken_1us <= '0';
            end if;
            
            if cnt_10us = 999 then
                cnt_10us <= 0;
                clken_10us <= '1';
            else
                cnt_10us <= cnt_10us + 1;
                clken_10us <= '0';
            end if;
        end if;
    end process;

    -- Processus de stimulus
    stim_proc: process
    begin
        -- Reset initial
        Reset_sync_clk100 <= '1';
        onewire_in_clk100 <= '1';
        enable_init <= '0';
        wait for 100 ns;
        Reset_sync_clk100 <= '0';
        wait for 100 ns;

        -----------------------------------------------------------
        -- CAS 1 : Succès Nominal
        -----------------------------------------------------------
        enable_init <= '1';
        wait until rising_edge(clk100) and etat_dbg = "001"; -- WRITE
        enable_init <= '0';

        -- On attend que le maître relâche le bus (fin de WRITE)
        wait until rising_edge(clk100) and onewire_out_clk100 = '1';
        
        -- Le slave attend 30us
        wait for 30 us;
        onewire_in_clk100 <= '0'; -- Presence pulse
        
        -- Le slave maintient à 0 pendant 120us
        wait for 120 us;
        onewire_in_clk100 <= '1';
        
        -- On attend la fin de la procédure
        wait until rising_edge(clk100) and INIT_DONE = '1';
        wait until rising_edge(clk100) and etat_dbg = "000"; -- Retour IDLE
        wait for 50 us;

        -----------------------------------------------------------
        -- CAS 2 : Erreur - Réponse trop rapide (< 15us)
        -----------------------------------------------------------
        enable_init <= '1';
        wait until rising_edge(clk100) and etat_dbg = "001"; -- WRITE
        enable_init <= '0';

        wait until rising_edge(clk100) and onewire_out_clk100 = '1';
        
        -- Réponse après seulement 5us
        wait for 5 us;
        onewire_in_clk100 <= '0';
        
        -- Doit passer en ERROR (110)
        wait until rising_edge(clk100) and etat_dbg = "110"; 
        wait until rising_edge(clk100) and etat_dbg = "000"; -- Retour IDLE
        onewire_in_clk100 <= '1';
        wait for 50 us;

        -----------------------------------------------------------
        -- CAS 3 : Erreur - Timeout (> 60us sans réponse)
        -----------------------------------------------------------
        enable_init <= '1';
        wait until rising_edge(clk100) and etat_dbg = "001"; -- WRITE
        enable_init <= '0';

        wait until rising_edge(clk100) and onewire_out_clk100 = '1';
        
        -- Le slave ne répond pas (onewire_in reste à 1)
        -- Doit passer en ERROR après 60us
        wait until rising_edge(clk100) and etat_dbg = "110"; 
        wait until rising_edge(clk100) and etat_dbg = "000"; -- Retour IDLE
        
        wait for 100 us;
    end process;

end Behavioral;
