option casemap:none

EXTERN sin:PROC
EXTERN cos:PROC
EXTERN lround:PROC

.const
pi REAL8 3.1416
one REAL8 1.0
zero REAL8 0.0
two REAL8 2.0
const255 REAL8 255.0
const256 REAL8 256.0
const2_2 REAL8 2.2

kolory BYTE 0, 43, 85, 128, 170, 213, 255

.code

setBlackPixel PROC

    push rbp
    mov rbp, rsp
    sub rsp, 48

    mov [rbp-8], rcx
    mov [rbp-16], edx
    mov [rbp-20], r8d
    mov [rbp-24], r9d

    mov eax, DWORD PTR [rbp+30h]
    mov [rbp-28], eax

    mov eax, DWORD PTR [rbp+50h]
    mov [rbp-32], eax

    mov eax, DWORD PTR [rbp+58h]
    mov [rbp-36], eax


    mov eax, [rbp-24]
    test eax, eax
    js sbp_exit
    cmp eax, [rbp-16]
    jge sbp_exit

    mov eax, [rbp-28]
    cmp eax, [rbp-32]
    jl sbp_exit
    cmp eax, [rbp-36]
    jge sbp_exit
    test eax, eax
    js sbp_exit
    cmp eax, [rbp-20]
    jge sbp_exit

    movsxd rax, DWORD PTR [rbp-28]
    movsxd rdx, DWORD PTR [rbp-16]
    imul rax, rdx
    movsxd rdx, DWORD PTR [rbp-24]
    add rax, rdx
    shl rax, 2

    mov rcx, [rbp-8]
    add rcx, rax
    mov BYTE PTR [rcx], 0
    mov BYTE PTR [rcx+1], 0
    mov BYTE PTR [rcx+2], 255
    mov BYTE PTR [rcx+3], 255

sbp_exit:
    mov rsp, rbp
    pop rbp
    ret

setBlackPixel ENDP


drawRing PROC

    push rbp
    mov rbp, rsp
    sub rsp, 288


    mov [rbp-8], rcx
    mov [rbp-16], edx
    mov [rbp-20], r8d

    movsd xmm0, xmm3
    movsd QWORD PTR [rbp-32], xmm0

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

    ; Diagnostic marker for entry/arguments: green pixel at the supplied center.
    cvttsd2si eax, xmm3
    mov [rbp-168], eax
    cvttsd2si eax, QWORD PTR [rbp-40]
    mov [rbp-172], eax
    mov eax, [rbp-168]
    cmp eax, 0
    jl dr_normal
    cmp eax, [rbp-16]
    jge dr_normal
    mov eax, [rbp-172]
    cmp eax, 0
    jl dr_normal
    cmp eax, [rbp-20]
    jge dr_normal
    movsxd rax, DWORD PTR [rbp-172]
    movsxd rdx, DWORD PTR [rbp-16]
    imul rax, rdx
    movsxd rdx, DWORD PTR [rbp-168]
    add rax, rdx
    shl rax, 2
    mov rcx, [rbp-8]
    add rcx, rax
    mov BYTE PTR [rcx], 0
    mov BYTE PTR [rcx+1], 255
    mov BYTE PTR [rcx+2], 0
    mov BYTE PTR [rcx+3], 255


    movsd xmm0, QWORD PTR [rbp-48]
    movsd xmm1, QWORD PTR [zero]
    addsd xmm1, QWORD PTR [one]
    mulsd xmm1, QWORD PTR [zero]
    mov rax, 3FE0000000000000h
    movq xmm1, rax

    comisd xmm0, xmm1
    jae dr_normal


    movsd xmm0, QWORD PTR [rbp-32]
    call lround
    mov [rbp-68], eax

    movsd xmm0, QWORD PTR [rbp-40]
    call lround
    mov [rbp-72], eax

    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    mov r9d, [rbp-68]

    mov DWORD PTR [rsp+20h], 0
    mov eax, [rbp-72]
    mov DWORD PTR [rsp+28h], eax


    jmp dr_single

dr_normal:


    movsd xmm0, QWORD PTR [rbp-32]
    movsd QWORD PTR [rbp-208], xmm0

    movsd xmm0, QWORD PTR [rbp-40]
    movsd QWORD PTR [rbp-128], xmm0

    mov DWORD PTR [rbp-76], 1
    mov DWORD PTR [rbp-80], 1


    movsd xmm0, QWORD PTR [rbp-32]
    subsd xmm0, QWORD PTR [rbp-48]

    comisd xmm0, QWORD PTR [zero]
    ja dr_right

    movsd xmm0, QWORD PTR [rbp-32]
    xorpd xmm1, xmm1
    subsd xmm1, xmm0

    mov eax, [rbp-76]
    movsd QWORD PTR [rbp-208+rax*8], xmm1
    inc DWORD PTR [rbp-76]

dr_right:


    cvtsi2sd xmm1, DWORD PTR [rbp-16]
    subsd xmm1, QWORD PTR [one]

    movsd xmm0, QWORD PTR [rbp-32]
    addsd xmm0, QWORD PTR [rbp-48]

    comisd xmm0, xmm1
    jb dr_top

    mulsd xmm1, QWORD PTR [two]
    subsd xmm1, QWORD PTR [rbp-32]

    mov eax, [rbp-76]
    movsd QWORD PTR [rbp-208+rax*8], xmm1
    inc DWORD PTR [rbp-76]

dr_top:


    movsd xmm0, QWORD PTR [rbp-40]
    subsd xmm0, QWORD PTR [rbp-48]

    comisd xmm0, QWORD PTR [zero]
    ja dr_bottom

    movsd xmm1, QWORD PTR [rbp-40]
    xorpd xmm0, xmm0
    subsd xmm0, xmm1

    mov eax, [rbp-80]
    movsd QWORD PTR [rbp-128+rax*8], xmm0
    inc DWORD PTR [rbp-80]

dr_bottom:


    cvtsi2sd xmm1, DWORD PTR [rbp-20]
    subsd xmm1, QWORD PTR [one]

    movsd xmm0, QWORD PTR [rbp-40]
    addsd xmm0, QWORD PTR [rbp-48]

    comisd xmm0, xmm1
    jb dr_prepare

    mulsd xmm1, QWORD PTR [two]
    subsd xmm1, QWORD PTR [rbp-40]

    mov eax, [rbp-80]
    movsd QWORD PTR [rbp-128+rax*8], xmm1
    inc DWORD PTR [rbp-80]

dr_prepare:


    movsd xmm0, QWORD PTR [one]
    divsd xmm0, QWORD PTR [rbp-48]
    movsd QWORD PTR [rbp-88], xmm0

    mov DWORD PTR [rbp-84], 0

dr_copy_y:

    mov eax, [rbp-84]
    cmp eax, [rbp-80]
    jge dr_exit

    movsd xmm0, QWORD PTR [rbp-128+rax*8]
    movsd QWORD PTR [rbp-136], xmm0

    mov DWORD PTR [rbp-92], 0

dr_copy_x:

    mov eax, [rbp-92]
    cmp eax, [rbp-76]
    jge dr_next_y

    movsd xmm0, QWORD PTR [rbp-208+rax*8]
    movsd QWORD PTR [rbp-144], xmm0


    xorpd xmm0, xmm0
    movsd QWORD PTR [rbp-152], xmm0

dr_angle:

    movsd xmm0, QWORD PTR [rbp-152]
    mov rax, 401921CAC083126Fh ; 2*pi = 6.2832
    movq xmm1, rax

    comisd xmm0, xmm1
    jae dr_next_x

    movsd xmm0, QWORD PTR [rbp-152]
    call cos

    mulsd xmm0, QWORD PTR [rbp-48]
    addsd xmm0, QWORD PTR [rbp-144]

    call lround
    mov [rbp-160], eax


    movsd xmm0, QWORD PTR [rbp-152]
    call sin

    mulsd xmm0, QWORD PTR [rbp-48]
    addsd xmm0, QWORD PTR [rbp-136]

    call lround
    mov [rbp-164], eax


    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    mov r9d, [rbp-160]

    mov eax, [rbp-164]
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

    call setBlackPixel


    movsd xmm0, QWORD PTR [rbp-152]
    addsd xmm0, QWORD PTR [rbp-88]
    movsd QWORD PTR [rbp-152], xmm0

    jmp dr_angle

dr_next_x:

    inc DWORD PTR [rbp-92]
    jmp dr_copy_x

dr_next_y:

    inc DWORD PTR [rbp-84]
    jmp dr_copy_y

dr_single:


    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    mov r9d, [rbp-68]

    mov eax, [rbp-72]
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

    call setBlackPixel

dr_exit:

    mov rsp, rbp
    pop rbp
    ret

drawRing ENDP


drawRings PROC

    push rbp
    mov rbp, rsp

    sub rsp, 160

    mov [rbp-8], rcx
    mov [rbp-16], edx
    mov [rbp-20], r8d
    movsd xmm0, xmm3
    movsd QWORD PTR [rbp-32], xmm0

    movsd xmm0, QWORD PTR [rbp+30h]
    movsd QWORD PTR [rbp-40], xmm0

    movsd xmm0, QWORD PTR [rbp+38h]
    movsd QWORD PTR [rbp-48], xmm0

    movzx eax, BYTE PTR [rbp+40h]
    mov [rbp-56], eax

    mov eax, DWORD PTR [rbp+48h]
    mov [rbp-60], eax

    mov eax, DWORD PTR [rbp+50h]
    mov [rbp-64], eax

    mov eax, DWORD PTR [rbp+58h]
    mov [rbp-68], eax


    movsd xmm0, QWORD PTR [rbp-48]
    mov rax, 3FE0000000000000h
    movq xmm1, rax
    comisd xmm0, xmm1
    jb drr_exit


    mov eax, [rbp-60]
    cdq
    mov ecx, 3
    idiv ecx

    xor edx, edx
    mov ecx, 12
    div ecx

    mov eax, edx


    cmp eax, 6
    jle drr_color

    mov ecx, 12
    sub ecx, eax
    mov eax, ecx

drr_color:

    imul eax, eax, 255
    add eax, 3
    xor edx, edx
    mov ecx, 6
    div ecx
    mov [rbp-72], eax

    movsd xmm0, QWORD PTR [rbp-48]
    divsd xmm0, QWORD PTR [const2_2]
    call lround

    mov ecx, 256
    sub ecx, eax


    test ecx, ecx
    jns drr_alpha_max

    xor ecx, ecx

drr_alpha_max:

    cmp ecx, 255
    jle drr_alpha_done

    mov ecx, 255

drr_alpha_done:

    mov [rbp-56], ecx

    test ecx, ecx
    jle drr_recurse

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

    call drawRing

drr_recurse:


    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    movsd xmm3, QWORD PTR [rbp-32]

    movsd xmm0, QWORD PTR [rbp-40]
    movsd QWORD PTR [rsp+20h], xmm0

    movsd xmm0, QWORD PTR [rbp-48]
    subsd xmm0, QWORD PTR [one]
    movsd QWORD PTR [rsp+28h], xmm0

    mov eax, [rbp-56]
    mov BYTE PTR [rsp+30h], al

    mov eax, [rbp-60]
    inc eax
    mov DWORD PTR [rsp+38h], eax

    mov eax, [rbp-64]
    mov DWORD PTR [rsp+40h], eax

    mov eax, [rbp-68]
    mov DWORD PTR [rsp+48h], eax

    call drawRings

drr_exit:

    mov rsp, rbp
    pop rbp
    ret

drawRings ENDP


generateWaveAsm PROC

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
    je gw_error

    cmp DWORD PTR [rbp-16], 0
    jle gw_error

    cmp DWORD PTR [rbp-20], 0
    jle gw_error

    cmp DWORD PTR [rbp-24], 0
    jl gw_error


    movsd xmm0, QWORD PTR [rbp-32]
    comisd xmm0, QWORD PTR [zero]
    jbe gw_error


    movsd xmm0, QWORD PTR [rbp-40]
    comisd xmm0, QWORD PTR [zero]
    jbe gw_error


    movsd xmm0, QWORD PTR [rbp-48]
    comisd xmm0, QWORD PTR [zero]
    jbe gw_error


    movsd xmm0, QWORD PTR [rbp-56]
    comisd xmm0, QWORD PTR [zero]
    jbe gw_error

    ; Test 1: call the pixel writer directly at (10, 10).
    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    mov r9d, 10
    mov DWORD PTR [rsp+20h], 10
    mov BYTE PTR [rsp+28h], 255
    movsd xmm0, QWORD PTR [zero]
    movsd QWORD PTR [rsp+30h], xmm0
    mov BYTE PTR [rsp+38h], 0
    mov eax, [rbp-76]
    mov DWORD PTR [rsp+40h], eax
    mov eax, [rbp-80]
    mov DWORD PTR [rsp+48h], eax
    call setBlackPixel

    mov eax, [rbp-20]
    shr eax, 1
    cmp eax, [rbp-76]
    jl gw_no_marker
    cmp eax, [rbp-80]
    jge gw_no_marker

    movsxd rax, DWORD PTR [rbp-20]
    shr rax, 1
    movsxd rcx, DWORD PTR [rbp-16]
    imul rax, rcx
    movsxd rcx, DWORD PTR [rbp-16]
    shr rcx, 1
    add rax, rcx
    shl rax, 2
    mov rcx, [rbp-8]
    add rcx, rax
    mov BYTE PTR [rcx], 0
    mov BYTE PTR [rcx+1], 0
    mov BYTE PTR [rcx+2], 255
    mov BYTE PTR [rcx+3], 255

gw_no_marker:

    ; Diagnostic marker for the center arguments received from C++ (blue).
    cvttsd2si ecx, QWORD PTR [rbp-64]
    cvttsd2si eax, QWORD PTR [rbp-72]
    cmp ecx, 0
    jl gw_no_center_marker
    cmp ecx, [rbp-16]
    jge gw_no_center_marker
    cmp eax, [rbp-76]
    jl gw_no_center_marker
    cmp eax, [rbp-80]
    jge gw_no_center_marker
    cmp eax, [rbp-20]
    jge gw_no_center_marker
    movsxd rax, eax
    movsxd rdx, DWORD PTR [rbp-16]
    imul rax, rdx
    movsxd rdx, ecx
    add rax, rdx
    shl rax, 2
    mov rcx, [rbp-8]
    add rcx, rax
    mov BYTE PTR [rcx], 255
    mov BYTE PTR [rcx+1], 0
    mov BYTE PTR [rcx+2], 0
    mov BYTE PTR [rcx+3], 255

gw_no_center_marker:


    ; Test 2: from frame 1 onward, draw only one fixed ring.
    ; This isolates drawRing from recursive drawRings.
    cmp DWORD PTR [rbp-24], 1
    jl gw_done

    ; Yellow pixel means the frame gate was reached before call drawRing.
    movsxd rax, DWORD PTR [rbp-16]
    imul rax, 10
    add rax, 40
    shl rax, 2
    mov rcx, [rbp-8]
    add rcx, rax
    mov BYTE PTR [rcx], 0
    mov BYTE PTR [rcx+1], 255
    mov BYTE PTR [rcx+2], 255
    mov BYTE PTR [rcx+3], 255

    mov rcx, [rbp-8]
    mov edx, [rbp-16]
    mov r8d, [rbp-20]
    movsd xmm3, QWORD PTR [rbp-64]
    movsd xmm0, QWORD PTR [rbp-72]
    movsd QWORD PTR [rsp+20h], xmm0
    mov eax, 30
    cvtsi2sd xmm0, eax
    movsd QWORD PTR [rsp+28h], xmm0
    mov BYTE PTR [rsp+30h], 255
    mov BYTE PTR [rsp+38h], 0
    mov eax, [rbp-76]
    mov DWORD PTR [rsp+40h], eax
    mov eax, [rbp-80]
    mov DWORD PTR [rsp+48h], eax
    call drawRing

gw_done:

    xor eax, eax
    jmp gw_exit

gw_error:

    mov eax, 1

gw_exit:

    mov rsp, rbp
    pop rbp
    ret

generateWaveAsm ENDP

END
