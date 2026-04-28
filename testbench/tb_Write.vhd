library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_Write is
end tb_Write;

architecture Behavioral of tb_Write is

    -- Constantes
    constant clk100_period : time := 10 ns;

    -- Signaux internes
    signal clk100            : std_logic := '0';
    signal Reset_sync_clk100 : std_logic := '0';
    signal clken_1us         : std_logic := '0';
    signal enable_write      : std_logic := '0';
    signal data_bit          : std_logic := '0';
    signal write_done        : std_logic;
    signal onewire_out_clk100: std_logic;

    -- Compteur pour signaux enable
    signal cnt_1us : integer range 0 to 99 := 0;

begin

    -- Instanciation du module Write
    uut: entity work.Write
        port map (
            clk100             => clk100,
            Reset_sync_clk100  => Reset_sync_clk100,
            clken_1us          => clken_1us,
            enable_write      => enable_write,
            data_bit           => data_bit,
            write_done         => write_done,
            onewire_out_clk100 => onewire_out_clk100
        );

    -- Horloge 100 MHz
    clk_process : process
    begin
        clk100 <= '0';
        wait for clk100_period/2;
        clk100 <= '1';
        wait for clk100_period/2;
    end process;

    -- Génération du signal clken_1us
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
        end if;
    end process;

    -- Processus de stimulus
    stim_proc: process
    begin
        -- Reset initial
        Reset_sync_clk100 <= '1';
        enable_write <= '0';
        data_bit <= '0';
        wait for 100 ns;
        Reset_sync_clk100 <= '0';
        wait for 100 ns;

        -----------------------------------------------------------
        -- CAS 1 : Écriture d'un '0'
        -----------------------------------------------------------
        wait until rising_edge(clk100);
        data_bit <= '1';
        enable_write <= '1';
        wait for clk100_period;
        enable_write <= '0';
        
        -- On attend la fin de l'écriture
        wait until rising_edge(clk100) and write_done = '1';
        wait for 10 us;

        -----------------------------------------------------------
        -- CAS 2 : Écriture d'un '1'
        -----------------------------------------------------------
        wait until rising_edge(clk100);
        data_bit <= '0';
        enable_write <= '1';
        wait for clk100_period;
        enable_write <= '0';
        
        -- On attend la fin de l'écriture
        wait until rising_edge(clk100) and write_done = '1';
        
        wait for 100 us;
    end process;

end Behavioral;
