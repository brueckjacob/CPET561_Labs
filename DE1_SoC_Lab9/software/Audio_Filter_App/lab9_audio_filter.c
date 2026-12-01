#include <stdio.h>
#include <fcntl.h>
#include <unistd.h>
#include "io.h"
#include "system.h"
#include "alt_types.h"
#include "sys/alt_irq.h"
#include "altera_avalon_timer_regs.h"

// Standard embedded type defs
typedef   signed char   sint8;
typedef unsigned char   uint8;
typedef   signed short  sint16;
typedef unsigned short  uint16;
typedef   signed long   sint32;
typedef unsigned long   uint32;

#define MAX_SAMPLES   0x80000
#define SAMPLE_RATE   48000
#define FIRST_TIME    1
#define WAV_PATH      "/mnt/host/piano2.wav"

// Global vars
volatile uint32 SAMPLE_CNT = 0;
uint32 CHANNELS = 0;
volatile int MODE = -1;
volatile int MODE_CHANGED = 0;
#ifdef PIN_BASE
volatile uint16 TOGGLE = 0;
#endif

//pointers
volatile uint16* SdramPtr   = (volatile uint16*)NEW_SDRAM_CONTROLLER_0_BASE;
volatile uint32* AudioPtr   = (volatile uint32*)AUDIO_0_BASE;
volatile uint16* FilterPtr  = (volatile uint16*)AUDIO_FILTER_IP_0_BASE;
volatile uint32* SwPtr      = (volatile uint32*)PIO_0_BASE;
#ifdef PIN_BASE
volatile uint32* PinPtr     = (volatile uint32*)PIN_BASE;
#endif

#ifdef ALT_ENHANCED_INTERRUPT_API_PRESENT
  #define ISR_ARGS void *context
#else
  #define ISR_ARGS void *context, alt_u32 id
#endif

void set_mode(void)
{
	uint32 sw = SwPtr[0];
	int new_mode;

	if (sw & 0x1)      new_mode = 1;    // low pass
	else if (sw & 0x2) new_mode = 2;    // high pass
	else               new_mode = 0;    // bypass

	if (new_mode != MODE)               // only touch the filter on a change
	{
		MODE = new_mode;
		if (MODE == 1)      FilterPtr[1] = 0;
		else if (MODE == 2) FilterPtr[1] = 1;
		MODE_CHANGED = 1;               // main() prints when it gets a chance
	}
}

// Timer interrupt at 48 kHz
void timer_isr(ISR_ARGS)
{
  sint16 left, right, in, out;
  
  IOWR_ALTERA_AVALON_TIMER_STATUS(TIMER_0_BASE, 0);
  
	static uint16 sw_div = 0;
	if (++sw_div >= 480)       // 48000 / 480 = every 10 ms
	{
		sw_div = 0;
		set_mode();
	}
  
#ifdef PIN_BASE
  TOGGLE ^= 1;
  *PinPtr = TOGGLE;
#endif

  if (SAMPLE_CNT + CHANNELS <= MAX_SAMPLES)
  {
    left = (sint16)SdramPtr[SAMPLE_CNT++];
    
    if(CHANNELS == 2)
    {
      right = (sint16)SdramPtr[SAMPLE_CNT++];
      in = (left + right) / 2;
    }
    else
    {
      in = left;
    }
    
    if (MODE == 0)
    {
      out = in;
    }
    else
    {
      FilterPtr[0] = (uint16)in;
      out = (sint16)FilterPtr[0];
    }
    
    AudioPtr[3] = (uint16)out;
    AudioPtr[2] = (uint16)out;
  }
  else
  {
    SAMPLE_CNT = 0;
  }
}

void read_file(void)
{
	uint8  ChunkID[4], Format[4], Subchunk1ID[4], Subchunk2ID[4];
	uint32 ChunkSize, Subchunk1Size, SampleRate, ByteRate, Subchunk2Size;
	uint16 AudioFormat, NumChannels, BlockAlign, BitsPerSample;
	int fd, bytes;
	uint32 i = 0;

	fd = open(WAV_PATH, O_RDONLY);
	if (fd < 0)
	{
		printf("error, no file open!\n");
		return;
	}

	printf("file opened.\n");
	read(fd, ChunkID, 4);
	read(fd, &ChunkSize, 4);
	read(fd, Format, 4);
	read(fd, Subchunk1ID, 4);
	read(fd, &Subchunk1Size, 4);
	read(fd, &AudioFormat, 2);
	read(fd, &NumChannels, 2);
	read(fd, &SampleRate, 4);
	read(fd, &ByteRate, 4);
	read(fd, &BlockAlign, 2);
	read(fd, &BitsPerSample, 2);
	read(fd, Subchunk2ID, 4);
	read(fd, &Subchunk2Size, 4);

	CHANNELS = NumChannels;
	printf("%u channel(s), %lu Hz, %u-bit\n", NumChannels, SampleRate, BitsPerSample);

	while (i < MAX_SAMPLES)            // read data in big chunks straight into SDRAM
	{
		bytes = read(fd, (void*)&SdramPtr[i], (MAX_SAMPLES - i) * 2);
		if (bytes <= 0)
			break;
		i += bytes / 2;
	}
	while (i < MAX_SAMPLES)            // pad the rest with silence
	{
		SdramPtr[i++] = 0;
	}

	close(fd);
	printf("file read\n");
}
int main(void)
{
  alt_u32 period;
  
  printf("Lab 9 Audio Filter Running.\n");
  
#if (FIRST_TIME)
  read_file();
#else
  CHANNELS = 2;
#endif
  if (CHANNELS == 0)
    return 1;

  set_mode();
  MODE_CHANGED = 1;
  
  AudioPtr[0] = 0x8;
  AudioPtr[0] = 0x0;
  
#ifdef ALT_ENHANCED_INTERRUPT_API_PRESENT
  alt_ic_isr_register(TIMER_0_IRQ_INTERRUPT_CONTROLLER_ID, TIMER_0_IRQ, timer_isr, 0, 0);
#else
  alt_irq_register(TIMER_0_IRQ, 0, timer_isr);
#endif

  period = TIMER_0_FREQ / SAMPLE_RATE - 1;
  IOWR_ALTERA_AVALON_TIMER_PERIODL(TIMER_0_BASE, period & 0xFFFF);
	IOWR_ALTERA_AVALON_TIMER_PERIODH(TIMER_0_BASE, period >> 16);
	IOWR_ALTERA_AVALON_TIMER_CONTROL(TIMER_0_BASE,
	      ALTERA_AVALON_TIMER_CONTROL_ITO_MSK  |
	      ALTERA_AVALON_TIMER_CONTROL_CONT_MSK |
	      ALTERA_AVALON_TIMER_CONTROL_START_MSK);
        
while (1)
{
    if (MODE_CHANGED)
    {
        MODE_CHANGED = 0;
        if (MODE == 1)      printf("Low pass\n");
        else if (MODE == 2) printf("High pass\n");
        else                printf("No filter\n");
    }
}
  
  return 0;
}
