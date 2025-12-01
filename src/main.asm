org 0x7C00
bits 16

%define ENDL 0x0D, 0x0A         ; newline

start:
    jmp main
; Prints a string to the screen 
; Params: ds:si -> points to string
;
puts:
    push si
    push ax
    push bx

.loop:
    lodsb
    or al, al       ; loads next char in al
    jz .done        ; verfy if next char is null?
    

    mov ah, 0x0e    ; call bios interrupt
    mov bh, 0
    int 0x10

    jmp .loop

.done:
    pop bx
    pop ax
    pop si
    ret

main:
    ; setup data segments
    mov ax, 0
    mov ds, ax      ;since you can't write to ds/es directly
    mov es, ax

    ; setup stack
    mov ss, ax
    mov sp, 0x7C00

    ; print msg
    mov si, msg_hello
    call puts

    hlt

.halt:
    jmp .halt

msg_hello: db "Hello, World!" , ENDL, 0
times 510-($-$$) db 0
dw 0AA55h