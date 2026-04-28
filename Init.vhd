library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Init is
    Port (
        clk100            : IN  STD_LOGIC;
        Reset_sync_clk100 : IN  STD_LOGIC;
        onewire_in_clk100 : IN  STD_LOGIC;
        enable_init       : IN  STD_LOGIC;
        clken_10us        : IN  STD_LOGIC;
        clken_1us         : IN  STD_LOGIC;
        INIT_DONE         : OUT STD_LOGIC;
        onewire_out_clk100: OUT STD_LOGIC;
        etat_dbg          : OUT STD_LOGIC_VECTOR(2 downto 0)
    );
end Init;

architecture Behavioral of Init is

-- 7 états : on a ajouté ERROR pour gérer les ratés proprement
type state_type is (IDLE, WRITE, VERIF_REMONTEE, ATTENTE_REPONSE, VERIF_REPONSE, DONE, ERROR);

signal current_state : state_type := IDLE;
signal compteur      : integer range 0 to 1023;
signal compteur_Rx   : integer range 0 to 511;

begin

    -- Affichage état sur LEDs (DEBUG)
    etat_dbg <= "000" when current_state = IDLE             else
                "001" when current_state = WRITE            else
                "010" when current_state = VERIF_REMONTEE   else
                "011" when current_state = ATTENTE_REPONSE  else
                "100" when current_state = VERIF_REPONSE    else
                "101" when current_state = DONE             else
                "110" when current_state = ERROR            else
                "111";

    process(Reset_sync_clk100, clk100)
    begin
        if Reset_sync_clk100 = '1' then
            current_state      <= IDLE;
            compteur           <= 0;
            compteur_Rx        <= 0;
            INIT_DONE          <= '0';
            onewire_out_clk100 <= '1';

        elsif rising_edge(clk100) then
            case current_state is

                -- On attend qu'on nous demande de démarrer
                when IDLE =>
                    compteur           <= 0;
                    compteur_Rx        <= 0;
                    INIT_DONE          <= '0';
                    onewire_out_clk100 <= '1';
                    if enable_init = '1' then
                        current_state <= WRITE;
                    end if;

                -- Le maître tire le bus à '0' pendant 500 µs (50 × 10 µs)
                when WRITE =>
                    onewire_out_clk100 <= '0';
                    if clken_10us = '1' then
                        if compteur < 49 then
                            compteur <= compteur + 1;
                        else
                            compteur    <= 0;
                            compteur_Rx <= 0;
                            current_state <= VERIF_REMONTEE;
                        end if;
                    end if;

                -- Le maître relâche le bus et attend que le slave tire à '0'
                -- On compte avec clken_1us le temps que met le bus à remonter,
                -- puis on vérifie que le slave répond dans la bonne fenêtre (15-60 µs)
                --

                when VERIF_REMONTEE =>
                    onewire_out_clk100 <= '1';

                    if clken_10us = '1' then
                        compteur_Rx <= compteur_Rx + 1;
                    end if;

                    if onewire_in_clk100 = '1' then
                        -- Bus encore haut : on mesure le temps de remontée
                        if clken_1us = '1' then
                            compteur <= compteur + 1;
                        end if;
                        if compteur > 60 then
                            -- Timeout : le slave n'a pas répondu à temps
                            current_state <= ERROR;
                            compteur      <= 0;
                            compteur_Rx   <= 0;
                        end if;
                    else
                        if compteur >= 15 and compteur <= 60 then
                            -- Le slave a tiré le bus dans la bonne fenêtre, c'est bon
                            current_state <= ATTENTE_REPONSE;
                            compteur      <= 0;
                        elsif compteur > 0 then
                            -- Erreur : le slave a répondu trop tôt
                            current_state <= ERROR;
                            compteur      <= 0;
                            compteur_Rx   <= 0;
                        end if;
                    end if;

                -- On mesure la durée du presence pulse (slave maintient le bus à '0')
                -- Valide entre 60 µs (6 × 10 µs) et 240 µs (24 × 10 µs)
                when ATTENTE_REPONSE =>
                    if clken_10us = '1' then
                        compteur_Rx <= compteur_Rx + 1;
                    end if;

                    if onewire_in_clk100 = '0' then
                        if clken_10us = '1' then
                            compteur <= compteur + 1;
                        end if;
                    else
                        -- Le bus est remonté : on vérifie la durée du pulse
                        if compteur >= 6 and compteur <= 24 then
                            current_state <= VERIF_REPONSE;
                            compteur      <= 0;
                        else
                            -- Pulse trop court ou trop long
                            current_state <= ERROR;
                            compteur      <= 0;
                            compteur_Rx   <= 0;
                        end if;
                    end if;

                -- On attend que le temps total depuis la relâche atteigne 500 µs
                when VERIF_REPONSE =>
                    if compteur_Rx <= 49 then
                        if clken_10us = '1' then
                            compteur_Rx <= compteur_Rx + 1;
                        end if;
                    else
                        current_state <= DONE;
                        compteur_Rx   <= 0;
                        compteur      <= 0;
                    end if;

                -- Succès : on lève INIT_DONE pendant un cycle de 10 µs puis on repart en IDLE
                when DONE =>
                    INIT_DONE <= '1';
                    if clken_10us = '1' then
                        current_state <= IDLE;
                    end if;

                -- Quelque chose s'est mal passé : on attend 500 µs pour laisser le bus
                -- se stabiliser avant de retourner en IDLE (pas de retry automatique,
                -- c'est enable_init qui relancera)
                when ERROR =>
                    onewire_out_clk100 <= '1';
                    if clken_10us = '1' then
                        if compteur < 49 then
                            compteur <= compteur + 1;
                        else
                            current_state <= IDLE;
                            compteur      <= 0;
                        end if;
                    end if;

            end case;
        end if;
    end process;

end Behavioral;