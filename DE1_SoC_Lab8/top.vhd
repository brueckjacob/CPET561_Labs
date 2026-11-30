library ieee;
use ieee.std_logic_1164.all;

entity top is
  Port(
    clk, reset_n  : in  std_logic;
    filter_en     : in  std_logic;
    data_in       : in  std_logic_vector(15 downto 0);
    lp_data_out   : out std_logic_vector(15 downto 0);
    hp_data_out   : out std_logic_vector(15 downto 0)
  );
end top;

architecture arch of top is

  component low_pass_filter is
    Port(
      clk, reset_n  : in  std_logic;
      filter_en     : in  std_logic;
      data_in       : in  std_logic_vector(15 downto 0);
      data_out      : out std_logic_vector(15 downto 0)
    );
  end component;
  
  component high_pass_filter is
    Port(
      clk, reset_n  : in  std_logic;
      filter_en     : in  std_logic;
      data_in       : in  std_logic_vector(15 downto 0);
      data_out      : out std_logic_vector(15 downto 0)
    );
  end component;
  
begin
  
  lpf_inst : low_pass_filter
    port map(
      clk         => clk,
      reset_n     => reset_n,
      filter_en   => filter_en,
      data_in     => data_in,
      data_out    => lp_data_out
    );
    
  hpf_inst : high_pass_filter
    port map(
      clk         => clk,
      reset_n     => reset_n,
      filter_en   => filter_en,
      data_in     => data_in,
      data_out    => hp_data_out
    );
    
end arch;