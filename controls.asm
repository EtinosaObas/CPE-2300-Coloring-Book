.data
.align 2

in_menu:
    .word 1

current_color:
    .word 2


.text
.globl main
.globl handle_key
.globl handle_mouse

#deleted WIDTH and HEIGHT since they are defined in main file

.equ FB_ADDR,             0x20000000
.equ PAL_ADDR,            0x21000000
.equ PRESENT_ADDR,        0x21001008

.equ KEY_QUEUE_ADDR,      0x4000002C
.equ MOUSE_X_ADDR,        0x40000030
.equ MOUSE_Y_ADDR,        0x40000034
.equ MOUSE_BUTTONS_ADDR,  0x40000038


# handle_key(key, &in_menu, &current_color)
# a0 = key
# a1 = in_menu pointer
# a2 = current_color pointer

handle_key:

    beqz a0, key_return

    # escape
    li t0, 27
    beq a0, t0, escape

    # in_menu
    lw t0, 0(a1)
    bnez t0, key_menu

    # key >= '0'
    li t0, 48
    blt a0, t0, key_return

    # key <= '9'
    li t0, 57
    bgt a0, t0, key_return

    # ASCII to int
    addi t1, a0, -48

    # color 10
    bnez t1, set_color
    li t1, 10

set_color:
    sw t1, 0(a2)
    j key_return


escape:

    li t0, 1
    sw t0, 0(a1)

    addi sp, sp, -16
    sw ra, 12(sp)

    jal draw_menu

    lw ra, 12(sp)
    addi sp, sp, 16

    j key_return



# template 1-6

key_menu:

    li t0, 49
    blt a0, t0, key_return

    li t0, 54
    bgt a0, t0, key_return

    # template number
    addi a0, a0, -48

    addi sp, sp, -16
    sw ra, 12(sp)
    sw a1, 8(sp)		#load_template can overwrite a1

    jal load_template
	
    lw a1, 8(sp)		# restore a1
    lw ra, 12(sp)
    addi sp, sp, 16

    # in_menu = 0
    sw zero, 0(a1)

key_return:
    ret

# handle_mouse(current_color)
# a0 = current color


handle_mouse:

    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)

    mv s0, a0

    # mouse buttons
    li t0, MOUSE_BUTTONS_ADDR
    lw t1, 0(t0)

    andi t1, t1, 1
    beqz t1, mouse_return

    # X
    li t0, MOUSE_X_ADDR
    lw t1, 0(t0)

    # Y
    li t0, MOUSE_Y_ADDR
    lw t2, 0(t0)

    # X width
    blt t1, zero, mouse_return

    li t3, WIDTH
    bge t1, t3, mouse_return

    # Y height
    blt t2, zero, mouse_return

    li t3, HEIGHT
    bge t2, t3, mouse_return

    # index = y * WIDTH + x
    li t3, WIDTH
    mul t4, t2, t3
    add t4, t4, t1

    # Address = FB_ADDR + index
    li t5, FB_ADDR
    add t5, t5, t4

    # framebuffer pixel
    # lbu t6, 0(t5)               # outline functionality

    # pixel value 1
    # li t0, 1			  # outline functionality
    # beq t6, t0, mouse_return	  # outline functionality

    # current color
    sb s0, 0(t5)

mouse_return:

    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32

    ret

main:			#renamed label input_main to main

    # in_menu = 1
    li t0, 1
    la t1, in_menu
    sw t0, 0(t1)

    # current_color = 2
    li t0, 2
    la t1, current_color
    sw t0, 0(t1)

    # init_palette
    jal init_palette

    # draw_menu
    jal draw_menu

    # present screen
    jal present


input_main_loop:

    # keyboard queue
    li t0, KEY_QUEUE_ADDR
    lw a0, 0(t0)

    la a1, in_menu
    la a2, current_color

    jal handle_key

    # check menu 
    la t0, in_menu
    lw t1, 0(t0)

    bnez t1, skip_mouse

    # current color
    la t0, current_color
    lw a0, 0(t0)

    jal handle_mouse

skip_mouse:

    # Present screen
    jal present

    # Infinite loop
    j input_main_loop

