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
w2_base01 REAL8 50.0, 50.0
w2_target01 REAL8 250.0, 206.0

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

    mov rcx, QWORD PTR [rbp-64]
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

    ; Blend the first two color channels together with packed SSE2 doubles.
    ; Keep the same operation order as the scalar channel path below.
    movsd xmm4, QWORD PTR [w2_one]
    subsd xmm4, QWORD PTR [rbp-96]
    unpcklpd xmm4, xmm4
    movsd xmm5, QWORD PTR [rbp-96]
    unpcklpd xmm5, xmm5

    movupd xmm0, XMMWORD PTR [w2_base01]
    mulpd xmm0, xmm4
    movupd xmm1, XMMWORD PTR [w2_target01]
    mulpd xmm1, xmm5
    addpd xmm0, xmm1
    movupd XMMWORD PTR [rbp-128], xmm0

    mov rcx, QWORD PTR [rbp-64]
    movzx eax, BYTE PTR [rcx]
    movzx edx, BYTE PTR [rcx+1]
    cvtsi2sd xmm1, eax
    cvtsi2sd xmm2, edx
    unpcklpd xmm1, xmm2
    movsd xmm2, QWORD PTR [rbp-80]
    unpcklpd xmm2, xmm2
    movsd xmm3, QWORD PTR [w2_one]
    subsd xmm3, QWORD PTR [rbp-72]
    unpcklpd xmm3, xmm3
    mulpd xmm1, xmm2
    mulpd xmm1, xmm3

    movupd xmm0, XMMWORD PTR [rbp-128]
    movsd xmm2, QWORD PTR [rbp-72]
    unpcklpd xmm2, xmm2
    mulpd xmm0, xmm2
    addpd xmm0, xmm1
    movsd xmm2, QWORD PTR [rbp-88]
    unpcklpd xmm2, xmm2
    divpd xmm0, xmm2
    movupd XMMWORD PTR [rbp-128], xmm0

    movupd xmm0, XMMWORD PTR [rbp-128]
    call lround
    mov rcx, QWORD PTR [rbp-64]
    mov BYTE PTR [rcx], al
    movupd xmm0, XMMWORD PTR [rbp-128]
    movhlps xmm0, xmm0
    call lround
    mov rcx, QWORD PTR [rbp-64]
    mov BYTE PTR [rcx+1], al

    mov DWORD PTR [rbp-104], 2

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

; Iterative ring renderer corresponding to generateWave2 in obliczenia2.c.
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

; int generateWaveAsm2(...), same pixel-state interface as generateWave2.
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
