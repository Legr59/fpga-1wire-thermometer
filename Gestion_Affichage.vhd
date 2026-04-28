library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Gestion_Affichage is
    Port ( 
        clk          : in  STD_LOGIC;
        reset        : in  STD_LOGIC;
        data_in      : in  STD_LOGIC_VECTOR (8 downto 0);
        anodes       : out STD_LOGIC_VECTOR (7 downto 0);
        segments     : out STD_LOGIC_VECTOR (6 downto 0);
        dp_out       : out STD_LOGIC
    );
end Gestion_Affichage;

architecture Behavioral of Gestion_Affichage is

    signal is_negative : std_logic;
    signal mag_vec     : unsigned(7 downto 0);
    signal temp_x10    : integer range 0 to 9999 := 0;
    signal bcd_input_vec : std_logic_vector(31 downto 0);

    -- Signaux BCD
    signal bcd_digits : std_logic_vector(23 downto 0);
    signal bcd_done   : std_logic;
    
    -- Machine à état pour le Bin2BCD
    type bcd_state_type is (IDLE, LOAD, SHIFT, DONE_ST);
    signal bcd_state : bcd_state_type := IDLE;
    signal bcd_reg   : std_logic_vector(55 downto 0);
    signal bcd_count : integer range 0 to 32;

    -- Signaux d'affichage
    signal counter_refresh : integer range 0 to 100000 := 0; -- 1kHz refresh
    signal anode_select    : integer range 0 to 7 := 0;
    
begin

    -- ==========================================
    -- 1. Traitement des données entrantes
    -- ==========================================
    is_negative <= data_in(8);
    mag_vec <= (not unsigned(data_in(7 downto 0)) + 1) when data_in(8) = '1' else unsigned(data_in(7 downto 0));
    temp_x10 <= to_integer(mag_vec) * 5;
    
    bcd_input_vec <= std_logic_vector(to_unsigned(temp_x10, 32));

    -- ==========================================
    -- 2. Bin2BCD Conversion (Double Dabble)
    -- ==========================================
    process(clk, reset)
        variable temp_reg : std_logic_vector(55 downto 0);
    begin
        if reset = '1' then
            bcd_state  <= IDLE;
            bcd_digits <= (others => '0');
            bcd_reg    <= (others => '0');
            bcd_count  <= 0;
        elsif rising_edge(clk) then
            case bcd_state is
                when IDLE =>
                    bcd_state <= LOAD;
                    
                when LOAD =>
                    bcd_reg <= (others => '0');
                    bcd_reg(31 downto 0) <= bcd_input_vec;
                    bcd_count <= 0;
                    bcd_state <= SHIFT;
                    
                when SHIFT =>
                    if bcd_count = 32 then
                        bcd_state <= DONE_ST;
                    else
                        temp_reg := bcd_reg;
                        
                        -- Ajout de 3 aux colonnes > 4
                        for i in 0 to 5 loop
                            if unsigned(temp_reg(35+4*i downto 32+4*i)) > 4 then
                                temp_reg(35+4*i downto 32+4*i) := std_logic_vector(unsigned(temp_reg(35+4*i downto 32+4*i)) + 3);
                            end if;
                        end loop;
                        
                        -- Décalage à gauche
                        bcd_reg <= temp_reg(54 downto 0) & '0';
                        bcd_count <= bcd_count + 1;
                    end if;
                    
                when DONE_ST =>
                    bcd_digits <= bcd_reg(55 downto 32);
                    bcd_state  <= IDLE;
            end case;
        end if;
    end process;
    
    -- ==========================================
    -- 3. Multiplexage d'affichage
    -- ==========================================
    process(clk, reset)
    begin
        if reset = '1' then
            counter_refresh <= 0;
            anode_select    <= 0;
        elsif rising_edge(clk) then
            if counter_refresh = 100000 then -- 100 MHz / 100k = 1 kHz refresh
                counter_refresh <= 0;
                -- On boucle sur les 4 afficheurs de droite (0 à 3)
                if anode_select = 3 then
                    anode_select <= 0;
                else
                    anode_select <= anode_select + 1;
                end if;
            else
                counter_refresh <= counter_refresh + 1;
            end if;
        end if;
    end process;
    
    process(anode_select, bcd_digits, is_negative, temp_x10)
        variable digit_val : std_logic_vector(3 downto 0);
    begin
        -- Tout éteindre par défaut
        anodes <= "11111111"; 
        dp_out <= '1'; -- Point décimal éteint
        digit_val := "1111"; -- Code "Vide" par defaut
        
        case anode_select is
            when 0 => -- Décimale (1/10 °C)
                anodes(0) <= '0';
                digit_val := bcd_digits(3 downto 0);
                dp_out <= '1'; -- Pas de point ici
                
            when 1 => -- Unités
                anodes(1) <= '0';
                digit_val := bcd_digits(7 downto 4);
                dp_out <= '0'; -- ALLUMER LE POINT ICI (Ex: 27.5)
                
            when 2 => -- Dizaines
                anodes(2) <= '0';
                if temp_x10 >= 100 or is_negative = '1' then
                    digit_val := bcd_digits(11 downto 8);
                else
                    digit_val := "1111"; -- Ne pas afficher le 0 inutile s'il fait < 10°C
                end if;
                dp_out <= '1';
                
            when 3 => -- Centaines ou Signe
                anodes(3) <= '0';
                if is_negative = '1' then
                    digit_val := "1010"; -- Code spécial pour le signe "Moins"
                elsif temp_x10 >= 1000 then
                    digit_val := bcd_digits(15 downto 12);
                else
                    digit_val := "1111"; -- Vide
                end if;
                dp_out <= '1';
                
            when others =>
                anodes(anode_select) <= '1';
        end case;
        
        -- Décodage 7 Segments (g f e d c b a) - Logique 0 actif
        case digit_val is
            when "0000" => segments <= "1000000"; -- 0
            when "0001" => segments <= "1111001"; -- 1
            when "0010" => segments <= "0100100"; -- 2
            when "0011" => segments <= "0110000"; -- 3
            when "0100" => segments <= "0011001"; -- 4
            when "0101" => segments <= "0010010"; -- 5
            when "0110" => segments <= "0000010"; -- 6
            when "0111" => segments <= "1111000"; -- 7
            when "1000" => segments <= "0000000"; -- 8
            when "1001" => segments <= "0010000"; -- 9
            when "1010" => segments <= "0111111"; -- Signe MOINS (-)
            when others => segments <= "1111111"; -- Rien
        end case;
        
    end process;

end Behavioral;
