library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- ============================================================
-- EX/MEM Pipeline Register
-- Sits between Execute and Memory Access stages.
-- The ALU has finished its computation. alu_mode and alu_src
-- are DROPPED here - they are not forwarded because they have
-- already been consumed by the ALU in the Execute stage.
--
-- Contents latched:
--   alu_result  : 16-bit result produced by ALU
--   rd_data2    : second register operand, carried forward
--                 as the STORE data value for STORE instructions
--   dest_reg    : destination register index (ra), still
--                 travelling toward the Write Back stage
--
-- Control signals carried forward:
--
--   CONSUMED in Memory Access (MEM):
--     mem_read   : assert to read from data RAM  (LOAD)
--     mem_write  : assert to write to data RAM   (STORE)
--
--   STILL RIDING to Write Back (WB):
--     reg_write  : assert to write result to register file
--     wb_src     : '0' = ALU result,  '1' = memory data
-- ============================================================

entity EX_MEM is
    port(
        clk         : in  std_logic;
        reset       : in  std_logic;

        -- ── Data inputs from Execute stage ─────────────────
        in_alu_result : in  std_logic_vector(15 downto 0); -- ALU computed result
        in_rd_data2   : in  std_logic_vector(15 downto 0); -- store data (STORE @addr, rd_data2)
        in_dest_reg   : in  std_logic_vector(2  downto 0); -- destination register index (ra)
        in_pc_plus2   : in  std_logic_vector(15 downto 0); -- PC+2 (for BRL return address)

        -- ── Memory control signals (consumed in MEM) ───────
        in_wr_en_MEM  : in  std_logic;

        -- ── Write-back control signals (riding along to WB) ─
        in_reg_write  : in  std_logic;                     -- '1' = write to reg file
        in_wb_src     : in  std_logic;                     -- '0'=ALU result, '1'=mem data

        -- ── Data outputs to Memory Access stage ────────────
        out_alu_result : out std_logic_vector(15 downto 0);
        out_rd_data2   : out std_logic_vector(15 downto 0);
        out_dest_reg   : out std_logic_vector(2  downto 0);
        out_pc_plus2   : out std_logic_vector(15 downto 0);

        -- ── Memory control outputs (to data RAM) ───────────
        out_wr_en_MEM : out std_logic;


        -- ── Write-back control outputs (forwarded to MEM/WB) ─
        out_reg_write  : out std_logic;
        out_wb_src     : out std_logic
    );
end EX_MEM;

architecture behavioral of EX_MEM is
begin

    process(clk, reset)
    begin
        if reset = '1' then
            -- ── Flush all fields on reset ──────────────────
            out_alu_result <= (others => '0');
            out_rd_data2   <= (others => '0');
            out_dest_reg   <= (others => '0');
            out_pc_plus2   <= (others => '0');

            -- Memory control (deactivated - prevents phantom RAM access)
            out_wr_en_MEM <= '0';

            -- Write-back control (deactivated - prevents phantom reg writes)
            out_reg_write  <= '0';
            out_wb_src     <= '0';

        elsif rising_edge(clk) then
            -- ── Latch Execute stage outputs ────────────────
            -- Data
            out_alu_result <= in_alu_result;
            out_rd_data2   <= in_rd_data2;
            out_dest_reg   <= in_dest_reg;
            out_pc_plus2   <= in_pc_plus2;

            -- Memory control (consumed by RAM this cycle)
             out_wr_en_MEM <=in_wr_en_MEM;

            -- Write-back control (still riding to WB)
             out_reg_write <= in_reg_write;
             out_wb_src    <= in_wb_src;
        end if;
    end process;

end behavioral;
