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

; ============================================================
; setBlackPixel
;
; void setBlackPixel(
;   unsigned char* image, int width, int height,
;   int x, int y, unsigned char alpha,
;   double radius, unsigned char kolor,
;   int threadStart, int threadEnd
; )
; ============================================================

setBlackPixel PROC

    push rbp
    mov rbp, rsp
    ; 32 bajty shadow space dla wywolan lround, oddzielone od zmiennych lokalnych.
    sub rsp, 160

    mov [rbp-8], rcx
    mov [rbp-16], edx
    mov [rbp-20], r8d
    mov [rbp-24], r9d

    mov eax, DWORD PTR [rbp+30h]
    mov [rbp-28], eax

    movzx eax, BYTE PTR [rbp+38h]
    mov [rbp-32], eax

    movsd xmm0, QWORD PTR [rbp+40h]
    movsd QWORD PTR [rbp-48], xmm0

    movzx eax, BYTE PTR [rbp+48h]
    mov [rbp-52], eax

    mov eax, DWORD PTR [rbp+50h]
    mov [rbp-56], eax

    mov eax, DWORD PTR [rbp+58h]
    mov [rbp-60], eax

    ; Sprawdzenie granic obrazu

    mov eax, [rbp-24]
    test eax, eax
    js sbp_exit

    cmp eax, [rbp-16]
    jge sbp_exit

    mov eax, [rbp-28]
    cmp eax, [rbp-56]
    jl sbp_exit

    cmp eax, [rbp-60]
    jge sbp_exit

    test eax, eax
    js sbp_exit

    cmp eax, [rbp-20]
    jge sbp_exit

    cmp DWORD PTR [rbp-32], 0
    je sbp_exit

    ; Obliczenie indeksu piksela:
    ; ((y * width) + x) * 4

    movsxd rax, DWORD PTR [rbp-28]
    movsxd rdx, DWORD PTR [rbp-16]
    imul rax, rdx
    movsxd rdx, DWORD PTR [rbp-24]
    add rax, rdx
    shl rax, 2

    mov rcx, [rbp-8]
    add rcx, rax
    mov [rbp-64], rcx

    ; srcA = alpha / 255.0

    cvtsi2sd xmm0, DWORD PTR [rbp-32]
    divsd xmm0, QWORD PTR [const255]
    movsd QWORD PTR [rbp-72], xmm0

    ; dstA = image[index + 3] / 255.0

    movzx eax, BYTE PTR [rcx+3]
    cvtsi2sd xmm1, eax
    divsd xmm1, QWORD PTR [const255]
    movsd QWORD PTR [rbp-80], xmm1

    ; outA = srcA + dstA * (1 - srcA)

    movsd xmm0, QWORD PTR [one]
    subsd xmm0, QWORD PTR [rbp-72]

    mulsd xmm0, QWORD PTR [rbp-80]
    addsd xmm0, QWORD PTR [rbp-72]

    movsd QWORD PTR [rbp-88], xmm0

    ; if (outA <= 0) return

    comisd xmm0, QWORD PTR [zero]
    jbe sbp_exit

    ; t = kolor / 255.0

    cvtsi2sd xmm0, DWORD PTR [rbp-52]
    divsd xmm0, QWORD PTR [const255]
    movsd QWORD PTR [rbp-96], xmm0

    ; P�tla kana��w B, G, R

    mov DWORD PTR [rbp-104], 0

sbp_channel_loop:

    cmp DWORD PTR [rbp-104], 3
    jge sbp_alpha

    ; kolorKanalu =
    ; (1-t) * czerwony[c] + t * jasnoniebieski[c]

    mov eax, [rbp-104]

    cmp eax, 0
    jne sbp_channel_one

    mov DWORD PTR [rbp-108], 50
    mov DWORD PTR [rbp-112], 250
    jmp sbp_interpolate

sbp_channel_one:

    cmp eax, 1
    jne sbp_channel_two

    mov DWORD PTR [rbp-108], 50
    mov DWORD PTR [rbp-112], 206
    jmp sbp_interpolate

sbp_channel_two:

    mov DWORD PTR [rbp-108], 255
    mov DWORD PTR [rbp-112], 80

sbp_interpolate:

    cvtsi2sd xmm0, DWORD PTR [rbp-108]
    movsd xmm1, QWORD PTR [one]
    subsd xmm1, QWORD PTR [rbp-96]
    mulsd xmm0, xmm1

    cvtsi2sd xmm1, DWORD PTR [rbp-112]
    mulsd xmm1, QWORD PTR [rbp-96]

    addsd xmm0, xmm1
    movsd QWORD PTR [rbp-120], xmm0

    ; wynik =
    ; (kolorKanalu * srcA +
    ; dst * dstA * (1-srcA)) / outA

    movsd xmm0, QWORD PTR [rbp-120]
    mulsd xmm0, QWORD PTR [rbp-72]

    mov rcx, [rbp-64]
    mov eax, [rbp-104]

    movzx edx, BYTE PTR [rcx+rax]
    cvtsi2sd xmm1, edx

    mulsd xmm1, QWORD PTR [rbp-80]

    movsd xmm2, QWORD PTR [one]
    subsd xmm2, QWORD PTR [rbp-72]

    mulsd xmm1, xmm2
    addsd xmm0, xmm1

    divsd xmm0, QWORD PTR [rbp-88]

    call lround

    mov rcx, [rbp-64]
    mov edx, [rbp-104]

    mov BYTE PTR [rcx+rdx], al

    inc DWORD PTR [rbp-104]
    jmp sbp_channel_loop

sbp_alpha:

    ; image[index + 3] = lround(outA * 255)

    movsd xmm0, QWORD PTR [rbp-88]
    mulsd xmm0, QWORD PTR [const255]

    call lround

    mov rcx, [rbp-64]
    mov BYTE PTR [rcx+3], al

sbp_exit:

    mov rsp, rbp
    pop rbp
    ret

setBlackPixel ENDP


; ============================================================
; drawRing
; ============================================================

drawRing PROC

    push rbp
    mov rbp, rsp
    ; 80 bajtow obszaru argumentow wyjsciowych dla setBlackPixel.
    sub rsp, 288

    ; Zachowanie argument�w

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

    ; radius < 0.5

    movsd xmm0, QWORD PTR [rbp-48]
    movsd xmm1, QWORD PTR [zero]
    addsd xmm1, QWORD PTR [one]
    mulsd xmm1, QWORD PTR [zero]
    mov rax, 3FE0000000000000h
    movq xmm1, rax

    comisd xmm0, xmm1
    jae dr_normal

    ; Rysowanie pojedynczego piksela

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

    ; setBlackPixel ma 10 argument�w.
    ; Wywo�anie z argumentami umieszczonymi zgodnie z ABI
    ; jest realizowane w dalszej cz�ci funkcji.

    jmp dr_single

dr_normal:

    ; centersX[3], centersY[3]

    movsd xmm0, QWORD PTR [rbp-32]
    movsd QWORD PTR [rbp-208], xmm0

    movsd xmm0, QWORD PTR [rbp-40]
    movsd QWORD PTR [rbp-128], xmm0

    mov DWORD PTR [rbp-76], 1
    mov DWORD PTR [rbp-80], 1

    ; Lewa kraw�d�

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

    ; Prawa kraw�d�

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

    ; G�rna kraw�d�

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

    ; Dolna kraw�d�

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

    ; angleStep = 1.0 / radius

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

    ; angle = 0

    xorpd xmm0, xmm0
    movsd QWORD PTR [rbp-152], xmm0

dr_angle:

    movsd xmm0, QWORD PTR [rbp-152]
    mov rax, 401921CAC083126Fh ; 2*pi = 6.2832
    movq xmm1, rax

    comisd xmm0, xmm1
    jae dr_next_x

    ; x = lround(sourceX + radius * cos(angle))

    movsd xmm0, QWORD PTR [rbp-152]
    call cos

    mulsd xmm0, QWORD PTR [rbp-48]
    addsd xmm0, QWORD PTR [rbp-144]

    call lround
    mov [rbp-160], eax

    ; y = lround(sourceY + radius * sin(angle))

    movsd xmm0, QWORD PTR [rbp-152]
    call sin

    mulsd xmm0, QWORD PTR [rbp-48]
    addsd xmm0, QWORD PTR [rbp-136]

    call lround
    mov [rbp-164], eax

    ; Wywo�anie setBlackPixel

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

    ; angle += angleStep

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

    ; Pojedynczy piksel dla radius < 0.5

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


; ============================================================
; drawRings
; ============================================================

drawRings PROC

    push rbp
    mov rbp, rsp
    ; Rezerwacja obszaru wyjsciowego (shadow space + argumenty stosowe)
    ; bez nakladania go na zmienne lokalne.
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

    ; radius < 0.5

    movsd xmm0, QWORD PTR [rbp-48]
    mov rax, 3FE0000000000000h
    movq xmm1, rax
    comisd xmm0, xmm1
    jb drr_exit

    ; indeks = (krok / 3) % 12

    mov eax, [rbp-60]
    cdq
    mov ecx, 3
    idiv ecx

    xor edx, edx
    mov ecx, 12
    div ecx

    mov eax, edx

    ; numerKoloru = indeks <= 6 ? indeks : 12-indeks

    cmp eax, 6
    jle drr_color

    mov ecx, 12
    sub ecx, eax
    mov eax, ecx

drr_color:

    ; Wartosc koloru odpowiada zaokragleniu indeksu * 255 / 6.
    ; Obliczenie w rejestrach unika absolutnej relokacji adresu tablicy w x64.
    imul eax, eax, 255
    add eax, 3
    xor edx, edx
    mov ecx, 6
    div ecx
    mov [rbp-72], eax

    ; poziomAlpha = 256 - lround(radius / 2.2)

    movsd xmm0, QWORD PTR [rbp-48]
    divsd xmm0, QWORD PTR [const2_2]
    call lround

    mov ecx, 256
    sub ecx, eax

    ; ograniczenie 0-255

    test ecx, ecx
    jns drr_alpha_max

    xor ecx, ecx

drr_alpha_max:

    cmp ecx, 255
    jle drr_alpha_done

    mov ecx, 255

drr_alpha_done:

    mov [rbp-56], ecx

    ; if (alpha > 0) drawRing(...)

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

    ; drawRings(radius-1, krok+1)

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


; ============================================================
; generateWaveAsm
; ============================================================

generateWaveAsm PROC

    push rbp
    mov rbp, rsp
    ; drawRings wymaga 80 bajtow obszaru argumentow wyjsciowych.
    sub rsp, 176

    ; image
    mov [rbp-8], rcx

    ; width
    mov [rbp-16], edx

    ; height
    mov [rbp-20], r8d

    ; frame
    mov [rbp-24], r9d

    ; krokCzasu
    movsd xmm0, QWORD PTR [rbp+30h]
    movsd QWORD PTR [rbp-32], xmm0

    ; rozmiarPiksela
    movsd xmm0, QWORD PTR [rbp+38h]
    movsd QWORD PTR [rbp-40], xmm0

    ; czestotliwosc
    movsd xmm0, QWORD PTR [rbp+40h]
    movsd QWORD PTR [rbp-48], xmm0

    ; predkoscDzwieku
    movsd xmm0, QWORD PTR [rbp+48h]
    movsd QWORD PTR [rbp-56], xmm0

    ; x_location
    movsd xmm0, QWORD PTR [rbp+50h]
    movsd QWORD PTR [rbp-64], xmm0

    ; y_location
    movsd xmm0, QWORD PTR [rbp+58h]
    movsd QWORD PTR [rbp-72], xmm0

    ; threadStart
    mov eax, DWORD PTR [rbp+60h]
    mov [rbp-76], eax

    ; threadEnd
    mov eax, DWORD PTR [rbp+68h]
    mov [rbp-80], eax

    ; Walidacja

    cmp QWORD PTR [rbp-8], 0
    je gw_error

    cmp DWORD PTR [rbp-16], 0
    jle gw_error

    cmp DWORD PTR [rbp-20], 0
    jle gw_error

    cmp DWORD PTR [rbp-24], 0
    jl gw_error

    ; krokCzasu > 0

    movsd xmm0, QWORD PTR [rbp-32]
    comisd xmm0, QWORD PTR [zero]
    jbe gw_error

    ; rozmiarPiksela > 0

    movsd xmm0, QWORD PTR [rbp-40]
    comisd xmm0, QWORD PTR [zero]
    jbe gw_error

    ; czestotliwosc > 0

    movsd xmm0, QWORD PTR [rbp-48]
    comisd xmm0, QWORD PTR [zero]
    jbe gw_error

    ; predkoscDzwieku > 0

    movsd xmm0, QWORD PTR [rbp-56]
    comisd xmm0, QWORD PTR [zero]
    jbe gw_error

    ; time = (double)klatka * krokCzasu

    cvtsi2sd xmm0, DWORD PTR [rbp-24]
    mulsd xmm0, QWORD PTR [rbp-32]
    movsd QWORD PTR [rbp-88], xmm0

    ; radius = time * predkoscDzwieku / rozmiarPiksela

    mulsd xmm0, QWORD PTR [rbp-56]
    divsd xmm0, QWORD PTR [rbp-40]
    movsd QWORD PTR [rbp-96], xmm0

    ; drawRings(
    ; obraz, szerokosc, wysokosc,
    ; x_location, y_location, radius,
    ; 0, 0, threadStart, threadEnd
    ; )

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

    call drawRings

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
