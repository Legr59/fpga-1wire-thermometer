library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- =========================================================================
--  Fichier Top-Level Global (Top)
--  Intègre Init, Top_Write, Read et Master_Protocol
-- =========================================================================

entity Top is
    Port ( 
        clk100            : in STD_LOGIC;
        reset             : in STD_LOGIC;        -- SW15 (Reset)
        start_cycle       : in STD_LOGIC;        -- BTNC pour démarrer Master Protocol
        
        onewire_in        : in STD_LOGIC;        -- Pmod JA4
        onewire_out       : out STD_LOGIC;       -- Pmod JA10
        
        -- Affichage sur les LEDs des données
        data_read_leds    : out STD_LOGIC_VECTOR(8 downto 0); -- Affiche les 9 bits lus sur LED[8:0]
        
        -- Affichage des statuts DONE (sur LEDs supplémentaires)
        init_done_led     : out STD_LOGIC;       -- LED9  : Fin de l'Init
        write_done_led    : out STD_LOGIC;       -- LED10 : Fin de l'écriture
        read_done_led     : out STD_LOGIC;       -- LED11 : Fin de la lecture
        
        cycle_done_led    : out STD_LOGIC;       -- LED14 : Cycle Master terminé
        error_led         : out STD_LOGIC;       -- LED15 : Erreur détectée (Init_error)
        
        -- Affichage 7 Segments
        anodes            : out STD_LOGIC_VECTOR (7 downto 0);
        segments          : out STD_LOGIC_VECTOR (6 downto 0);
        dp_out            : out STD_LOGIC
    );
end Top;

architecture Behavioral of Top is

    -- =========================================================================
    -- Déclaration des Composants
    -- =========================================================================

    component time_generation
        Port ( 
            clk100            : in  STD_LOGIC; 
            Reset_sync_clk100 : in  STD_LOGIC; 
            clken_1us         : out STD_LOGIC; 
            clken_10us        : out STD_LOGIC; 
            clken_1ms         : out STD_LOGIC 
        );
    end component;

    component Reset_gen
        Port ( 
            clk100            : in  STD_LOGIC; 
            reset             : in  STD_LOGIC; 
            Reset_sync_clk100 : out STD_LOGIC 
        );
    end component;

    component Resynchro
        Port ( 
            clk100            : in  STD_LOGIC; 
            Reset_sync_clk100 : in  STD_LOGIC; 
            debug_in          : in  STD_LOGIC_VECTOR(7 downto 0); 
            onewire_in        : in  STD_LOGIC; 
            debug_in_clk100   : out STD_LOGIC_VECTOR(7 downto 0); 
            onewire_in_clk100 : out STD_LOGIC 
        );
    end component;

    component tristate_buffer
        Port ( 
            onewire_out_clk100: in  STD_LOGIC; 
            onewire_out       : out STD_LOGIC 
        );
    end component;

    component Init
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
    end component;

    component Top_Write
        Port ( 
            clk100            : IN  STD_LOGIC; 
            Reset_sync_clk100 : IN  STD_LOGIC; 
            clken_1us         : IN  STD_LOGIC; 
            start_write       : IN  STD_LOGIC; 
            data_byte         : IN  STD_LOGIC_VECTOR(7 downto 0); 
            byte_done         : OUT STD_LOGIC; 
            onewire_out_clk100: OUT STD_LOGIC 
        );
    end component;

    component Read
        Port ( 
            clk100            : IN  STD_LOGIC; 
            Reset_sync_clk100 : IN  STD_LOGIC; 
            clken_1us         : IN  STD_LOGIC; 
            enable_read       : IN  STD_LOGIC; 
            onewire_in_clk100 : IN  STD_LOGIC; 
            read_done         : OUT STD_LOGIC; 
            data_out          : OUT STD_LOGIC_VECTOR(8 downto 0); 
            onewire_out_clk100: OUT STD_LOGIC 
        );
    end component;

    component Master_protocol
        Port ( 
            clk100            : in  std_logic; 
            Reset_sync_clk100 : in  std_logic; 
            clken_1ms         : in  std_logic; 
            cycle_start       : in  std_logic; 
            init_done         : in  std_logic; 
            init_error        : in  std_logic; 
            start_init        : out std_logic; 
            write_octet_done  : in  std_logic; 
            start_write_octet : out std_logic; 
            octet_in          : out std_logic_vector(7 downto 0); 
            read_done         : in  std_logic;
            start_read        : out std_logic;
            cycle_done        : out std_logic; 
            error_out         : out std_logic 
        );
    end component;

    component Gestion_Affichage
        Port ( 
            clk          : in  STD_LOGIC;
            reset        : in  STD_LOGIC;
            data_in      : in  STD_LOGIC_VECTOR (8 downto 0);
            anodes       : out STD_LOGIC_VECTOR (7 downto 0);
            segments     : out STD_LOGIC_VECTOR (6 downto 0);
            dp_out       : out STD_LOGIC
        );
    end component;


    -- =========================================================================
    -- Déclaration des Signaux
    -- =========================================================================
    
    -- Horloges et reset
    signal sig_clken_1us          : STD_LOGIC;
    signal sig_clken_10us         : STD_LOGIC;
    signal sig_clken_1ms          : STD_LOGIC;
    signal sig_Reset_sync_clk100  : STD_LOGIC;

    -- Signaux 1-Wire
    signal sig_onewire_in_clk100  : STD_LOGIC;
    signal sig_onewire_init       : STD_LOGIC;
    signal sig_onewire_write      : STD_LOGIC;
    signal sig_onewire_read       : STD_LOGIC;
    signal sig_onewire_out_comb   : STD_LOGIC;

    -- Interface Master_protocol <-> Init
    signal sig_start_init         : STD_LOGIC;
    signal sig_init_done          : STD_LOGIC;
    signal sig_init_error         : STD_LOGIC;
    signal sig_etat_dbg_init      : STD_LOGIC_VECTOR(2 downto 0);
    
    -- Interface Master_protocol <-> Top_Write
    signal sig_start_write        : STD_LOGIC;
    signal sig_write_done         : STD_LOGIC;
    signal sig_octet_write_in     : STD_LOGIC_VECTOR(7 downto 0);

    -- Interface Master_protocol <-> Read
    signal sig_start_read         : STD_LOGIC;
    signal sig_read_done          : STD_LOGIC;
    signal sig_data_out           : STD_LOGIC_VECTOR(8 downto 0);

    -- Signaux gérant les entrées par boutons
    signal btn_reg                : STD_LOGIC_VECTOR(1 downto 0) := "00";
    signal start_pulse_btn        : STD_LOGIC;
    
    -- Compteur pour déclenchement automatique
    signal auto_cnt               : integer range 0 to 1000 := 0;
    signal start_pulse_auto       : STD_LOGIC;
    
    signal start_pulse_global     : STD_LOGIC;

begin

    -- Création d'impulsions propres (détecteurs de front) pour les boutons
    process(clk100)
    begin
        if rising_edge(clk100) then
            -- Détection du bouton
            btn_reg(0) <= start_cycle;
            btn_reg(1) <= btn_reg(0);
            
            -- Compteur automatique à base de clken_1ms
            start_pulse_auto <= '0';
            if sig_clken_1ms = '1' then
                if auto_cnt < 1000 then
                    auto_cnt <= auto_cnt + 1;
                else
                    auto_cnt <= 0;
                    start_pulse_auto <= '1';
                end if;
            end if;
        end if;
    end process;
    start_pulse_btn    <= btn_reg(0) and not btn_reg(1);
    
    -- Déclencheur combiné (bouton OU automatique)
    start_pulse_global <= start_pulse_btn or start_pulse_auto;

    -- Combinaison des signaux de sortie 1-Wire (Open-Drain = ET logique global)
    sig_onewire_out_comb <= sig_onewire_init AND sig_onewire_write AND sig_onewire_read;

    -- Extraction du statut Erreur de l'automate Init pour le renvoyer au Master_protocol
    sig_init_error <= '1' when sig_etat_dbg_init = "110" else '0';


    -- =========================================================================
    -- Instanciations Utilitaires
    -- =========================================================================
    
    Inst_Reset_gen: Reset_gen
        port map ( 
            clk100            => clk100, 
            reset             => reset, 
            Reset_sync_clk100 => sig_Reset_sync_clk100 
        );

    Inst_time_gen: time_generation
        port map ( 
            clk100            => clk100, 
            Reset_sync_clk100 => sig_Reset_sync_clk100, 
            clken_1us         => sig_clken_1us, 
            clken_10us        => sig_clken_10us, 
            clken_1ms         => sig_clken_1ms 
        );

    Inst_Resynchro: Resynchro
        port map ( 
            clk100            => clk100, 
            Reset_sync_clk100 => sig_Reset_sync_clk100, 
            debug_in          => (others=>'0'), 
            onewire_in        => onewire_in, 
            debug_in_clk100   => open, 
            onewire_in_clk100 => sig_onewire_in_clk100 
        );

    Inst_tristate: tristate_buffer
        port map ( 
            onewire_out_clk100=> sig_onewire_out_comb, 
            onewire_out       => onewire_out 
        );

    -- =========================================================================
    -- Instanciations Métiers (1-Wire)
    -- =========================================================================

    Inst_Init: Init
        port map ( 
            clk100            => clk100, 
            Reset_sync_clk100 => sig_Reset_sync_clk100, 
            onewire_in_clk100 => sig_onewire_in_clk100, 
            enable_init       => sig_start_init, 
            clken_10us        => sig_clken_10us, 
            clken_1us         => sig_clken_1us, 
            INIT_DONE         => sig_init_done, 
            onewire_out_clk100=> sig_onewire_init, 
            etat_dbg          => sig_etat_dbg_init 
        );

    Inst_Top_Write: Top_Write
        port map ( 
            clk100            => clk100, 
            Reset_sync_clk100 => sig_Reset_sync_clk100, 
            clken_1us         => sig_clken_1us, 
            start_write       => sig_start_write, 
            data_byte         => sig_octet_write_in, 
            byte_done         => sig_write_done, 
            onewire_out_clk100=> sig_onewire_write 
        );

    Inst_Read: Read
        port map ( 
            clk100            => clk100, 
            Reset_sync_clk100 => sig_Reset_sync_clk100, 
            clken_1us         => sig_clken_1us, 
            enable_read       => sig_start_read, 
            onewire_in_clk100 => sig_onewire_in_clk100, 
            read_done         => sig_read_done, 
            data_out          => sig_data_out, 
            onewire_out_clk100=> sig_onewire_read 
        );

    Inst_Master: Master_protocol
        port map (
            clk100            => clk100,
            Reset_sync_clk100 => sig_Reset_sync_clk100,
            clken_1ms         => sig_clken_1ms,
            cycle_start       => start_pulse_global,
            init_done         => sig_init_done,
            init_error        => sig_init_error,
            start_init        => sig_start_init,
            write_octet_done  => sig_write_done,
            start_write_octet => sig_start_write,
            octet_in          => sig_octet_write_in,
            read_done         => sig_read_done,
            start_read        => sig_start_read,
            cycle_done        => cycle_done_led,
            error_out         => error_led
        );

    Inst_Affichage: Gestion_Affichage
        port map (
            clk          => clk100,
            reset        => sig_Reset_sync_clk100,
            data_in      => sig_data_out,
            anodes       => anodes,
            segments     => segments,
            dp_out       => dp_out
        );

    -- =========================================================================
    -- Assignations Sorties (LEDs / externes)
    -- =========================================================================

    data_read_leds <= sig_data_out;
    
    init_done_led  <= sig_init_done;
    write_done_led <= sig_write_done;
    read_done_led  <= sig_read_done;

end Behavioral;
