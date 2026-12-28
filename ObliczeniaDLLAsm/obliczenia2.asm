option casemap:none

EXTERN sin:PROC
EXTERN cos:PROC
EXTERN lround:PROC

.const
w2_zero REAL8 0.0
w2_one REAL8 1.0
w2_two REAL8 2.0
w2_255 REAL8 255.0
w2_2_2 REAL8 2.2
w2_two_pi REAL8 6.2832

.code

; void w2_set_pixel(unsigned char* image, int width, int height,
;     int x, int y, unsigned char alpha, double radius,
;     unsigned char color, int threadStart, int threadEnd)
w2_set_pixel PROC
    push rbp
    mov rbp, rsp
    sub rsp, 192

    mov [rbp-8], rcx
    mov [rbp-16], edx
    mov [rbp-20], r8d
    mov [rbp-24], r9d
    mov eax, DWORD PTR [rbp+30h]
    mov [rbp-28], eax
    movzx eax, BYTE PTR [rbp+38h]
    mov [rbp-32], eax
    movsd xmm0, QWORD PTR [rbp+40h]
    movsd QWORD PTR [rbp-40], xmm0
    movzx eax, BYTE PTR [rbp+48h]
    mov [rbp-48], eax
    mov eax, DWORD PTR [rbp+50h]
    mov [rbp-52], eax
    mov eax, DWORD PTR [rbp+58h]
    mov [rbp-56], eax

    mov eax, [rbp-24]
    test eax, eax
    js w2sp_exit
    cmp eax, [rbp-16]
    jge w2sp_exit
    mov eax, [rbp-28]
    cmp eax, [rbp-52]
    jl w2sp_exit
    cmp eax, [rbp-56]
    jge w2sp_exit
    test eax, eax
    js w2sp_exit
    cmp eax, [rbp-20]
    jge w2sp_exit
    cmp DWORD PTR [rbp-32], 0
    je w2sp_exit

    movsxd rax, DWORD PTR [rbp-28]
    movsxd rdx, DWORD PTR [rbp-16]
    imul rax, rdx
    movsxd rdx, DWORD PTR [rbp-24]
    add rax, rdx
    shl rax, 2
    mov rcx, [rbp-8]
    add rcx, rax
    mov [rbp-64], rcx

    cvtsi2sd xmm0, DWORD PTR [rbp-32]
    divsd xmm0, QWORD PTR [w2_255]
    movsd QWORD PTR [rbp-72], xmm0

    movzx eax, BYTE PTR [rcx+3]
    cvtsi2sd xmm1, eax
    divsd xmm1, QWORD PTR [w2_255]
    movsd QWORD PTR [rbp-80], xmm1

    movsd xmm0, QWORD PTR [w2_one]
    subsd xmm0, QWORD PTR [rbp-72]
    mulsd xmm0, QWORD PTR [rbp-80]
    addsd xmm0, QWORD PTR [rbp-72]
    movsd QWORD PTR [rbp-88], xmm0
    comisd xmm0, QWORD PTR [w2_zero]
    jbe w2sp_exit

    cvtsi2sd xmm0, DWORD PTR [rbp-48]
    divsd xmm0, QWORD PTR [w2_255]
    movsd QWORD PTR [rbp-96], xmm0
    mov DWORD PTR [rbp-104], 0

w2sp_channel:
    cmp DWORD PTR [rbp-104], 3
    jge w2sp_alpha
    mov eax, [rbp-104]
    cmp eax, 0
    jne w2sp_channel_1
    mov DWORD PTR [rbp-108], 50
    mov DWORD PTR [rbp-112], 250
    jmp w2sp_interpolate

w2sp_channel_1:
    cmp eax, 1
    jne w2sp_channel_2
    mov DWORD PTR [rbp-108], 50
    mov DWORD PTR [rbp-112], 206
    jmp w2sp_interpolate

w2sp_channel_2:
    mov DWORD PTR [rbp-108], 255
    mov DWORD PTR [rbp-112], 80

w2sp_interpolate:
    cvtsi2sd xmm0, DWORD PTR [rbp-108]
    movsd xmm1, QWORD PTR [w2_one]
    subsd xmm1, QWORD PTR [rbp-96]
    mulsd xmm0, xmm1
    cvtsi2sd xmm1, DWORD PTR [rbp-112]
    mulsd xmm1, QWORD PTR [rbp-96]
    addsd xmm0, xmm1
    movsd QWORD PTR [rbp-120], xmm0

    movsd xmm0, QWORD PTR [rbp-120]
    mulsd xmm0, QWORD PTR [rbp-72]
    mov rcx, [rbp-64]
    mov eax, [rbp-104]
    movzx edx, BYTE PTR [rcx+rax]
    cvtsi2sd xmm1, edx
    mulsd xmm1, QWORD PTR [rbp-80]
    movsd xmm2, QWORD PTR [w2_one]
    subsd xmm2, QWORD PTR [rbp-72]
    mulsd xmm1, xmm2
    addsd xmm0, xmm1
    divsd xmm0, QWORD PTR [rbp-88]
    call lround
    mov rcx, [rbp-64]
    mov edx, [rbp-104]
    mov BYTE PTR [rcx+rdx], al
    inc DWORD PTR [rbp-104]
    jmp w2sp_channel

w2sp_alpha:
    movsd xmm0, QWORD PTR [rbp-88]
    mulsd xmm0, QWORD PTR [w2_255]
    call lround
    mov rcx, [rbp-64]
    mov BYTE PTR [rcx+3], al

w2sp_exit:
    mov rsp, rbp
    pop rbp
    ret
w2_set_pixel ENDP

; void w2_draw_ring(unsigned char* image, int width, int height,
;     double centerX, double centerY, double radius,
;     unsigned char alpha, unsigned char color,
;     int threadStart, int threadEnd)
w2_draw_ring PROC
    push rbp
    mov rbp, rsp
    sub rsp, 320

    mov [rbp-8], rcx
    mov [rbp-16], edx
    mov [rbp-20], r8d
    movsd QWORD PTR [rbp-32], xmm3
    movsd xmm0, QWORD PTR [rbp+30h]
    movsd QWORD PTR [rbp-40], xmm0
    movsd xmm0, QWORD PTR [rbp+38h]
    movsd QWORD PTR [rbp-48], xmm0
    movzx eax, BYTE PTR [rbp+40h]
    mov [rbp-52], eax
    movzx eax, BYTE PTR [rbp+48h]
    mov [rbp-56], eax
    mov eax, DWORD PTR [rbp+50h]
    mov [rbp-60], eax
    mov eax, DWORD PTR [rbp+58h]
    mov [rbp-64], eax

    movsd xmm0, QWORD PTR [rbp-48]
    mov rax, 3FE0000000000000h
    movq xmm1, rax
    comisd xmm0, xmm1
    jae w2dr_normal

    movsd xmm0, QWORD PTR [rbp-32]
    call lround
    mov [rbp-116], eax
    movsd xmm0, QWORD PTR [rbp-40]
    call lround
    mov [rbp-120], eax
    jmp w2dr_single

w2dr_normal:
    movsd xmm0, QWORD PTR [rbp-32]
    movsd QWORD PTR [rbp-232], xmm0
    movsd xmm0, QWORD PTR [rbp-40]
    movsd QWORD PTR [rbp-208], xmm0
    mov DWORD PTR [rbp-68], 1
    mov DWORD PTR [rbp-72], 1

    movsd xmm0, QWORD PTR [rbp-32]
    subsd xmm0, QWORD PTR [rbp-48]
    comisd xmm0, QWORD PTR [w2_zero]
    ja w2dr_right
    movsd xmm0, QWORD PTR [rbp-32]
    xorpd xmm1, xmm1
    subsd xmm1, xmm0
    mov eax, [rbp-68]
    movsd QWORD PTR [rbp-232+rax*8], xmm1
    inc DWORD PTR [rbp-68]

w2dr_right:
    cvtsi2sd xmm1, DWORD PTR [rbp-16]
    subsd xmm1, QWORD PTR [w2_one]
    movsd xmm0, QWORD PTR [rbp-32]
    addsd xmm0, QWORD PTR [rbp-48]
    comisd xmm0, xmm1
    jb w2dr_top
    mulsd xmm1, QWORD PTR [w2_two]
    subsd xmm1, QWORD PTR [rbp-32]
    mov eax, [rbp-68]
    movsd QWORD PTR [rbp-232+rax*8], xmm1
    inc DWORD PTR [rbp-68]

w2dr_top:
    movsd xmm0, QWORD PTR [rbp-40]
    subsd xmm0, QWORD PTR [rbp-48]
    comisd xmm0, QWORD PTR [w2_zero]
    ja w2dr_bottom
    movsd xmm1, QWORD PTR [rbp-40]
    xorpd xmm0, xmm0
    subsd xmm0, xmm1
    mov eax, [rbp-72]
    movsd QWORD PTR [rbp-208+rax*8], xmm0
    inc DWORD PTR [rbp-72]

w2dr_bottom:
    cvtsi2sd xmm1, DWORD PTR [rbp-20]
    subsd xmm1, QWORD PTR [w2_one]
    movsd xmm0, QWORD PTR [rbp-40]
    addsd xmm0, QWORD PTR [rbp-48]
    comisd xmm0, xmm1
    jb w2dr_prepare
    mulsd xmm1, QWORD PTR [w2_two]
    subsd xmm1, QWORD PTR [rbp-40]
    mov eax, [rbp-72]
    movsd QWORD PTR [rbp-208+rax*8], xmm1
    inc DWORD PTR [rbp-72]

w2dr_prepare:
    movsd xmm0, QWORD PTR [w2_one]
    divsd xmm0, QWORD PTR [rbp-48]
    movsd QWORD PTR [rbp-88], xmm0
    mov DWORD PTR [rbp-76], 0

w2dr_copy_y:
    mov eax, [rbp-76]
    cmp eax, [rbp-72]
    jge w2dr_exit
    movsd xmm0, QWORD PTR [rbp-208+rax*8]
    movsd QWORD PTR [rbp-112], xmm0
    mov DWORD PTR [rbp-80], 0

w2dr_copy_x:
    mov eax, [rbp-80]
    cmp eax, [rbp-68]
    jge w2dr_next_y
    movsd xmm0, QWORD PTR [rbp-232+rax*8]
    movsd QWORD PTR [rbp-104], xmm0
    xorpd xmm0, xmm0
    movsd QWORD PTR [rbp-96], xmm0

w2dr_angle:
    movsd xmm0, QWORD PTR [rbp-96]
    comisd xmm0, QWORD PTR [w2_two_pi]
    jae w2dr_next_x
    movsd xmm0, QWORD PTR [rbp-96]
    call cos
    mulsd xmm0, QWORD PTR [rbp-48]
    addsd xmm0, QWORD PTR [rbp-104]
    call lround
    mov [rbp-116], eax
    movsd xmm0, QWORD PTR [rbp-96]
    call sin
    mulsd xmm0, QWORD PTR [rbp-48]
    addsd xmm0, QWORD PTR [rbp-112]
    call lround
    mov [rbp-120], eax

    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    mov r9d, [rbp-116]
    mov eax, [rbp-120]
    mov DWORD PTR [rsp+20h], eax
    mov eax, [rbp-52]
    mov BYTE PTR [rsp+28h], al
    movsd xmm0, QWORD PTR [rbp-48]
    movsd QWORD PTR [rsp+30h], xmm0
    mov eax, [rbp-56]
    mov BYTE PTR [rsp+38h], al
    mov eax, [rbp-60]
    mov DWORD PTR [rsp+40h], eax
    mov eax, [rbp-64]
    mov DWORD PTR [rsp+48h], eax
    call w2_set_pixel

    movsd xmm0, QWORD PTR [rbp-96]
    addsd xmm0, QWORD PTR [rbp-88]
    movsd QWORD PTR [rbp-96], xmm0
    jmp w2dr_angle

w2dr_next_x:
    inc DWORD PTR [rbp-80]
    jmp w2dr_copy_x
w2dr_next_y:
    inc DWORD PTR [rbp-76]
    jmp w2dr_copy_y

w2dr_single:
    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    mov r9d, [rbp-116]
    mov eax, [rbp-120]
    mov DWORD PTR [rsp+20h], eax
    mov eax, [rbp-52]
    mov BYTE PTR [rsp+28h], al
    movsd xmm0, QWORD PTR [rbp-48]
    movsd QWORD PTR [rsp+30h], xmm0
    mov eax, [rbp-56]
    mov BYTE PTR [rsp+38h], al
    mov eax, [rbp-60]
    mov DWORD PTR [rsp+40h], eax
    mov eax, [rbp-64]
    mov DWORD PTR [rsp+48h], eax
    call w2_set_pixel

w2dr_exit:
    mov rsp, rbp
    pop rbp
    ret
w2_draw_ring ENDP

; Iterative equivalent of the recursive drawRings in obliczenia.c.
w2_draw_rings PROC
    push rbp
    mov rbp, rsp
    sub rsp, 192

    mov [rbp-8], rcx
    mov [rbp-16], edx
    mov [rbp-20], r8d
    movsd QWORD PTR [rbp-32], xmm3
    movsd xmm0, QWORD PTR [rbp+30h]
    movsd QWORD PTR [rbp-40], xmm0
    movsd xmm0, QWORD PTR [rbp+38h]
    movsd QWORD PTR [rbp-48], xmm0
    mov eax, DWORD PTR [rbp+48h]
    mov [rbp-60], eax
    mov eax, DWORD PTR [rbp+50h]
    mov [rbp-64], eax
    mov eax, DWORD PTR [rbp+58h]
    mov [rbp-68], eax

w2drr_loop:
    movsd xmm0, QWORD PTR [rbp-48]
    mov rax, 3FE0000000000000h
    movq xmm1, rax
    comisd xmm0, xmm1
    jb w2drr_exit

    mov eax, [rbp-60]
    cdq
    mov ecx, 3
    idiv ecx
    xor edx, edx
    mov ecx, 12
    div ecx
    mov eax, edx
    cmp eax, 6
    jle w2drr_color
    mov ecx, 12
    sub ecx, eax
    mov eax, ecx

w2drr_color:
    imul eax, eax, 255
    add eax, 3
    xor edx, edx
    mov ecx, 6
    div ecx
    mov [rbp-72], eax

    movsd xmm0, QWORD PTR [rbp-48]
    divsd xmm0, QWORD PTR [w2_2_2]
    call lround
    mov ecx, 256
    sub ecx, eax
    test ecx, ecx
    jns w2drr_alpha_max
    xor ecx, ecx
w2drr_alpha_max:
    cmp ecx, 255
    jle w2drr_alpha_done
    mov ecx, 255
w2drr_alpha_done:
    mov [rbp-56], ecx

    test ecx, ecx
    jle w2drr_next
    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    movsd xmm3, QWORD PTR [rbp-32]
    movsd xmm0, QWORD PTR [rbp-40]
    movsd QWORD PTR [rsp+20h], xmm0
    movsd xmm0, QWORD PTR [rbp-48]
    movsd QWORD PTR [rsp+28h], xmm0
    mov eax, [rbp-56]
    mov BYTE PTR [rsp+30h], al
    mov eax, [rbp-72]
    mov BYTE PTR [rsp+38h], al
    mov eax, [rbp-64]
    mov DWORD PTR [rsp+40h], eax
    mov eax, [rbp-68]
    mov DWORD PTR [rsp+48h], eax
    call w2_draw_ring

w2drr_next:
    movsd xmm0, QWORD PTR [rbp-48]
    subsd xmm0, QWORD PTR [w2_one]
    movsd QWORD PTR [rbp-48], xmm0
    inc DWORD PTR [rbp-60]
    jmp w2drr_loop

w2drr_exit:
    mov rsp, rbp
    pop rbp
    ret
w2_draw_rings ENDP

; void applyWavePixelOpsAsm2(image, width, height, ops, count)
; WavePixelOp layout: int x, int y, byte alpha, byte color, ushort reserved.
applyWavePixelOpsAsm2 PROC
    push rbp
    mov rbp, rsp
    ; Reserve enough space for w2_set_pixel's six stack arguments without
    ; overlapping this procedure's saved locals.
    sub rsp, 160

    mov [rbp-8], rcx
    mov [rbp-16], edx
    mov [rbp-20], r8d
    mov [rbp-32], r9
    mov eax, DWORD PTR [rbp+30h]
    mov [rbp-36], eax
    mov DWORD PTR [rbp-40], 0

w2apo_loop:
    mov eax, [rbp-40]
    cmp eax, [rbp-36]
    jge w2apo_done

    movsxd rax, DWORD PTR [rbp-40]
    imul rax, 12
    add rax, [rbp-32]
    mov [rbp-48], rax

    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    mov r9d, DWORD PTR [rax]
    mov eax, DWORD PTR [rax+4]
    mov DWORD PTR [rsp+20h], eax
    mov rax, [rbp-48]
    movzx eax, BYTE PTR [rax+8]
    mov BYTE PTR [rsp+28h], al
    movsd xmm0, QWORD PTR [w2_one]
    movsd QWORD PTR [rsp+30h], xmm0
    mov rax, [rbp-48]
    movzx eax, BYTE PTR [rax+9]
    mov BYTE PTR [rsp+38h], al
    mov DWORD PTR [rsp+40h], 0
    mov eax, [rbp-20]
    mov DWORD PTR [rsp+48h], eax
    call w2_set_pixel

    inc DWORD PTR [rbp-40]
    jmp w2apo_loop

w2apo_done:
    mov rsp, rbp
    pop rbp
    ret
applyWavePixelOpsAsm2 ENDP

; int generateRingOpsAsm2(width, height, centerX, centerY, radius,
;     alpha, color, output, capacity, written)
; WavePixelOp layout is 12 bytes: x, y, alpha, color, reserved.
generateRingOpsAsm2 PROC
    push rbp
    mov rbp, rsp
    sub rsp, 256

    mov [rbp-8], ecx
    mov [rbp-12], edx
    movsd QWORD PTR [rbp-24], xmm2
    movsd QWORD PTR [rbp-32], xmm3
    movsd xmm0, QWORD PTR [rbp+30h]
    movsd QWORD PTR [rbp-40], xmm0
    movzx eax, BYTE PTR [rbp+38h]
    mov [rbp-44], eax
    movzx eax, BYTE PTR [rbp+40h]
    mov [rbp-48], eax
    mov rax, QWORD PTR [rbp+48h]
    mov [rbp-56], rax
    mov eax, DWORD PTR [rbp+50h]
    mov [rbp-60], eax
    mov rax, QWORD PTR [rbp+58h]
    mov [rbp-68], rax
    mov DWORD PTR [rbp-72], 0
    mov DWORD PTR [rbp-184], 0

    cmp DWORD PTR [rbp-8], 0
    jle w2gro_error
    cmp DWORD PTR [rbp-12], 0
    jle w2gro_error
    cmp QWORD PTR [rbp-68], 0
    je w2gro_error
    mov rax, [rbp-68]
    mov DWORD PTR [rax], 0
    cmp DWORD PTR [rbp-44], 0
    je w2gro_success
    cmp DWORD PTR [rbp-60], 0
    jl w2gro_error
    cmp QWORD PTR [rbp-56], 0
    je w2gro_error
    movsd xmm0, QWORD PTR [rbp-40]
    comisd xmm0, QWORD PTR [w2_zero]
    jb w2gro_error

    movsd xmm0, QWORD PTR [rbp-40]
    mov rax, 3FE0000000000000h
    movq xmm1, rax
    comisd xmm0, xmm1
    jae w2gro_setup

    movsd xmm0, QWORD PTR [rbp-24]
    call lround
    mov [rbp-156], eax
    movsd xmm0, QWORD PTR [rbp-32]
    call lround
    mov [rbp-160], eax
    mov DWORD PTR [rbp-184], 1
    jmp w2gro_emit

w2gro_setup:
    mov DWORD PTR [rbp-184], 0
    movsd xmm0, QWORD PTR [rbp-24]
    movsd QWORD PTR [rbp-240], xmm0
    movsd xmm0, QWORD PTR [rbp-32]
    movsd QWORD PTR [rbp-216], xmm0
    mov DWORD PTR [rbp-140], 1
    mov DWORD PTR [rbp-144], 1

    movsd xmm0, QWORD PTR [rbp-24]
    subsd xmm0, QWORD PTR [rbp-40]
    comisd xmm0, QWORD PTR [w2_zero]
    ja w2gro_right
    movsd xmm0, QWORD PTR [rbp-24]
    xorpd xmm1, xmm1
    subsd xmm1, xmm0
    movsd QWORD PTR [rbp-232], xmm1
    inc DWORD PTR [rbp-140]

w2gro_right:
    cvtsi2sd xmm1, DWORD PTR [rbp-8]
    subsd xmm1, QWORD PTR [w2_one]
    movsd xmm0, QWORD PTR [rbp-24]
    addsd xmm0, QWORD PTR [rbp-40]
    comisd xmm0, xmm1
    jb w2gro_top
    mulsd xmm1, QWORD PTR [w2_two]
    subsd xmm1, QWORD PTR [rbp-24]
    mov eax, [rbp-140]
    movsd QWORD PTR [rbp-240+rax*8], xmm1
    inc DWORD PTR [rbp-140]

w2gro_top:
    movsd xmm0, QWORD PTR [rbp-32]
    subsd xmm0, QWORD PTR [rbp-40]
    comisd xmm0, QWORD PTR [w2_zero]
    ja w2gro_bottom
    movsd xmm1, QWORD PTR [rbp-32]
    xorpd xmm0, xmm0
    subsd xmm0, xmm1
    movsd QWORD PTR [rbp-208], xmm0
    inc DWORD PTR [rbp-144]

w2gro_bottom:
    cvtsi2sd xmm1, DWORD PTR [rbp-12]
    subsd xmm1, QWORD PTR [w2_one]
    movsd xmm0, QWORD PTR [rbp-32]
    addsd xmm0, QWORD PTR [rbp-40]
    comisd xmm0, xmm1
    jb w2gro_angle_setup
    mulsd xmm1, QWORD PTR [w2_two]
    subsd xmm1, QWORD PTR [rbp-32]
    mov eax, [rbp-144]
    movsd QWORD PTR [rbp-216+rax*8], xmm1
    inc DWORD PTR [rbp-144]

w2gro_angle_setup:
    movsd xmm0, QWORD PTR [w2_one]
    divsd xmm0, QWORD PTR [rbp-40]
    movsd QWORD PTR [rbp-80], xmm0
    mov DWORD PTR [rbp-152], 0

w2gro_copy_y:
    mov eax, [rbp-152]
    cmp eax, [rbp-144]
    jge w2gro_success
    mov DWORD PTR [rbp-148], 0

w2gro_copy_x:
    mov eax, [rbp-148]
    cmp eax, [rbp-140]
    jge w2gro_next_y
    movsd xmm0, QWORD PTR [rbp-216+rax*8]
    movsd QWORD PTR [rbp-176], xmm0
    movsd xmm0, QWORD PTR [w2_zero]
    movsd QWORD PTR [rbp-88], xmm0

w2gro_angle:
    movsd xmm0, QWORD PTR [rbp-88]
    comisd xmm0, QWORD PTR [w2_two_pi]
    jae w2gro_next_x
    movsd xmm0, QWORD PTR [rbp-88]
    call cos
    mulsd xmm0, QWORD PTR [rbp-40]
    mov eax, [rbp-148]
    addsd xmm0, QWORD PTR [rbp-240+rax*8]
    call lround
    mov [rbp-156], eax

    movsd xmm0, QWORD PTR [rbp-88]
    call sin
    mulsd xmm0, QWORD PTR [rbp-40]
    addsd xmm0, QWORD PTR [rbp-176]
    call lround
    mov [rbp-160], eax

w2gro_emit:
    mov eax, [rbp-156]
    test eax, eax
    js w2gro_advance
    cmp eax, [rbp-8]
    jge w2gro_advance
    mov eax, [rbp-160]
    test eax, eax
    js w2gro_advance
    cmp eax, [rbp-12]
    jge w2gro_advance
    mov eax, [rbp-72]
    cmp eax, [rbp-60]
    jge w2gro_error
    movsxd rax, DWORD PTR [rbp-72]
    imul rax, 12
    add rax, [rbp-56]
    mov edx, [rbp-156]
    mov DWORD PTR [rax], edx
    mov edx, [rbp-160]
    mov DWORD PTR [rax+4], edx
    mov edx, [rbp-44]
    mov BYTE PTR [rax+8], dl
    mov edx, [rbp-48]
    mov BYTE PTR [rax+9], dl
    mov WORD PTR [rax+10], 0
    inc DWORD PTR [rbp-72]

w2gro_advance:
    cmp DWORD PTR [rbp-184], 0
    jne w2gro_success
    movsd xmm0, QWORD PTR [rbp-88]
    addsd xmm0, QWORD PTR [rbp-80]
    movsd QWORD PTR [rbp-88], xmm0
    jmp w2gro_angle

w2gro_next_x:
    inc DWORD PTR [rbp-148]
    jmp w2gro_copy_x
w2gro_next_y:
    inc DWORD PTR [rbp-152]
    jmp w2gro_copy_y

w2gro_success:
    mov rax, [rbp-68]
    mov edx, [rbp-72]
    mov DWORD PTR [rax], edx
    xor eax, eax
    jmp w2gro_exit

w2gro_error:
    mov rax, [rbp-68]
    test rax, rax
    jz w2gro_return_error
    mov edx, [rbp-72]
    mov DWORD PTR [rax], edx
w2gro_return_error:
    mov eax, 1
w2gro_exit:
    mov rsp, rbp
    pop rbp
    ret
generateRingOpsAsm2 ENDP

; int generateWaveAsm2(...), same arguments and validation as generateWave.
generateWaveAsm2 PROC
    push rbp
    mov rbp, rsp
    sub rsp, 176

    mov [rbp-8], rcx
    mov [rbp-16], edx
    mov [rbp-20], r8d
    mov [rbp-24], r9d
    movsd xmm0, QWORD PTR [rbp+30h]
    movsd QWORD PTR [rbp-32], xmm0
    movsd xmm0, QWORD PTR [rbp+38h]
    movsd QWORD PTR [rbp-40], xmm0
    movsd xmm0, QWORD PTR [rbp+40h]
    movsd QWORD PTR [rbp-48], xmm0
    movsd xmm0, QWORD PTR [rbp+48h]
    movsd QWORD PTR [rbp-56], xmm0
    movsd xmm0, QWORD PTR [rbp+50h]
    movsd QWORD PTR [rbp-64], xmm0
    movsd xmm0, QWORD PTR [rbp+58h]
    movsd QWORD PTR [rbp-72], xmm0
    mov eax, DWORD PTR [rbp+60h]
    mov [rbp-76], eax
    mov eax, DWORD PTR [rbp+68h]
    mov [rbp-80], eax

    cmp QWORD PTR [rbp-8], 0
    je w2gw_error
    cmp DWORD PTR [rbp-16], 0
    jle w2gw_error
    cmp DWORD PTR [rbp-20], 0
    jle w2gw_error
    cmp DWORD PTR [rbp-24], 0
    jl w2gw_error
    movsd xmm0, QWORD PTR [rbp-32]
    comisd xmm0, QWORD PTR [w2_zero]
    jbe w2gw_error
    movsd xmm0, QWORD PTR [rbp-40]
    comisd xmm0, QWORD PTR [w2_zero]
    jbe w2gw_error
    movsd xmm0, QWORD PTR [rbp-48]
    comisd xmm0, QWORD PTR [w2_zero]
    jbe w2gw_error
    movsd xmm0, QWORD PTR [rbp-56]
    comisd xmm0, QWORD PTR [w2_zero]
    jbe w2gw_error

    cvtsi2sd xmm0, DWORD PTR [rbp-24]
    mulsd xmm0, QWORD PTR [rbp-32]
    mulsd xmm0, QWORD PTR [rbp-56]
    divsd xmm0, QWORD PTR [rbp-40]
    movsd QWORD PTR [rbp-96], xmm0

    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    movsd xmm3, QWORD PTR [rbp-64]
    movsd xmm0, QWORD PTR [rbp-72]
    movsd QWORD PTR [rsp+20h], xmm0
    movsd xmm0, QWORD PTR [rbp-96]
    movsd QWORD PTR [rsp+28h], xmm0
    mov BYTE PTR [rsp+30h], 0
    mov DWORD PTR [rsp+38h], 0
    mov eax, [rbp-76]
    mov DWORD PTR [rsp+40h], eax
    mov eax, [rbp-80]
    mov DWORD PTR [rsp+48h], eax
    call w2_draw_rings

    xor eax, eax
    jmp w2gw_exit

w2gw_error:
    mov eax, 1
w2gw_exit:
    mov rsp, rbp
    pop rbp
    ret
generateWaveAsm2 ENDP

END
