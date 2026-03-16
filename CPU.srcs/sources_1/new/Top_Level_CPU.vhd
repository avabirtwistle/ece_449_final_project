library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
library xpm;
use xpm.vcomponents.all;


--TODO: Make MUX for wb ? Im not sure if we need to delay a clock cycle and not implement
-- a MUX or implement a mux and hav proper timing

--TODO: Add RAM and get ROM file --DONE

-- TODO: Instantiate RAM and ROM file, signal names might already be created for the 
-- RAM Files so look in the MEM/WB signals for the signal names or the IF/ID signals -- DONE

-- TODO: Simulate the wave form for all the format A operations. 

entity Top_Level_CPU is
    port(
        clk       : in  std_logic;
        rst       : in  std_logic;
        boot_mode : in  std_logic;                      -- 0=Execute, 1=Load
        in_port   : in  std_logic_vector(15 downto 0);  -- Basys3 switches
        out_port  : out std_logic_vector(15 downto 0)   -- Basys3 LEDs
    );
end Top_Level_CPU;

architecture Behavioral of Top_Level_CPU is


------------ COMPONENTS START------
-----------------------------------

-- CONTROLLER COMPONENT START -- 
component controller
    port(
        clk         : in  std_logic;
        reset       : in  std_logic;
        -- Input from IF/ID pipeline register (Instruction bits 15 downto 9)
        opcode      : in  std_logic_vector(6 downto 0);
        -- Status flags from ALU (used for branch decisions)
        flag_zero   : in  std_logic;
        flag_neg    : in  std_logic;
        -- Boot mode
        -- 0 = Reset & Execute (PC -> 0x0000)
        -- 1 = Reset & Load   (PC -> 0x0002)
        boot_mode   : in  std_logic;
        -- ALU Control Signals
        mode_ALU    : out std_logic_vector(2 downto 0);
        src_ALU     : out std_logic;
        -- Memory Control Signals
        wr_en_MEM   : out std_logic;
        -- Write Back Control Signals
        wr_en_REG   : out std_logic;
        sel_WB      : out std_logic;
        -- I/O Port Control Signals
        in_p_EN     : out std_logic;
        out_p_EN    : out std_logic;
        -- Branch / PC Control
        pc_src      : out std_logic;
        pc_reset    : out std_logic_vector(15 downto 0)
    );
end component;

-- IF/ID Pipeline Register Component Creation -- 
component IF_ID
    port(
        clk          : in  std_logic;
        reset        : in  std_logic;
        -- Inputs from Fetch stage
        in_instr     : in  std_logic_vector(15 downto 0);
        in_pc_plus2  : in  std_logic_vector(15 downto 0);
        -- Outputs to Decode stage
        out_instr    : out std_logic_vector(15 downto 0);
        out_pc_plus2 : out std_logic_vector(15 downto 0)
    );
end component;

component ID_EX
    port(
        clk           : in  std_logic;
        reset         : in  std_logic;
        -- Data inputs from Decode stage 
        in_rd_data1   : in  std_logic_vector(15 downto 0);
        in_rd_data2   : in  std_logic_vector(15 downto 0);
        in_imm        : in  std_logic_vector(15 downto 0);
        in_dest_reg   : in  std_logic_vector(2  downto 0);
        in_pc_plus2   : in  std_logic_vector(15 downto 0);
        -- ALU control signals (consumed in Execute)
        in_alu_mode   : in  std_logic_vector(2  downto 0);
        in_alu_src    : in  std_logic;
        -- Memory control signals (riding along to MEM)
        in_wr_en_MEM     : in  std_logic;
        --Write-back control signals (riding along to WB)
        in_reg_write  : in  std_logic;
        in_wb_src     : in  std_logic;
        --  Data outputs to Execute stage 
        out_rd_data1  : out std_logic_vector(15 downto 0);
        out_rd_data2  : out std_logic_vector(15 downto 0);
        out_imm       : out std_logic_vector(15 downto 0);
        out_dest_reg  : out std_logic_vector(2  downto 0);
        out_pc_plus2  : out std_logic_vector(15 downto 0);
        -- ALU control outputs (to ALU in Execute)
        out_alu_mode  : out std_logic_vector(2  downto 0);
        out_alu_src   : out std_logic;
        -- Memory control outputs (forwarded to EX/MEM) 
        out_wr_en_MEM : out std_logic;
        -- Write-back control outputs (forwarded to EX/MEM)
        out_reg_write : out std_logic;
        out_wb_src    : out std_logic
    );
end component;

--EX/MEM REGISTER CREATION -- 
component EX_MEM
    port(
        clk            : in  std_logic;
        reset          : in  std_logic;
        --Data inputs from Execute stage 
        in_alu_result  : in  std_logic_vector(15 downto 0);
        in_rd_data2    : in  std_logic_vector(15 downto 0);
        in_dest_reg    : in  std_logic_vector(2  downto 0);
        in_pc_plus2    : in  std_logic_vector(15 downto 0);
        --Memory control signals (consumed in MEM) 
        in_wr_en_MEM      : in  std_logic;
        --  Write-back control signals (riding along to WB)
        in_reg_write   : in  std_logic;
        in_wb_src      : in  std_logic;
        --  Data outputs to Memory Access stage 
        out_alu_result : out std_logic_vector(15 downto 0);
        out_rd_data2   : out std_logic_vector(15 downto 0);
        out_dest_reg   : out std_logic_vector(2  downto 0);
        out_pc_plus2   : out std_logic_vector(15 downto 0);
        -- Memory control outputs (to data RAM) 
        out_wr_en_MEM  : out std_logic;
        --  Write-back control outputs (forwarded to MEM/WB)
        out_reg_write  : out std_logic;
        out_wb_src     : out std_logic
    );
end component;

-- MEM/WB REGISTER COMPONENT CREATION --
component MEM_WB
    port(
        clk            : in  std_logic;
        reset          : in  std_logic;
        --  Data inputs from Memory Access stage
        in_alu_result  : in  std_logic_vector(15 downto 0);
        in_mem_data    : in  std_logic_vector(15 downto 0);
        in_dest_reg    : in  std_logic_vector(2  downto 0);
        in_pc_plus2    : in  std_logic_vector(15 downto 0);
        -- Write-back control signals (consumed in WB) 
        in_reg_write   : in  std_logic;
        in_wb_src      : in  std_logic;
        -- Data outputs to Write Back stage 
        out_alu_result : out std_logic_vector(15 downto 0);
        out_mem_data   : out std_logic_vector(15 downto 0);
        out_dest_reg   : out std_logic_vector(2  downto 0);
        out_pc_plus2   : out std_logic_vector(15 downto 0);
        --Write-back control outputs 
        out_reg_write  : out std_logic;
        out_wb_src     : out std_logic
    );
end component;

-- REGISTER FILE CREATION -- 
component register_file
    port(
        clk     : in  std_logic;
        reset   : in  std_logic;
        wr_en   : in  std_logic;
        w_addr  : in  std_logic_vector(2  downto 0);
        w_data  : in  std_logic_vector(15 downto 0);
        r_addr0 : in  std_logic_vector(2  downto 0);
        r_addr1 : in  std_logic_vector(2  downto 0);
        r_data0 : out std_logic_vector(15 downto 0);
        r_data1 : out std_logic_vector(15 downto 0)
    );
end component;

-- ALU COMPONENT CREATION --
component Alu
    port(
        a           : in  std_logic_vector(15 downto 0);
        b           : in  std_logic_vector(15 downto 0);
        result      : out std_logic_vector(15 downto 0);
        control_sel : in  std_logic_vector(2  downto 0);
        Carry       : out std_logic;
        Zero        : out std_logic;
        Negative    : out std_logic
    );
end component;

--RAM COMPONENT CREATION--

component ram
    port(
        clk      : in  std_logic;
        rst      : in  std_logic;

        -- Port A : CPU read/write port
        ena      : in  std_logic;
        wea      : in  std_logic_vector(0 downto 0);
        addra    : in  std_logic_vector(8 downto 0);
        dina     : in  std_logic_vector(15 downto 0);
        douta    : out std_logic_vector(15 downto 0);

        -- Port B : second port
        enb      : in  std_logic;
        addrb    : in  std_logic_vector(8 downto 0);
        doutb    : out std_logic_vector(15 downto 0)
    );
end component;

--ROM COMPONENT CREATION-- 
component rom
    port(
        clk   : in  std_logic;
        rst   : in  std_logic;
        ena   : in  std_logic;
        addra : in  std_logic_vector(5 downto 0);
        douta : out std_logic_vector(15 downto 0)
    );
end component;

------------ COMPONENTS END--------
-----------------------------------


------------ SIGNALS START --------
-----------------------------------
-- PC SIGNALS --
    signal pc_out    : std_logic_vector(15 downto 0) := (others => '0'); -- check this
    signal pc_plus2  : std_logic_vector(15 downto 0);
    signal pc_reset  : std_logic_vector(15 downto 0);

-- ROM SIGNALS -- 
    signal rom_data_out : std_logic_vector(15 downto 0);
    signal rom_ena      : std_logic;
    signal rom_addra    : std_logic_vector(5 downto 0);

    -- ***START CHANGES
    -- Added fetched instruction signal and memory-map decode/helper signals.
    -- Previous code had no instr_fetch signal declaration and no ROM/RAM/IO decode.
    signal instr_fetch    : std_logic_vector(15 downto 0);
    signal mem_data_in    : std_logic_vector(15 downto 0);
    signal pc_is_rom      : std_logic;
    signal pc_is_ram      : std_logic;
    signal mem_is_ram     : std_logic;
    signal mem_is_inport  : std_logic;
    signal mem_is_outport : std_logic;
    signal out_port_reg   : std_logic_vector(15 downto 0);
    -- ***END CHANGES


-- CONTROLLER SIGNALS --
    signal mode_ALU  : std_logic_vector(2 downto 0);
    signal src_ALU   : std_logic;
    signal wr_en_MEM : std_logic;
    signal wr_en_REG : std_logic;
    signal sel_WB    : std_logic;
    signal in_p_EN   : std_logic;
    signal out_p_EN  : std_logic;
    signal pc_src    : std_logic;

-- IF/ID PIPELINE REGISTER SIGNALS -- 
    signal if_id_instr_OUT    : std_logic_vector(15 downto 0);
    signal if_id_pc_plus2_OUT : std_logic_vector(15 downto 0);

-- ID/EX PIPELINE REGISTER SIGNALS -- 
    signal idex_rd1       : std_logic_vector(15 downto 0); -- ra data
    signal idex_rd2       : std_logic_vector(15 downto 0); -- rb data
    signal idex_imm       : std_logic_vector(15 downto 0); -- immediate value data
    signal idex_dest      : std_logic_vector(2  downto 0); -- dest register addr
    signal idex_pc2       : std_logic_vector(15 downto 0); -- pc
    signal idex_mode_ALU  : std_logic_vector(2  downto 0); -- control signals all the way down
    signal idex_src_ALU   : std_logic;
    signal idex_wr_en_MEM : std_logic;
    signal idex_wr_en_REG : std_logic;
    signal idex_sel_WB    : std_logic;

-- EX/MEM PIPELINE REGISTER SIGNALS --
    signal exmem_alu_result : std_logic_vector(15 downto 0);
    signal exmem_rd2        : std_logic_vector(15 downto 0);
    signal exmem_dest       : std_logic_vector(2  downto 0);
    signal exmem_pc2        : std_logic_vector(15 downto 0);
    signal exmem_wr_en_MEM  : std_logic;
    signal exmem_wr_en_REG  : std_logic;
    signal exmem_sel_WB     : std_logic;

-- MEM/WB PIPELINE REGISTER SIGNALS --
    signal memwb_alu_result : std_logic_vector(15 downto 0);
    signal memwb_mem_data   : std_logic_vector(15 downto 0);
    signal memwb_dest       : std_logic_vector(2  downto 0);
    signal memwb_pc2        : std_logic_vector(15 downto 0);
    signal memwb_wr_en_REG  : std_logic;
    signal memwb_sel_WB     : std_logic;

-- REGISTER FILE SIGNALS --
    signal wr_en_rf          : std_logic;
    signal w_addr_rf         : std_logic_vector(2  downto 0);
    signal w_data_rf         : std_logic_vector(15 downto 0);
    signal r_addr0_rf        : std_logic_vector(2  downto 0);
    signal r_addr1_rf        : std_logic_vector(2  downto 0);
    signal r_data0_rf        : std_logic_vector(15 downto 0);
    signal r_data1_rf        : std_logic_vector(15 downto 0);

-- ALU SIGNALS --
    signal alu_op2    : std_logic_vector(15 downto 0);  -- mux: reg vs imm
    signal alu_result : std_logic_vector(15 downto 0);
    signal flag_zero  : std_logic;
    signal flag_neg   : std_logic;
    signal flag_carry : std_logic;

-- WRITE BACK SIGNALS --
    signal wb_data      : std_logic_vector(15 downto 0);
    signal imm_extended : std_logic_vector(15 downto 0);

    -- **START Changes**
    -- Added muxed read address so OUT ra reads register ra instead of rb.
    -- Added simple pipeline copies of in_p_EN so IN data selection happens in WB stage
    -- instead of incorrectly using the decode-stage control signal directly.
    signal r_addr0_mux       : std_logic_vector(2 downto 0);
    signal idex_in_p_EN      : std_logic;
    signal exmem_in_p_EN     : std_logic;
    signal memwb_in_p_EN     : std_logic;
    -- **END Changes**
    
    
--RAM SIGNALS --

signal ram_data_out : std_logic_vector(15 downto 0);
signal ram_data_b   : std_logic_vector(15 downto 0);

signal ram_ena      : std_logic;
signal ram_enb      : std_logic;
signal ram_wea      : std_logic_vector(0 downto 0);

signal ram_addra    : std_logic_vector(8 downto 0);
signal ram_addrb    : std_logic_vector(8 downto 0);

signal ram_dina     : std_logic_vector(15 downto 0);

------------ SIGNALS END ----------
-----------------------------------
begin
------------ COMBINATIONAL LOGIC START ---
-----------------------------------------

    -- ***START CHANGES
    -- Added memory map decode.
    -- Previous code always enabled RAM/ROM and always fetched instructions from RAM:
    -- ram_ena   <= '1';
    -- ram_wea   <= "1" when exmem_wr_en_MEM = '1' else "0";
    -- ram_addra <= exmem_alu_result(9 downto 1);
    -- ram_dina  <= exmem_rd2;
    -- ram_enb   <= '1';
    -- ram_addrb <= pc_out(9 downto 1);
    -- rom_ena   <= '1';
    -- rom_addra <= pc_out(6 downto 1);
    --
    -- Memory map used here:
    -- ROM      : 0x0000 - 0x007F  (128 bytes)
    -- RAM      : 0x0400 - 0x07FF  (1024 bytes)
    -- in_port  : 0xFFF0
    -- out_port : 0xFFF2
    pc_is_rom      <= '1' when unsigned(pc_out) < x"0080" else '0';
    pc_is_ram      <= '1' when (unsigned(pc_out) >= x"0400" and unsigned(pc_out) < x"0800") else '0';

    mem_is_ram     <= '1' when (unsigned(exmem_alu_result) >= x"0400" and unsigned(exmem_alu_result) < x"0800") else '0';
    mem_is_inport  <= '1' when exmem_alu_result = x"FFF0" else '0';
    mem_is_outport <= '1' when exmem_alu_result = x"FFF2" else '0';

    -- ROM fetch path
    rom_ena   <= pc_is_rom;
    rom_addra <= pc_out(6 downto 1);

    -- NOTE: if you are given a .mem file later, the place to change it is inside rom.vhd
    -- at the XPM generic MEMORY_INIT_FILE, not here in Top_Level_CPU.

    -- RAM Port A connections (CPU memory access)
    ram_ena   <= mem_is_ram;
    ram_wea   <= "1" when (exmem_wr_en_MEM = '1' and mem_is_ram = '1') else "0";
    ram_addra <= exmem_alu_result(9 downto 1);   -- data address
    ram_dina  <= exmem_rd2;

    -- RAM Port B connections (instruction fetch from user RAM region)
    ram_enb   <= pc_is_ram;
    ram_addrb <= pc_out(9 downto 1);             -- instruction address

    -- Instruction fetch select.
    -- Previous behavior was effectively RAM-only fetch through doutb -> instr_fetch.
    instr_fetch <= rom_data_out when pc_is_rom = '1' else
                   ram_data_b   when pc_is_ram = '1' else
                   (others => '0');

    -- Memory read data to WB.
    -- This keeps Option B temporarily:
    -- - old IN instruction path still exists through memwb_in_p_EN below
    -- - new memory-mapped IN at address 0xFFF0 is also supported here
    -- Previous code fed MEM/WB directly from ram_data_out only.
    mem_data_in <= in_port      when mem_is_inport = '1' else
                   ram_data_out when mem_is_ram    = '1' else
                   (others => '0');
    -- ***END CHANGES


-- PC increment
pc_plus2 <= std_logic_vector(unsigned(pc_out) + 2);

-- Sign extend immediate from instruction bits [5:0]
imm_extended <= std_logic_vector(
                    resize(signed(if_id_instr_OUT(5 downto 0)), 16));

-- ALU src mux: src_ALU=0 -> register,  src_ALU=1 -> immediate
alu_op2 <= idex_imm when idex_src_ALU = '1' else idex_rd2;

-- Write Back mux: sel_WB=0 -> ALU result,  sel_WB=1 -> memory data
wb_data <= memwb_mem_data when memwb_sel_WB = '1'
           else memwb_alu_result;

-- Register file write connections
-- **START Changes**
-- Use the MEM/WB-staged IN control so switch input is selected in the same stage
-- as the destination register and write enable.
-- Previous code:
-- w_data_rf <= wb_data;
--
-- Keeping old IN-instruction path temporarily for Option B testing while also
-- supporting memory-mapped input via mem_data_in -> MEM/WB.
w_data_rf <= in_port when memwb_in_p_EN = '1' else wb_data;
-- **END Changes**
w_addr_rf <= memwb_dest;
wr_en_rf  <= memwb_wr_en_REG;

-- Register file read address connections
-- ***START CHANGES
-- Previous code:
-- r_addr0_mux <= if_id_instr_OUT(8 downto 6) when out_p_EN = '1'
--                else if_id_instr_OUT(5 downto 3);
-- r_addr0_rf <= r_addr0_mux;
--
-- Added SHL special-case so shift-immediate reads ra as the source operand.
-- OUT already needed ra on read port 0; SHL does too.
-- Opcode/value check below assumes SHL is selected when controller drives mode_ALU = "101".
-- If you prefer, replace the mode_ALU check with an explicit opcode check.
r_addr0_mux <= if_id_instr_OUT(8 downto 6) when (out_p_EN = '1' or mode_ALU = "101")
               else if_id_instr_OUT(5 downto 3);
r_addr0_rf <= r_addr0_mux;
-- ***END CHANGES

r_addr1_rf <= if_id_instr_OUT(2 downto 0);

    -- ***START CHANGES
    -- Added registered memory-mapped output for store to address 0xFFF2.
    -- Previous code:
    -- out_port <= r_data0_rf when out_p_EN = '1' else (others => '0');
    --
    -- Keeping old OUT-instruction path temporarily for Option B testing:
    -- if out_p_EN = '1', drive old direct register output
    -- else drive the memory-mapped output register.
    out_port <= r_data0_rf when out_p_EN = '1' else out_port_reg;
    -- ***END CHANGES

-- PC register
pc_proc : process(clk, rst)
begin
    if rst = '1' then
        pc_out <= pc_reset;
    elsif rising_edge(clk) then
        if pc_src = '1' then
            pc_out <= std_logic_vector(unsigned(pc_out) +
                      unsigned(idex_imm));
        else
            pc_out <= pc_plus2;
        end if;
    end if;
end process;

    -- ***START CHANGES
    -- Added output-port register for memory-mapped store to 0xFFF2.
    -- Previous design had no memory-mapped output register.
    out_port_proc : process(clk, rst)
    begin
        if rst = '1' then
            out_port_reg <= (others => '0');
        elsif rising_edge(clk) then
            if exmem_wr_en_MEM = '1' and mem_is_outport = '1' then
                out_port_reg <= exmem_rd2;
            end if;
        end if;
    end process;
    -- ***END CHANGES

-- **START Changes**
-- Pipeline the IN-port enable forward so the write-back data mux uses a WB-stage
-- control signal instead of the decode-stage controller output.
in_p_pipe_proc : process(clk, rst)
begin
    if rst = '1' then
        idex_in_p_EN  <= '0';
        exmem_in_p_EN <= '0';
        memwb_in_p_EN <= '0';
    elsif rising_edge(clk) then
        idex_in_p_EN  <= in_p_EN;
        exmem_in_p_EN <= idex_in_p_EN;
        memwb_in_p_EN <= exmem_in_p_EN;
    end if;
end process;
-- **END Changes**

------------ COMBINATIONAL LOGIC END -----
-----------------------------------------

------------ PORT MAP START -------
-----------------------------------

--ROM INSTANTIATION START--
    u_rom : rom
        port map (
            clk   => clk,
            rst   => rst,
            ena   => rom_ena,
            addra => rom_addra,
            douta => rom_data_out
        );
--ROM INSTANTIATION END--

--RAM INSTANTIATION START--
    u_ram : ram
        port map
        (
            clk   => clk,
            rst   => rst,

            ena   => ram_ena,
            wea   => ram_wea,
            addra => ram_addra,
            dina  => ram_dina,
            douta => ram_data_out,

            enb   => ram_enb,
            addrb => ram_addrb,
            doutb => ram_data_b
        );
--RAM INSTANTIATION END--

--IF/ID INSTANTIATION START--
    u_if_id : IF_ID
        port map
        (
            clk          => clk,
            reset        => rst,
            in_instr     => instr_fetch,
            in_pc_plus2  => pc_plus2,
            out_instr    => if_id_instr_OUT,
            out_pc_plus2 => if_id_pc_plus2_OUT
        );
--IF/ID INSTANTIATION END--

--CONTROLLER INSTANTIATION START--
    u_ctrl : controller
        port map
        (
            clk       => clk,
            reset     => rst,
            opcode    => if_id_instr_OUT(15 downto 9),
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
--CONTROLLER INSTANTIATION END--

-- REGISTER FILE INSTANTIATION START -- 
    u_register_file : register_file
        port map
        (
            clk     => clk,
            reset   => rst,
            wr_en   => wr_en_rf,
            w_addr  => w_addr_rf,
            w_data  => w_data_rf,
            r_addr0 => r_addr0_rf,
            r_addr1 => r_addr1_rf,
            r_data0 => r_data0_rf,
            r_data1 => r_data1_rf
        );
-- REGISTER FILE INSTANTIATION END -- 

--ID/EX INSTANTIATION START--
    u_idex : ID_EX
        port map
        (
            clk           => clk,
            reset         => rst,
            -- Data inputs from Decode stage
            in_rd_data1   => r_data0_rf,
            in_rd_data2   => r_data1_rf,
            in_imm        => imm_extended,
            in_dest_reg   => if_id_instr_OUT(8 downto 6),
            in_pc_plus2   => if_id_pc_plus2_OUT,
            -- ALU control signals (consumed in Execute)
            in_alu_mode   => mode_ALU,
            in_alu_src    => src_ALU,
            -- Memory control signals (riding along to MEM)
            in_wr_en_MEM     => wr_en_MEM,
            -- Write-back control signals (riding along to WB) 
            in_reg_write  => wr_en_REG,
            in_wb_src     => sel_WB,
            -- Data outputs to Execute stage 
            out_rd_data1  => idex_rd1,
            out_rd_data2  => idex_rd2,
            out_imm       => idex_imm,
            out_dest_reg  => idex_dest,
            out_pc_plus2  => idex_pc2,
            -- ALU control outputs (to ALU in Execute)
            out_alu_mode  => idex_mode_ALU,
            out_alu_src   => idex_src_ALU,
            -- Memory control outputs (forwarded to EX/MEM)
            out_wr_en_MEM => idex_wr_en_MEM,
            -- Write-back control outputs (forwarded to EX/MEM) ─
            out_reg_write => idex_wr_en_REG,
            out_wb_src    => idex_sel_WB
        );
--ID/EX INSTANTIATION END--

--ALU INSTANTIATION START--
    u_alu : Alu
        port map
        (
            a           => idex_rd1,
            b           => alu_op2,
            control_sel => idex_mode_ALU,
            result      => alu_result,
            Carry       => flag_carry,
            Zero        => flag_zero,
            Negative    => flag_neg
        );
--ALU INSTANTIATION END--

--EX/MEM INSTANTIATION START--
    u_exmem : EX_MEM
        port map
        (
            clk            => clk,
            reset          => rst,
            --  Data inputs from Execute stage 
            in_alu_result  => alu_result,
            in_rd_data2    => idex_rd2,
            in_dest_reg    => idex_dest,
            in_pc_plus2    => idex_pc2,
            --  Memory control signals (consumed in MEM)
            in_wr_en_MEM      => idex_wr_en_MEM,
            -- ── Write-back control signals (riding along to WB) 
            in_reg_write   => idex_wr_en_REG,
            in_wb_src      => idex_sel_WB,
            -- Data outputs to Memory Access stage
            out_alu_result => exmem_alu_result,
            out_rd_data2   => exmem_rd2,
            out_dest_reg   => exmem_dest,
            out_pc_plus2   => exmem_pc2,
            --  Memory control outputs (to data RAM)
            out_wr_en_MEM  => exmem_wr_en_MEM,
            --  Write-back control outputs (forwarded to MEM/WB) 
            out_reg_write  => exmem_wr_en_REG,
            out_wb_src     => exmem_sel_WB
        );
--EX/MEM INSTANTIATION END--

--MEM/WB INSTANTIATION START--
    u_memwb : MEM_WB
        port map
        (
            clk            => clk,
            reset          => rst,
            -- Data inputs from Memory Access stage
            in_alu_result  => exmem_alu_result,
            -- ***START CHANGES
            -- Previous code:
            -- in_mem_data    => ram_data_out,
            --
            -- Now feeds decoded memory data so loads can come from RAM or memory-mapped in_port.
            in_mem_data    => mem_data_in,
            -- ***END CHANGES
            in_dest_reg    => exmem_dest,
            in_pc_plus2    => exmem_pc2,
            
            -- Write-back control signals (consumed in WB)
            in_reg_write   => exmem_wr_en_REG,
            in_wb_src      => exmem_sel_WB,
            
            --  Data outputs to Write Back stage 
            out_alu_result => memwb_alu_result,
            out_mem_data   => memwb_mem_data,
            out_dest_reg   => memwb_dest,
            out_pc_plus2   => memwb_pc2,
            -- Write-back control outputs
            out_reg_write  => memwb_wr_en_REG,
            out_wb_src     => memwb_sel_WB
        );
--MEM/WB INSTANTIATION END--

------------ PORT MAP END --------
-----------------------------------

end Behavioral;