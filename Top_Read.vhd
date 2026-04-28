library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Top_Read is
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
end Top_Read;

architecture Behavioral of Top_Read is

    component Read is
        Port (
            clk100            : IN  STD_LOGIC;
            Reset_sync_clk100 : IN  STD_LOGIC;
            clken_1us         : IN  STD_LOGIC;
            enable_read       : IN  STD_LOGIC;
            onewire_in_clk100 : IN  STD_LOGIC;
            read_done         : OUT STD_LOGIC;
            data_bit_out      : OUT STD_LOGIC;
            onewire_out_clk100: OUT STD_LOGIC
        );
    end component;

    component Read_control is
        Port(
            clk100            : IN  STD_LOGIC;
            Reset_sync_clk100 : IN  STD_LOGIC;
            start_read_octet  : IN  STD_LOGIC;
            read_bit_done     : IN  STD_LOGIC;
            bit_read          : IN  STD_LOGIC;
            start_read_bit    : OUT STD_LOGIC;
            read_octet_done   : OUT STD_LOGIC;
            data_byte_out     : OUT STD_LOGIC_VECTOR(7 downto 0)
        );
    end component;

    signal s_start_read_bit : STD_LOGIC;
    signal s_read_done      : STD_LOGIC;
    signal s_bit_read       : STD_LOGIC;

begin

    Inst_Read: Read
    port map(
        clk100            => clk100,
        Reset_sync_clk100 => Reset_sync_clk100,
        clken_1us         => clken_1us,
        enable_read       => s_start_read_bit,
        onewire_in_clk100 => onewire_in_clk100,
        read_done         => s_read_done,
        data_bit_out      => s_bit_read,
        onewire_out_clk100=> onewire_out_clk100
    );

    Inst_Read_control: Read_control
    port map(
        clk100            => clk100,
        Reset_sync_clk100 => Reset_sync_clk100,
        start_read_octet  => start_read_octet,
        read_bit_done     => s_read_done,
        bit_read          => s_bit_read,
        start_read_bit    => s_start_read_bit,
        read_octet_done   => read_octet_done,
        data_byte_out     => data_byte_out
    );

end Behavioral;
