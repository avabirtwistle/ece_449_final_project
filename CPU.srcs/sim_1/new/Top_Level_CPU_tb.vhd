library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Top_Level_CPU_tb is
end Top_Level_CPU_tb;

architecture Behavioral of Top_Level_CPU_tb is

    signal clk       : std_logic := '0';
    signal rst       : std_logic := '0';
    signal boot_mode : std_logic := '1';
    signal in_port   : std_logic_vector(15 downto 0) := (others => '0');
    signal out_port  : std_logic_vector(15 downto 0);

    constant CLK_PERIOD : time := 10 ns;

begin

    uut : entity work.Top_Level_CPU
        port map (
            clk       => clk,
            rst       => rst,
            boot_mode => boot_mode,
            in_port   => in_port,
            out_port  => out_port
        );

    clk_process : process
    begin
        while true loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
    end process;

    stim_proc : process
    begin
        report "Applying reset" severity note;
        boot_mode <= '0';
        in_port   <= x"0003";
        rst       <= '1';
        wait for 4 * CLK_PERIOD;
        rst       <= '0';

        report "First IN should read 0x0003 into r1" severity note;
        wait for 6 * CLK_PERIOD;

        report "Changing input so second IN reads 0x0005 into r2" severity note;
        in_port <= x"0005";

        wait for 140 * CLK_PERIOD;

        report "Checking final OUT result" severity note;
        if out_port = x"0060" then
            report "PASS: expected x0060 observed on out_port" severity note;
        else
            report "FAIL: expected x0060 on out_port" severity error;
        end if;

        wait;
    end process;

end Behavioral;