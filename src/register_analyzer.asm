; Register and Memory Operations Analyzer | NASM x86-64
default rel
global main

section .data
    value_a   dq 100
    value_b   dq 250
    value_c   dq 500
    byte_data db 0x3A
    word_data dw 0x1234
    numbers   dq 10, 20, 30, 40, 50
    bit_a     db 0x3C
    bit_b     db 0x0F

section .bss
    direct_first   resq 1
    indirect_first resq 1
    indexed_third  resq 1
    indexed_fourth resq 1
    second_item    resq 1
    third_item     resq 1
    fifth_item     resq 1
    zero_result    resq 1
    borrow_result  resw 1
    overflow_byte  resb 1
    and_result     resb 1
    or_result      resb 1
    xor_result     resb 1
    not_result     resb 1

section .text
main:
    push rbx                    ; Preserve the caller's RBX.
    mov rax, [value_a]
    mov rbx, [value_b]
    mov rcx, [value_c]
    xor edx, edx
    mov al, [byte_data]         ; A1: inspect 100, 250 and 500 before AL changes.
    mov dx, [word_data]

    mov rax, 0x123456789ABCDEF0 ; A2: inspect all four register families.
    mov al, 0x55                ; R0: original RAX
    mov ax, 0x1122              ; R1: after AL
    mov eax, 0xAABBCCDD         ; R2: after AX
    mov rax, rbx                ; R3: after EAX
    mov rcx, 100
    mov rdx, 0x1234

    mov rax, [numbers]          ; M0: inspect register and immediate moves.
    mov [direct_first], rax
    lea rbx, [numbers]          ; Load the address of the array.
    mov rax, [rbx]
    mov [indirect_first], rax
    mov rcx, 2
    mov rax, [rbx + rcx*8]
    mov [indexed_third], rax
    inc rcx
    mov rax, [rbx + rcx*8]
    mov [indexed_fourth], rax
    mov rax, [rbx + 8]
    mov [second_item], rax
    mov rcx, 1
    mov rax, [rbx + rcx*8 + 8]
    mov [third_item], rax
    mov rax, [rbx + rcx*8 + 24]
    mov [fifth_item], rax

    mov rax, 25                 ; M1: inspect seven saved array reads.
    sub rax, 25
    mov [zero_result], rax      ; F1: inspect ZF
    mov ax, 3
    sub ax, 5
    mov [borrow_result], ax     ; F2: inspect CF and SF
    mov al, 127
    add al, 1
    mov [overflow_byte], al     ; F3: inspect OF and SF

    mov al, [bit_a]
    and al, [bit_b]
    mov [and_result], al        ; B1: AND
    mov al, [bit_a]
    or al, [bit_b]
    mov [or_result], al         ; B2: OR
    mov al, [bit_a]
    xor al, [bit_b]
    mov [xor_result], al        ; B3: XOR
    mov al, [bit_a]
    not al                      ; B4: compare flags before and after NOT.
    mov [not_result], al        ; B5: NOT
    pop rbx                     ; END: inspect all four bytes in memory.
    xor eax, eax
    ret
