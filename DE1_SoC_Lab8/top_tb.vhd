library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity top_tb is
end top_tb;

architecture arch of top_tb is
  
  component top is
    Port(
      clk, reset_n  : in  std_logic;
      filter_en     : in  std_logic;
      data_in       : in  std_logic_vector(15 downto 0);
      lp_data_out   : out std_logic_vector(15 downto 0);
      hp_data_out   : out std_logic_vector(15 downto 0)
    );
  end component;
  
  constant CLK_PERIOD : time := 20 ns;  --50 MHz
  
  type sample_array is array (0 to 39) of signed(15 downto 0);
  signal audioSampleArray : sample_array := (others => (others => '0'));
  
  signal clk          : std_logic := '0';
  signal reset_n      : std_logic := '0';
  signal filter_en    : std_logic := '0';
  signal data_in      : std_logic_vector(15 downto 0) := (others => '0');
  signal lp_data_out  : std_logic_vector(15 downto 0);
  signal hp_data_out  : std_logic_vector(15 downto 0);
  signal sim_done     : boolean := false;
  
  begin
  
    uut : top
      port map(
        clk         => clk,
        reset_n     => reset_n,
        filter_en   => filter_en,
        data_in     => data_in,
        lp_data_out => lp_data_out,
        hp_data_out => hp_data_out
      );
      
    clk_gen : process
    begin
      while not sim_done loop
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
      end loop;
      wait;
    end process clk_gen;
    
    stimulus : process is
      file read_file      : text open read_mode   is "./src/verification_src/one_cycle_200_8k.csv";
      file lp_file        : text open write_mode  is "./src/verification_src/output_waveform_lp.csv";
      file hp_file        : text open write_mode  is "./src/verification_src/output_waveform_hp.csv";
      variable lineIn     : line;
      variable lineOut    : line;
      variable readValue  : integer;
      variable writeValue : integer;
      
    begin
    
      wait for 100 ns;
      reset_n <= '1';
      
      --Read from file to array
      for i in 0 to 39 loop
        readline(read_file, lineIn);
        read(lineIn, readValue);
        audioSampleArray(i) <= to_signed(readValue, 16);
        wait for 50 ns;
      end loop;
      file_close(read_file);
      
      --Apply test data and put results in output
      for i in 1 to 10 loop
        for j in 0 to 39 loop
        
          wait until falling_edge(clk);
          data_in   <= std_logic_vector(audioSampleArray(j));
          filter_en <= '1';
          wait until falling_edge(clk);
          filter_en <= '0';
          
          writeValue := to_integer(signed(lp_data_out));
          write(lineOut, writeValue);
          writeline(lp_file, lineOut);
          
          writeValue := to_integer(signed(hp_data_out));
          write(lineOut, writeValue);
          writeline(hp_file, lineOut);
          
          for k in 1 to 10 loop
            wait until falling_edge(clk);
          end loop;
          
        end loop;
      end loop;
      
      file_close(lp_file);
      file_close(hp_file);
      
      sim_done <= true;
      wait for 100 ns;
      
      wait;
    end process stimulus;
   
end arch;