.code

changePixel PROC
    ; RCX = wsk na dane obrazu
    ; EDX = ind pixela

    ; imul rdx, 3
    add rcx, rdx

    mov BYTE PTR [rcx], 255
    ;mov BYTE PTR [rcx+1], 255
    ;mov BYTE PTR [rcx+2], 255
    ;mov BYTE PTR [rcx+3], 255
    ;mov BYTE PTR [rcx+4], 255

    ret
changePixel ENDP

END