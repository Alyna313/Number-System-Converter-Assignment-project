; =========================================================
; COAL PROJECT: NUMBER SYSTEM CONVERTER
; Language: Assembly (TASM/MASM)
; Author: Your Name
; =========================================================
; Description:
;   This program performs conversions between:
;   - Binary <-> Decimal
;   - Binary <-> Hexadecimal
;   - Hexadecimal -> Decimal (Implied by menu)
; =========================================================

.model small
.stack 100h
.data
menu db 13,10,'==============================',13,10
     db '   NUMBER SYSTEM CONVERTER   ',13,10
     db '==============================',13,10
     db '1. Binary to Decimal',13,10
     db '2. Decimal to Binary',13,10
     db '3. Binary to Hexadecimal',13,10
     db '4. Hexadecimal to Decimal',13,10
     db '5. Exit',13,10
     db 'Enter your choice (1-5): $'

msg_bin db 13,10,'Enter Binary Number: $'
msg_dec db 13,10,'Enter Decimal Number: $'
msg_hex db 13,10,'Enter Hexadecimal Number: $'

out_dec db 13,10,'Decimal Output: $'
out_bin db 13,10,'Binary Output: $'
out_hex db 13,10,'Hexadecimal Output: $'
err_msg db 13,10,'Invalid Input/Choice. Try again.$'

; Correct input buffer for INT 21h / AH=0Ah
buffer db 20           ; maximum length user can type
       db ?            ; actual number of chars entered
       db 20 dup('$')    ; buffer area for characters (changed '?' to '$' for clarity)

choice db ?

.code
main proc
    mov ax, @data
    mov ds, ax

start_menu:
    mov ah, 9
    lea dx, menu
    int 21h

    mov ah, 1
    int 21h
    mov choice, al

    cmp choice, '1'
    je bin_to_dec
    cmp choice, '2'
    je dec_to_bin
    cmp choice, '3'
    je bin_to_hex
    cmp choice, '4'
    je hex_to_dec
    cmp choice, '5'
    je exit_prog

    ; Handle invalid choice
    mov ah, 9
    lea dx, err_msg
    int 21h
    jmp start_menu

; -------------------------------
; 1. Binary to Decimal
; -------------------------------
; Accumulates value in BX, then converts BX to decimal ASCII
bin_to_dec:
    mov ah,9
    lea dx, msg_bin
    int 21h

    call read_string
    lea si, buffer+2  ; input starts after 2 bytes

    xor bx,bx    ; bx = result accumulator
next_bit:
    mov al,[si]
    cmp al,0
    je print_decimal
    shl bx,1         ; BX = BX * 2
    sub al,'0'       ; AL = binary digit value (0 or 1)
    add bl,al        ; Add digit to lower byte (BL is fine as AL is 0 or 1)
    inc si
    jmp next_bit

print_decimal:
    mov cx,0
    mov ax,bx    ; AX = final decimal value
    cmp ax,0     ; Handle case where input was '0'
    je print_zero
conv_dec:
    mov dx,0
    mov bx,10
    div bx       ; AX = quotient, DX = remainder
    push dx
    inc cx
    cmp ax,0
    jne conv_dec
    jmp print_digits

print_zero:
    mov dl,'0'
    mov ah,2
    int 21h
    jmp start_menu

print_digits:
    mov ah,9
    lea dx,out_dec
    int 21h
print_loop:
    pop dx
    add dl,'0'
    mov ah,2
    int 21h
    loop print_loop
    jmp start_menu

; -------------------------------
; 2. Decimal to Binary  <-- FIX: Corrected input reading/accumulation
; -------------------------------
dec_to_bin:
    mov ah,9
    lea dx,msg_dec
    int 21h

    call read_string
    lea si, buffer+2

    xor ax,ax          ; AX = accumulator for decimal number
    mov bx,10          ; BX = divisor/multiplier 10
read_dec:
    mov cl,[si]        ; Use CL to hold the current character
    cmp cl,0
    je convert_bin     ; End of string

    ; 1. Convert digit char to value
    sub cl,'0'
    mov ch,0           ; CX = digit value (0-9)

    ; 2. AX = AX * 10
    push cx            ; Save digit value
    mul bx             ; AX = AX * 10 (DX:AX contains result)
    pop cx             ; Restore digit value

    ; 3. AX = AX + digit
    add ax,cx          ; Add digit value (CX) to AX
    inc si
    jmp read_dec

convert_bin:
    mov cx,0
    mov bx,ax          ; BX holds the decimal number to convert
    cmp bx,0
    je print_zero_bin  ; Handle input 0

store_bits:
    mov dx,0
    mov ax,bx
    mov bx,2
    div bx             ; AX = quotient, DX = remainder (0 or 1)
    push dx
    inc cx
    mov bx,ax          ; New value for division
    cmp bx,0
    jne store_bits

    mov ah,9
    lea dx,out_bin
    int 21h

print_bits:
    pop dx
    add dl,'0'
    mov ah,2
    int 21h
    loop print_bits
    jmp start_menu

print_zero_bin:
    mov dl,'0'
    mov ah,2
    int 21h
    jmp start_menu

; -------------------------------
; 3. Binary to Hexadecimal
; -------------------------------
; Accumulates value in BX, then converts BX to hex ASCII
bin_to_hex:
    mov ah,9
    lea dx,msg_bin
    int 21h
    call read_string
    lea si,buffer+2

    xor bx,bx
next_bit_hex:
    mov al,[si]
    cmp al,0
    je show_hex
    shl bx,1
    sub al,'0'
    add bl,al
    inc si
    jmp next_bit_hex

show_hex:
    mov ah,9
    lea dx,out_hex
    int 21h

    mov ax,bx
    cmp ax,0
    je print_zero_hex

    mov cx,0
store_hex:
    mov dx,0
    mov bx,16
    div bx
    push dx
    inc cx
    cmp ax,0
    jne store_hex

print_hex_digits:
    pop dx
    cmp dl,9
    jle digit
    add dl,55       ; A-F: ASCII 'A' is 65, need to add 10+(65-10-55) = 10 to get 65
    jmp out_char
digit:
    add dl,'0'
out_char:
    mov ah,2
    int 21h
    loop print_hex_digits
    jmp start_menu

print_zero_hex:
    mov dl,'0'
    mov ah,2
    int 21h
    jmp start_menu

; -------------------------------
; 4. Hexadecimal to Decimal  <-- FIX: Corrected accumulation (add bx, ax)
; -------------------------------
hex_to_dec:
    mov ah,9
    lea dx,msg_hex
    int 21h

    call read_string
    lea si,buffer+2

    xor bx,bx ; BX = accumulator
next_hex:
    mov al,[si]
    cmp al,0
    je show_dec

    ; 1. Shift current result by 4 (BX = BX * 16)
    shl bx,4
    
    ; 2. Get digit value into AL
    cmp al,'9'
    jle hex_num ; Digit 0-9
    cmp al,'F'
    jle hex_alpha_upper ; A-F (uppercase)
    sub al,87   ; a-f (lowercase 'a' is 97. 97-10=87)
    jmp add_val
hex_alpha_upper:
    sub al,55   ; A-F (uppercase 'A' is 65. 65-10=55)
    jmp add_val
hex_num:
    sub al,'0'  ; 0-9
add_val:
    mov ah,0    ; Clear AH, so AX = digit value
    add bx,ax   ; ADD new digit to the 16-bit accumulator BX
    inc si
    jmp next_hex

show_dec:
    mov cx,0
    mov ax,bx ; AX = final decimal value
    cmp ax,0
    je print_zero_dec

conv_dec2:
    mov dx,0
    mov bx,10
    div bx
    push dx
    inc cx
    cmp ax,0
    jne conv_dec2

    mov ah,9
    lea dx,out_dec
    int 21h

print_dec2:
    pop dx
    add dl,'0'
    mov ah,2
    int 21h
    loop print_dec2
    jmp start_menu

print_zero_dec:
    mov dl,'0'
    mov ah,2
    int 21h
    jmp start_menu

; -------------------------------
; Input String Routine
; -------------------------------
read_string proc
    lea dx,buffer
    mov ah,0Ah
    int 21h

    ; Add string terminator (0) after the input characters
    mov al,[buffer+1]      ; AL = number of chars entered
    mov ah,0               ; AX = number of chars entered
    mov si,offset buffer+2
    add si,ax              ; SI points to byte after last char
    mov byte ptr [si],0    ; Set string terminator
    ret
read_string endp

exit_prog:
    mov ah,4Ch
    int 21h
;main endp
end main