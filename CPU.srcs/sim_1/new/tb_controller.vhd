library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_controller is
end tb_controller;

architecture sim of tb_controller is
    signal clk       : std_logic := '0';
    signal reset     : std_logic := '0';
    signal opcode    : std_logic_vector(6 downto 0) := (others => '0');
    signal flag_zero : std_logic := '0';
    signal flag_neg  : std_logic := '0';
    signal boot_mode : std_logic := '0';

    signal mode_ALU  : std_logic_vector(2 downto 0);
    signal src_ALU   : std_logic;
    signal wr_en_MEM : std_logic;
    signal wr_en_REG : std_logic;
    signal sel_WB    : std_logic;
    signal in_p_EN   : std_logic;
    signal out_p_EN  : std_logic;
    signal pc_src    : std_logic;
    signal pc_reset  : std_logic_vector(15 downto 0);
begin

    DUT : entity work.controller
        port map (
            clk       => clk,
            reset     => reset,
            opcode    => opcode,
            flag_zero => flag_zero,
            flag_neg  => flag_neg,
            boot_mode => boot_mode,
            mode_ALU  => mode_ALU,
            src_ALU   => src_ALU,
            wr_en_MEM => wr_en_MEM,
            wr_en_REG => wr_en_REG,
            sel_WB    => sel_WB,
            in_p_EN   => in_p_EN,
            out_p_EN  => out_p_EN,
            pc_src    => pc_src,
            pc_reset  => pc_reset
        );

    clk <= not clk after 5 ns;

    stim_proc : process
    begin
        -- Reset execute mode
        boot_mode <= '0';
        reset <= '1';
        wait for 12 ns;
        reset <= '0';
        wait for 10 ns;
        assert pc_reset = x"0000" severity error;

        -- NOP
        opcode <= "0000000";
        wait for 10 ns;
        assert mode_ALU = "000" severity error;
        assert wr_en_REG = '0' severity error;

        -- ADD
        opcode <= "0000001";
        wait for 10 ns;
        assert mode_ALU = "001" severity error;
        assert wr_en_REG = '1' severity error;
        assert src_ALU = '0' severity error;

        -- SUB
        opcode <= "0000010";
        wait for 10 ns;
        assert mode_ALU = "010" severity error;
        assert wr_en_REG = '1' severity error;

        -- MUL
        opcode <= "0000011";
        wait for 10 ns;
        assert mode_ALU = "011" severity error;
        assert wr_en_REG = '1' severity error;

        -- NAND
        opcode <= "0000100";
        wait for 10 ns;
        assert mode_ALU = "100" severity error;
        assert wr_en_REG = '1' severity error;

        -- SHL
        opcode <= "0000101";
        wait for 10 ns;
        assert mode_ALU = "101" severity error;
        assert wr_en_REG = '1' severity error;

        -- SHR
        opcode <= "0000110";
        wait for 10 ns;
        assert mode_ALU = "110" severity error;
        assert wr_en_REG = '1' severity error;

        -- TEST
        opcode <= "0000111";
        wait for 10 ns;
        assert mode_ALU = "111" severity error;
        assert wr_en_REG = '0' severity error;

        -- OUT
        opcode <= "0100000";
        wait for 10 ns;
        assert out_p_EN = '1' severity error;
        assert wr_en_REG = '0' severity error;

        -- IN
        opcode <= "0100001";
        wait for 10 ns;
        assert in_p_EN = '1' severity error;
        assert wr_en_REG = '1' severity error;

        report "tb_controller completed successfully" severity note;
        wait;
    end process;

end sim;