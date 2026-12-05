.data
# colors[11]
colors:
    .word 0xFFFFFF, 0x141414, 0xDC3232, 0x3278DC, 0x32C832		#a word (4 bytes) allocated for each RGB value
    .word 0xF0C832, 0xB432DC, 0x32DCDC, 0xF0781E, 0x787878, 0x000000	# in memory

# digits[10][5]
# elements are stored consecutively in memory so an offset can be used to 
# access each element in the fucntion draw_digit()
# each number represents one row of 3 pixes (each digit is made up of 5 rows of 3 pixels)
digits:
    .byte 7,5,5,5,7      # draw digit 0
    .byte 2,6,2,2,7      # draw digit 1
    .byte 7,1,7,4,7      # draw digit 2
    .byte 7,1,7,1,7      # draw digit 3
    .byte 5,5,7,1,1      # draw digit 4
    .byte 7,4,7,1,7      # draw digit 5
    .byte 7,4,7,5,7      # draw digit 6
    .byte 7,1,1,1,1      # draw digit 7
    .byte 7,5,7,5,7      # draw digit 8
    .byte 7,5,7,1,7      # draw digit 9
    
.text
.globl init_palette
.globl clear_screen
.globl draw_digit
.globl draw_menu
.globl present

# init_palette() --> copy selected colors into MustyV pallet
# for (i = 0; i < 11; i++) PAL[i] = colors[i];
init_palette:
    li t0, 0                 # i = 0 
    li t1, 11                # loop limit (11x for each element of colors[])
    la t2, colors   	     # address of colors[0]
    li t3, 0x21000000        # address of PAL[0] (pallet array)

palette_loop:
    bge t0, t1, palette_end  # if (i >= 11) exit loop
    lw t4, 0(t2)             # load the color stored at the address in t2 into t4
    sw t4, 0(t3)             # store the color's value in t3 (pallet) 
    addi t2, t2, 4           # offset address by 4 to get to next element in colors[]
    addi t3, t3, 4           # advance to next palette word to store next color
    addi t0, t0, 1           # i++
    j palette_loop 	     # jump to pallet_loop
 
palette_end:
    ret                      # return (pauses execution)

# clear_screen(int color) --> fills framebuffer with specified color
# for (i = 0; i < WIDTH*HEIGHT; i++)
# a0 = color 
clear_screen:
    li t0, 0                 # i = 0
    li t1, 27648             # total number of pixels; WIDTH * HEIGHT = 192 * 144
    li t2, 0x20000000        # address of current framebuffer pixel 
    			     #(0x20000000 is the starting address of MustyV framebuffer)

clear_screen_loop:
    bge t0, t1, clear_screen_end	# if (i >= WIDTH*HEIGHT) exit
    sb a0, 0(t2)             		# store color in the address contained in t2 
    addi t2, t2, 1           		# advance one byte to next pixel
    addi t0, t0, 1           		# i++
    j clear_screen_loop   		# repeat loop

clear_screen_end:
    ret                      # return (pause execution)

# draw_digit(int digit, int x, int y, int color)
# a0 = digit, a1 = x, a2 = y, a3 = color
# s0 = digit, s1 = x, s2 = y, s3 = color, s4 = row, s5 = coloumn
draw_digit:
    blt a0, zero, digit_invalid 		# if (digit < 0) exit
    li t0, 9                 			# maximum digit
    bgt a0, t0, digit_invalid 			# if (digit > 9) exit
    addi sp, sp, -32         			# allocate 32 bytes on stack for saved registers
    sw ra, 0(sp)             			
    sw s0, 4(sp)            			
    sw s1, 8(sp)             		
    sw s2, 12(sp)          			
    sw s3, 16(sp)            			
    sw s4, 20(sp)            			
    sw s5, 24(sp)            			
    mv s0, a0               	 		# s0 = digit
    mv s1, a1                			# s1 = x
    mv s2, a2                			# s2 = y
    mv s3, a3                			# s3 = color
    li s4, 0                 			# s4 = 0 (row number)

#access digit in digits[] by calculating offset based on row and column
  
digit_row:			# for(row - 0; row < 5; row++)
    li t0, 5                 	# row limit
    bge s4, t0, digit_end 	# if (row >= 5) exit
    li s5, 0                 	# col = 0

digit_col:
    li t0, 3                 		# column limit
    bge s5, t0, digit_next_row 		# if (col >= 3) next row
    li t0, 4                 		# leftmost bitmap bit
    srl t0, t0, s5           		# 4 >> s5 (column number)
    li t1, 5                 		# five bytes per digit
    mul t1, s0, t1           		# offset = digit * 5
    add t1, t1, s4           		# offset = digit * 5 + row
    la t2, digits   	     		# starting address of digits[]
    add t2, t2, t1           		# add offset to address
    lbu t3, 0(t2)            		# load digit stored in address into t3
    and t3, t3, t0           		# AND w/ bitmask
    beq t3, zero, digit_next_col 	# if result == 0 skip pixel
    add a0, s1, s5           		# first argument: x + col
    add a1, s2, s4           		# second argument: y + row
    mv a2, s3                		# third argument: color
    jal ra, set_pixel        		# set_pixel(x+col, y+row, color)

digit_next_col:
    addi s5, s5, 1           # col++
    j digit_col    	     # repeat inner loop

digit_next_row:
    addi s4, s4, 1           # row++
    j digit_row              # repeat outer loop

digit_end:
    lw ra, 0(sp)             # restore ra & saved registers
    lw s0, 4(sp)             
    lw s1, 8(sp)             
    lw s2, 12(sp)            
    lw s3, 16(sp)            
    lw s4, 20(sp)            
    lw s5, 24(sp)            
    addi sp, sp, 32          # release stack frame

digit_invalid:
    ret                      # return (either successfully draws digit or "void" if invaild; pause execution)

# draw_menu(void)  --> draws menu (six numbered boxes) for user to select template
# s0 = option (1-6), s1 = x coordinate, s2 = y coordinate, s3 = i (loop counter for border)
 draw_menu:
    addi sp, sp, -32         # allocate stack frame
    sw ra, 0(sp)             # save ra & saved registers
    sw s0, 4(sp)             
    sw s1, 8(sp)             
    sw s2, 12(sp)            
    sw s3, 16(sp)            
    
    li a0, 0                 # color = 0 (white)
    jal ra, clear_screen     # clear_screen(0)
    
    li s0, 1                 # initilize option = 1
 
# each loop draws a menu box
menu_option:
    li t0, 6                 # max option
    bgt s0, t0, menu_end     # if (option > 6) exit

# claculates coordinates for each box: x = 25 + ((option - 1) % 3) * 55 
#	- margin of 25 pixels
#	- each box spaced 55 pixels away (from left corner of one to the other)
#	- 60 pixels from top of one to the other
#	- first box at (25, 35) based on 192 x 144 framebuffer
    addi t0, s0, -1          # option - 1 (calculations start at 0, s0 still = 1)
    li t1, 3                 # three boxes per row
    rem t2, t0, t1           # (option-1) % 3	(determines column 0, 1, or 2)
    li t3, 55                # horizontal spacing
    mul t2, t2, t3           # ((option-1)%3)*55
    addi s1, t2, 25          # x = 25 + ((option-1)%3)*55
    div t2, t0, t1           # (option-1) / 3	(determines row 0 or 1)
    li t3, 60                # vertical spacing
    mul t2, t2, t3           # ((option-1)/3)*60
    addi s2, t2, 35          # y = 35 + ((option-1)/3)*60
    
    li s3, 0                 # i = 0 (initialize inner loop counter)
 
# draws square based on initial coordinate
menu_border:
# draw one pixel for top border
    li t0, 38                # border loop max
    bge s3, t0, menu_number  # if (i >= 38) exit inner loop
    add a0, s1, s3           # x+i
    mv a1, s2                # y
    li a2, 1                 # outline color
    jal ra, set_pixel        # set_pixel(x+i,y,1)

# draw one pixel for bottom border  
    add a0, s1, s3           # x+i
    addi a1, s2, 38          # y+38
    li a2, 1                 # outline color
    jal ra, set_pixel        # set_pixel(x+i,y+38,1)
    
# draw one pixel for left border 
    mv a0, s1                # x
    add a1, s2, s3           # y+i
    li a2, 1                 # outline color
    jal ra, set_pixel        # set_pixel(x,y+i,1)
   
# one pixel for right border     
    addi a0, s1, 37          # x+37
    add a1, s2, s3           # y+i
    li a2, 1                 # outline color
    jal ra, set_pixel        # set_pixel(x+37,y+i,1)

# incerment loop counter    
    addi s3, s3, 1           # i++
    j menu_border  	     # repeat border loop

# draws digit 17 pixels away from initial coordinate
menu_number:
    mv a0, s0                # option
    addi a1, s1, 17          # x+17
    addi a2, s2, 17          # y+17
    li a3, 2                 # red color index
    jal ra, draw_digit       # draw_digit(option,x+17,y+17,2)
    addi s0, s0, 1           # option++
    j menu_option  	     # repeat option loop

menu_end:
    lw ra, 0(sp)             # restore ra & saved registers
    lw s0, 4(sp)             
    lw s1, 8(sp)            
    lw s2, 12(sp)            
    lw s3, 16(sp)            
    addi sp, sp, 32          # release stack frame
    ret                      # return

# present() --> display updated framebuffer
# REG32(PRESENT_ADDR) = 1;
 present:
    li t0, 0x21001008        # address of PRESENT register
    li t1, 1                 
    sw t1, 0(t0)             # REG32(PRESENT_ADDR) = 1
    ret                      # return
