-------------------------------------------------------------------------------
-- Title      : stack
-- Project    : stack
-------------------------------------------------------------------------------
-- File       : stack.vhd
-- Author     : mrosiere
-- Company    : 
-- Created    : 2016-11-11
-- Last update: 2025-11-06
-- Platform   : 
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: LIFO stack on a ram_1r1w (asynchronous read)
--              arstn_i is an asynchronous reset, active low (it was
--              sampled on the rising edge of clk_i up to stack 1.0.2)
-------------------------------------------------------------------------------
-- Copyright (c) 2016 
-------------------------------------------------------------------------------
-- Revisions  :
-- Date        Version  Author   Description
-- 2016-11-11  1.0      mrosiere Created
-- 2017-03-05  1.0.1    mrosiere Fix sensitive list
-- 2026-11-16  1.2      mrosiere Synchronous reset srst_i next to arstn_i
-- 2026-12-08  1.3      mrosiere SIM_RANDOM_INIT passed to ram_1r1w
-------------------------------------------------------------------------------

library ieee;
use     ieee.std_logic_1164.all;
use     ieee.numeric_std.all;
library asylum;
use     asylum.math_pkg.all;
use     asylum.ram_pkg.all;

entity stack is
  -- =====[ Parameters ]==========================
  generic (
     WIDTH           : natural := 32;
     DEPTH           : natural := 4;
     OVERWRITE       : natural := 0;
     CYCLIC_PTR      : boolean := false; -- true : purely cyclic pointer (KCPSM3) :
                                          -- a pop on an empty stack still moves the
                                          -- pointer (requires OVERWRITE /= 0)
     SIM_RANDOM_INIT : boolean := false  -- Simulation only : pseudo-random initial
                                          -- content of the RAM (else 'U', see ram_1r1w)
     );
  -- =====[ Interfaces ]==========================
  port (
    clk_i       : in  std_logic;
    cke_i       : in  std_logic;
    arstn_i      : in  std_logic; -- Asynchronous reset, active low
    srst_i       : in  std_logic := '0'; -- Synchronous reset, active high (priority over cke_i)
    -- stack push
    push_val_i  : in  std_logic;
    push_ack_o  : out std_logic;
    push_data_i : in  std_logic_vector(WIDTH -1 downto 0);
    -- stack pop
    pop_val_o   : out std_logic;
    pop_ack_i   : in  std_logic;
    pop_data_o  : out std_logic_vector(WIDTH -1 downto 0));
end stack;
architecture rtl of stack is
  -- =====[ Types ]===============================

  -- =====[ Signals ]=============================

  signal push_ack       : std_logic;
  signal pop_val        : std_logic;
  signal push           : std_logic;
  signal pop            : std_logic;
                               
  signal nb_elt_r       : unsigned(log2(DEPTH)+1 -1 downto 0);
  signal ptr_last_r     : unsigned(log2(DEPTH)   -1 downto 0);
  signal empty          : std_logic;
  signal full           : std_logic;

  signal ram_read_val   : std_logic;
  signal ram_read_addr  : std_logic_vector(log2(DEPTH)   -1 downto 0);
  signal ram_read_data  : std_logic_vector(WIDTH         -1 downto 0);
  signal ram_write_val  : std_logic;
  signal ram_write_addr : std_logic_vector(log2(DEPTH)   -1 downto 0);
  signal ram_write_data : std_logic_vector(WIDTH         -1 downto 0);

  begin  -- rtl

  -----------------------------------------------------------------------------
  -- Output
  -----------------------------------------------------------------------------
  push_ack_o   <= push_ack;

  pop_val_o    <= pop_val;
  pop_data_o   <= ram_read_data;

  -----------------------------------------------------------------------------
  -- Parameters checks
  -----------------------------------------------------------------------------
  assert (not CYCLIC_PTR) or (OVERWRITE /= 0)
    report "stack : CYCLIC_PTR = true requires OVERWRITE /= 0"
    severity failure;

  -----------------------------------------------------------------------------
  -- Flags
  -----------------------------------------------------------------------------
  full         <= '1' when (nb_elt_r(log2(DEPTH)) = '1') else '0';
  empty        <= '1' when (nb_elt_r = 0) else '0';

  -----------------------------------------------------------------------------
  -- Commands
  -----------------------------------------------------------------------------
  pop_val      <= not empty;
  -- CYCLIC_PTR : a pop on an empty stack (without simultaneous push) moves
  -- the pointer anyway, the counter saturates at 0 (KCPSM3 RETURN on an
  -- empty stack : the next RETURN reads the word below)
  pop          <= (pop_ack_i and (pop_val or not push)) when CYCLIC_PTR else
                  (pop_val and pop_ack_i);
  
  gen_OVERWRITE_n: if (OVERWRITE = 0)
  generate
  push_ack     <= not full; 
  push         <= push_val_i and push_ack;
  end generate gen_OVERWRITE_n;

  gen_OVERWRITE  : if (OVERWRITE /= 0)
  generate
  push_ack     <= '1'; 
  push         <= push_val_i;
  end generate gen_OVERWRITE;
  
  -----------------------------------------------------------------------------
  -- Transition
  -----------------------------------------------------------------------------
  transition: process (clk_i, arstn_i)
  begin  -- process transition
    if (arstn_i = '0')
    then
      nb_elt_r      <= (others => '0');
      ptr_last_r    <= (others => '0');
    elsif (clk_i'event and clk_i = '1')
    then  -- rising clk_i edge
        if (srst_i = '1')
        then
          -- synchronous reset, applied whatever cke_i (as a KCPSM3 FDRE)
          nb_elt_r      <= (others => '0');
          ptr_last_r    <= (others => '0');
        elsif (cke_i = '1')
        then
          -- push and pop
          if     ((push ='1') and (pop='1'))
          then
          -- push only
          elsif  (push ='1')
          then
            if (full = '0')
            then
              nb_elt_r <= nb_elt_r  + 1;
            end if;
            ptr_last_r <= ptr_last_r+ 1;
          -- pop only
          elsif  (pop ='1')
          then
            if (empty = '0')
            then
              nb_elt_r <= nb_elt_r  - 1;
            end if;
            ptr_last_r <= ptr_last_r- 1;
          end if;
        end if;
    end if;
  end process transition;
  
  -----------------------------------------------------------------------------
  -- RAM Instance
  -----------------------------------------------------------------------------
  ram_write_val  <= push;
  ram_write_addr <= std_logic_vector(ptr_last_r) when  ram_read_val = '0' else
                    ram_read_addr;
  ram_write_data <= push_data_i;

  ram_read_val   <= pop;
  ram_read_addr  <= std_logic_vector(ptr_last_r-1);

  ins_ram_1r1w : ram_1r1w
    generic map
    (WIDTH           => WIDTH
    ,DEPTH           => DEPTH
    ,SYNC_READ       => false
    ,SIM_RANDOM_INIT => SIM_RANDOM_INIT
    )
    port map
    (clk_i    => clk_i
    ,cke_i    => cke_i
--  ,arstn_i  => arstn_i        
    ,re_i     => ram_read_val  
    ,raddr_i  => ram_read_addr 
    ,rdata_o  => ram_read_data 
    ,we_i     => ram_write_val 
    ,waddr_i  => ram_write_addr
    ,wdata_i  => ram_write_data
    );

end rtl;
