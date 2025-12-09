org 0x7C00
bits 16

%define ENDL 0x0D, 0x0A         ; newline

;
; FAT12 header
; 
jmp short start
nop

bdb_oem:                    db 'MSWIN4.1'           ; 8 bytes
bdb_bytes_per_sector:       dw 512
bdb_sectors_per_cluster:    db 1
bdb_reserved_sectors:       dw 1
bdb_fat_count:              db 2
bdb_dir_entries_count:      dw 0E0h
bdb_total_sectors:          dw 2880                 ; 2880 * 512 = 1.44MB
bdb_media_descriptor_type:  db 0F0h                 ; F0 = 3.5" floppy disk
bdb_sectors_per_fat:        dw 9                    ; 9 sectors/fat
bdb_sectors_per_track:      dw 18
bdb_heads:                  dw 2
bdb_hidden_sectors:         dd 0
bdb_large_sector_count:     dd 0

; extended boot record
ebr_drive_number:           db 0                    ; 0x00 floppy, 0x80 hdd, useless
                            db 0                    ; reserved
ebr_signature:              db 29h
ebr_volume_id:              db 12h, 34h, 56h, 78h   ; serial number, value doesn't matter
ebr_volume_label:           db 'NANOBYTE OS'        ; 11 bytes, padded with spaces
ebr_system_id:              db 'FAT12   '           ; 8 bytes

;
; Headers End
;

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
    jz .done        ; verfy if next char is null
    

    mov ah, 0x0E    ; call bios interrupt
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

    ; read from disk
    mov [ebr_drive_number], dl
    mov ax, 1
    mov cl, 1
    mov bx, 0x7E00
    call disk_read


    ; print msg
    mov si, msg_hello
    call puts

    cli
    hlt

; 
; Error handler
; 

floppy_error:
    mov si, msg_read_failed
    call puts
    jmp wait_key_and_reboot

wait_key_and_reboot:
    mov ah, 0
    int 16h
    jmp 0FFFFh:0

.halt:
    cli
    hlt


;
;   Disk Routiunes
;

;
; Converts LBA to CHS address (Cylinder Head Sector)
;   Params:   ax: LBA address
;   
;   Returns:    cx  sector (bits 0-5) and cylinder (bits 6-15)
;               dh  head        
;
;

lba_to_chs:

    push ax
    push dx

    xor dx, dx                          ; dx = 0
    div word [bdb_sectors_per_track]    ; ax = LBA / SectorsPerTrack
                                        ; dx = LBA

    inc dx                              ; dx = ( LBA / SectorsPerTrack ) + 1
    mov cx, dx                          ; cx = sector

    xor dx, dx
    div word [bdb_heads]                ; ax = ( LBA / SectorsPerTrack ) / heads = cylinder
                                        ; dx = ( LBA / SectorsPerTrack ) % heads = head
    mov dh, dl
    mov ch, al
    shl ah, 6
    or cl, ah

    pop ax
    mov dl, al
    pop ax
    ret


;
; Read Sector from disk
; Parameters:   ax: LBA addr
;               cl: Number of sectors to read
;               dl: driver number
;               es:bx: memory address where to store read data
; 

disk_read:

    push ax
    push bx
    push cx
    push dx
    push di

    push cx 
    call lba_to_chs
    pop ax

    mov ah, 02h 
    mov di, 3

.retry:
    pusha               ; save all registers because BIOS may modify
    stc                 ; set carry flag
    int 13h             ; carry flag cleared = success
    jnc .done           ; jump if carry not set

    ; read failed
    popa
    call disk_reset

    dec di
    test di, di
    jnz .retry

.fail:
    jmp floppy_error

.done:  
    popa
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret


disk_reset:
    pusha
    mov ah, 0
    stc
    int 13h
    jc floppy_error
    popa
    ret

msg_hello: db "Hello, World!" , ENDL, 0
msg_read_failed: db "Failed to read from disk!" , ENDL, 0
times 510-($-$$) db 0
dw 0AA55h