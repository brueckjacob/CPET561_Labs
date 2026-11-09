#include "system.h"
#include <stdio.h>

volatile unsigned int *key_ptr 		= (unsigned int*) PUSHBUTTONS_BASE;
volatile unsigned char *led_ptr 	= (volatile unsigned char*) LEDS_BASE;

void ram_test_8(unsigned int first_addr, unsigned int num_bytes, unsigned int test_data)
{
	volatile unsigned char *ram_ptr = (volatile unsigned char*) first_addr;
	unsigned char		   expected = (unsigned char) test_data;
	unsigned char		   read;
	unsigned int		   i;

	for (i = 0; i < num_bytes; i++)
	{
		ram_ptr[i] = expected;
	}

	for (i = 0; i < num_bytes; i++)
	{
		read = ram_ptr[i];
		if (read != expected)
		{
			*led_ptr = 0xFF;
			printf("ERROR: Address: 0x%04X_%04X Read: 0x%02X Expected: 0x%02X\n",
		   (unsigned int)&ram_ptr[i] >> 16, (unsigned int)&ram_ptr[i] & 0xFFFF,
		   read, expected);
		}
	}
}

void ram_test_16(unsigned int first_addr, unsigned int num_bytes, unsigned int test_data)
{
	volatile unsigned short *ram_ptr = (volatile unsigned short*) first_addr;
	unsigned short		    expected = (unsigned short) test_data;
	unsigned short			read;
	unsigned int		    i;

	for (i = 0; i < num_bytes / 2; i++)
	{
		ram_ptr[i] = expected;
	}

	for (i = 0; i < num_bytes / 2; i++)
	{
		read = ram_ptr[i];
		if (read != expected)
		{
			*led_ptr = 0xFF;
			printf("ERROR: Address: 0x%04X_%04X Read: 0x%02X Expected: 0x%02X\n",
		   (unsigned int)&ram_ptr[i] >> 16, (unsigned int)&ram_ptr[i] & 0xFFFF,
		   read, expected);
		}
	}
}

void ram_test_32(unsigned int first_addr, unsigned int num_bytes, unsigned int test_data)
{
	volatile unsigned int  *ram_ptr = (volatile unsigned int*) first_addr;
	unsigned int		   expected = (unsigned int) test_data;
	unsigned int		   read;
	unsigned int		   i;

	for (i = 0; i < num_bytes / 4; i++)
	{
		ram_ptr[i] = expected;
	}

	for (i = 0; i < num_bytes / 4; i++)
	{
		read = ram_ptr[i];
		if (read != expected)
		{
			*led_ptr = 0xFF;
			printf("ERROR: Address: 0x%04X_%04X Read: 0x%02X Expected: 0x%02X\n",
			(unsigned int)&ram_ptr[i] >> 16, (unsigned int)&ram_ptr[i] & 0xFFFF,
			read, expected);
		}
	}
}

int main(void)
{
	while (1)
	{
	    *led_ptr = 0x00;
	    ram_test_8(INFERRED_RAM_BE_BASE, 16384, 0x00);
	    *led_ptr = 0x00;
	    ram_test_16(INFERRED_RAM_BE_BASE, 16384, 0x1234);
	    *led_ptr = 0x00;
	    ram_test_32(INFERRED_RAM_BE_BASE, 16384, 0xABCDEF90);

	    if ((*key_ptr & 0x2) == 0)      /* KEY1 pressed */
	    {
	        *led_ptr = 0xAB;            /* any unique pattern */
	        printf("RAM TEST DONE\n");
	        break;
	    }
	}
	return 0;
}
