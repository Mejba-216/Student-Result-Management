.MODEL SMALL
.STACK 100H

.DATA
Stu db 13,10,'Student ', '$'
msgColon db ': ', '$'
line_Sep_print db 13,10,'-------------------------------------------',13,10,'$'
msg_newline db 13,10,'$'
msg_add_another db 13,10,'Add another student? (y/n): $'
stu_Name db 13,10,'Name (<=19 chars): ', '$'
stu_Class db 13,10,'Class (1-10): ', '$'
stu_Roll db 13,10,'Roll (e.g., A01; must match class letter): ', '$'
stu_Mark db 13,10,'Marks (0-100): ', '$'
inputwrongClass db 13,10,'[!] Class must be 1..10. Try again.',13,10,'$'
inputwrongRoll db 13,10,'[!] Roll must be 3 chars: class letter + 2 digits (e.g. A01).',13,10,'$'
msg_nf db 13,10,'Record not found.',13,10,'$'
msg_list_full db 13,10,'Student list is full (max 10).',13,10,'$'
formate_Name db 13,10,'  Name  = ', '$'
formate_Class db '  Class = ', '$'
formate_Roll db '  Roll  = ', '$'
formate_Mark db '  Marks = ', '$'
Sum db 13,10,'TOTAL SUM     = ', '$'
Avg db 13,10,'CLASS AVERAGE = ', '$'
msg_ask_roll db 13,10,'Enter Roll to search (ex: A01): $'
msg_ask_del db 13,10,'Enter Roll to delete (ex: A01): $'
msg_found db 13,10,'Student Found:',13,10,'$'
msg_del db 13,10,'Record deleted.',13,10,'$'
lbl_name db 13,10,'Name: $'
lbl_roll db 13,10,'Roll: $'
lbl_marks db 13,10,'Marks: $'
lbl_grade db 13,10,'Grade: $'
msg_rank_header db 13,10,'===== RANK WISE RESULTS (DESCENDING) =====',13,10,'$'
msg_rank db 13,10,'Rank: $'
msg_name db ' | Name: $'
msg_roll db ' | Roll: $'
msg_marks db ' | Marks: $'
topper_header db 13,10,'===== CLASS TOPPER =====',13,10,'$'
topper_none db 13,10,'No students in this class.',13,10,'$'
menu_title db 13,10,'===== STUDENT RESULT MANAGEMENT SYSTEM =====',13,10,'$'
menu_option1 db '1. Add Students',13,10,'$'
menu_option2 db '2. Calculate Results',13,10,'$'
menu_option3 db '3. Search Student',13,10,'$'
menu_option4 db '4. Show Rank List',13,10,'$'
menu_option5 db '5. Show Class Topper',13,10,'$'
menu_option6 db '6. Delete Student',13,10,'$'
menu_option7 db '7. Exit',13,10,'$'
menu_prompt db 13,10,'Enter your choice (1-7): $'

; grade strings (DOS-terminated with '$')
gradeAplus  db 'A+$'
gradeA      db 'A$'
gradeAminus db 'A-$'
gradeB      db 'B$'
gradeC      db 'C$'
gradeD      db 'D$'
gradeF      db 'F$'

printed_flags db 10 dup(0)
rank_index dw 1
delIndex dw 0

inputName db 20,0,20 dup(0)
inputClassNum db 5,0,5 dup(0)
inputRoll db 6,0,6 dup(0)
inputMarks db 5,0,5 dup(0)
searchInput db 6,0,6 dup(0)

student_count dw 0
sumWord dw 0
markTemp dw 0
classNum dw 0
ClassLet db 'A'
numStr db 6 dup(0)

names db 200 dup(0)     ; 10 records x 20 bytes
rolls db 30 dup(0)      ; 10 records x 3 bytes
marks dw 10 dup(0)      ; 10 records x 1 word
classes db 10 dup(0)    ; 10 records x 1 byte (class letter)

.CODE
MAIN PROC
    mov ax, @data
    mov ds, ax
    mov es, ax

MAIN_MENU:
    call CLEAR_SCREEN

    mov dx, OFFSET menu_title
    mov ah, 9
    int 21h
    mov dx, OFFSET menu_option1
    int 21h
    mov dx, OFFSET menu_option2
    int 21h
    mov dx, OFFSET menu_option3
    int 21h
    mov dx, OFFSET menu_option4
    int 21h
    mov dx, OFFSET menu_option5
    int 21h
    mov dx, OFFSET menu_option6
    int 21h
    mov dx, OFFSET menu_option7
    int 21h

    mov dx, OFFSET menu_prompt
    mov ah, 9
    int 21h

    mov ah, 1
    int 21h
    sub al, '0'

    cmp al, 1
    je ADD_STUDENTS
    cmp al, 2
    je CALCULATE_RESULTS
    cmp al, 3
    je SEARCH_STUDENT
    cmp al, 4
    je SHOW_RANK
    cmp al, 5
    je SHOW_TOPPER
    cmp al, 6
    je DELETE_STUDENT
    cmp al, 7
    je EXIT_PROGRAM
    jmp MAIN_MENU

ADD_STUDENTS:
    call ADD_STUDENTS_PROC
    jmp MAIN_MENU
CALCULATE_RESULTS:
    call CALCULATE_RESULTS_PROC
    jmp MAIN_MENU
SEARCH_STUDENT:
    call SEARCH_STUDENT_BY_ROLL
    jmp MAIN_MENU
SHOW_RANK:
    call SORT_AND_DISPLAY_RANK
    jmp MAIN_MENU
SHOW_TOPPER:
    call SHOW_TOPPER_BY_CLASS
    jmp MAIN_MENU
DELETE_STUDENT:
    call DELETE_STUDENT_PROC
    jmp MAIN_MENU
EXIT_PROGRAM:
    mov ax, 4C00h
    int 21h
MAIN ENDP


; ---------------------------------------------------------
; Helpers: compute pointer to a record's name / roll slot
; IN: bx = record index (0-9)     OUT: di = pointer
; ---------------------------------------------------------
ComputeNameOffset PROC
    push ax
    push dx
    mov al, bl
    mov dl, 20
    mul dl              ; ax = bx*20
    mov di, OFFSET names
    add di, ax
    pop dx
    pop ax
    ret
ComputeNameOffset ENDP

ComputeRollOffset PROC
    push ax
    push dx
    mov al, bl
    mov dl, 3
    mul dl              ; ax = bx*3
    mov di, OFFSET rolls
    add di, ax
    pop dx
    pop ax
    ret
ComputeRollOffset ENDP


; ---------------------------------------------------------
; ADD STUDENTS  (fixed: uses student_count directly as the
; index, so the "add another?" loop no longer breaks; name
; buffer is zero-padded; roll is fully validated: 3 chars,
; correct class letter, 2 trailing digits)
; ---------------------------------------------------------
ADD_STUDENTS_PROC PROC
ADD_NEXT_STUDENT:
    cmp student_count, 10
    jb START_ADD_ONE
    lea dx, msg_list_full
    mov ah, 9
    int 21h
    ret

START_ADD_ONE:
    mov bx, student_count

    lea dx, Stu
    mov ah, 9
    int 21h
    mov ax, bx
    inc ax
    call PrintDec
    lea dx, msgColon
    mov ah, 9
    int 21h

    lea dx, stu_Name
    mov ah, 9
    int 21h
    lea dx, inputName
    call Read0Ah

GET_CLASS:
    lea dx, stu_Class
    mov ah, 9
    int 21h
    lea dx, inputClassNum
    call Read0Ah
    lea di, inputClassNum
    call ParseDec
    cmp ax, 1
    jb BAD_CLASS
    cmp ax, 10
    ja BAD_CLASS
    mov classNum, ax
    mov cx, ax
    dec cx
    mov al, 'A'
    add al, cl
    mov ClassLet, al
    jmp CLASS_OK
BAD_CLASS:
    lea dx, inputwrongClass
    mov ah, 9
    int 21h
    jmp GET_CLASS

CLASS_OK:
GET_ROLL:
    lea dx, stu_Roll
    mov ah, 9
    int 21h
    lea dx, inputRoll
    call Read0Ah

    mov si, OFFSET inputRoll
    mov cl, [si+1]
    mov ch, 0
    cmp cx, 3
    jne BAD_ROLL

    mov al, [si+2]
    cmp al, 'a'
    jb CHK_LETTER
    cmp al, 'z'
    ja CHK_LETTER
    sub al, 20h
CHK_LETTER:
    cmp al, ClassLet
    jne BAD_ROLL
    mov [si+2], al          ; normalize stored char to uppercase

    mov al, [si+3]
    cmp al, '0'
    jb BAD_ROLL
    cmp al, '9'
    ja BAD_ROLL

    mov al, [si+4]
    cmp al, '0'
    jb BAD_ROLL
    cmp al, '9'
    ja BAD_ROLL

    jmp ROLL_OK
BAD_ROLL:
    lea dx, inputwrongRoll
    mov ah, 9
    int 21h
    jmp GET_ROLL

ROLL_OK:
GET_MARKS:
    lea dx, stu_Mark
    mov ah, 9
    int 21h
    lea dx, inputMarks
    call Read0Ah
    lea di, inputMarks
    call ParseDec
    cmp ax, 100
    ja GET_MARKS
    mov markTemp, ax

    lea dx, formate_Name
    mov ah, 9
    int 21h
    lea di, inputName
    call PrintBufferedRaw

    lea dx, formate_Class
    mov ah, 9
    int 21h
    mov ax, classNum
    call PrintDec

    lea dx, formate_Roll
    mov ah, 9
    int 21h
    lea di, inputRoll
    call PrintBufferedRaw

    lea dx, formate_Mark
    mov ah, 9
    int 21h
    mov ax, markTemp
    call PrintDec

    ; ---- store name, zero-padded to 20 bytes ----
    call ComputeNameOffset        ; bx=index -> di=dest
    push di
    mov cx, 20
    mov al, 0
    cld
    rep stosb
    pop di
    mov cl, [inputName+1]
    mov ch, 0
    cmp cx, 20
    jbe NAME_LEN_OK
    mov cx, 20
NAME_LEN_OK:
    mov si, OFFSET inputName+2
    rep movsb

    ; ---- store roll (exactly 3 bytes, validated) ----
    call ComputeRollOffset        ; bx=index -> di=dest
    mov si, OFFSET inputRoll+2
    mov cx, 3
    rep movsb

    ; ---- store class letter ----
    mov di, OFFSET classes
    add di, bx
    mov al, ClassLet
    mov [di], al

    ; ---- store marks ----
    mov si, bx
    shl si, 1
    mov ax, markTemp
    mov [marks+si], ax

    add sumWord, ax
    mov byte ptr printed_flags[bx], 0

    inc student_count

    lea dx, msg_add_another
    mov ah, 9
    int 21h
    mov ah, 1
    int 21h
    cmp al, 'y'
    je ADD_NEXT_STUDENT
    cmp al, 'Y'
    je ADD_NEXT_STUDENT
    ret
ADD_STUDENTS_PROC ENDP


; ---------------------------------------------------------
; CALCULATE RESULTS
; ---------------------------------------------------------
CALCULATE_RESULTS_PROC PROC
    cmp student_count, 0
    jne CALCULATE_NOW
    lea dx, msg_nf
    mov ah, 9
    int 21h
    ret
CALCULATE_NOW:
    lea dx, line_Sep_print
    mov ah, 9
    int 21h

    lea dx, Sum
    mov ah, 9
    int 21h
    mov ax, sumWord
    call PrintDec

    lea dx, Avg
    mov ah, 9
    int 21h
    mov ax, sumWord
    xor dx, dx
    mov bx, student_count
    div bx
    call PrintDec

    lea dx, line_Sep_print
    mov ah, 9
    int 21h
    ret
CALCULATE_RESULTS_PROC ENDP


; ---------------------------------------------------------
; SEARCH STUDENT BY ROLL  (fully rewritten: buffered input,
; no more unreachable/dead code, no uninitialized registers)
; ---------------------------------------------------------
SEARCH_STUDENT_BY_ROLL PROC
    cmp student_count, 0
    jne SEARCH_START
    lea dx, msg_nf
    mov ah, 9
    int 21h
    ret

SEARCH_START:
    lea dx, msg_ask_roll
    mov ah, 9
    int 21h
    lea dx, searchInput
    call Read0Ah

    mov si, OFFSET searchInput
    mov cl, [si+1]
    mov ch, 0
    cmp cx, 3
    jne SEARCH_NOT_FOUND

    mov al, [si+2]
    cmp al, 'a'
    jb SEARCH_HAVE_LETTER
    cmp al, 'z'
    ja SEARCH_HAVE_LETTER
    sub al, 20h
SEARCH_HAVE_LETTER:
    mov [si+2], al

    mov bx, 0
    mov cx, student_count
SEARCH_LOOP:
    call ComputeRollOffset        ; bx=index -> di
    mov al, [di]
    cmp al, [searchInput+2]
    jne SEARCH_NEXT
    mov al, [di+1]
    cmp al, [searchInput+3]
    jne SEARCH_NEXT
    mov al, [di+2]
    cmp al, [searchInput+4]
    je SEARCH_FOUND
SEARCH_NEXT:
    inc bx
    loop SEARCH_LOOP

SEARCH_NOT_FOUND:
    lea dx, msg_nf
    mov ah, 9
    int 21h
    ret

SEARCH_FOUND:
    lea dx, msg_found
    mov ah, 9
    int 21h

    call ComputeNameOffset
    mov si, di
    lea dx, lbl_name
    mov ah, 9
    int 21h
    call PrintFixedName

    call ComputeRollOffset
    mov si, di
    lea dx, lbl_roll
    mov ah, 9
    int 21h
    call PrintFixedRoll

    lea dx, lbl_marks
    mov ah, 9
    int 21h
    mov si, bx
    shl si, 1
    mov ax, [marks+si]
    call PrintDec

    lea dx, msg_newline
    mov ah, 9
    int 21h
    ret
SEARCH_STUDENT_BY_ROLL ENDP


; ---------------------------------------------------------
; SORT AND DISPLAY RANK  (-1 sentinel so a genuine 0 mark
; can still win a rank instead of being silently skipped)
; ---------------------------------------------------------
SORT_AND_DISPLAY_RANK PROC
    cmp student_count, 0
    jne do_display_rank
    lea dx, msg_nf
    mov ah, 9
    int 21h
    ret
do_display_rank:
    mov cx, 10
    mov di, OFFSET printed_flags
    mov al, 0
    rep stosb

    lea dx, msg_rank_header
    mov ah, 9
    int 21h

    mov cx, student_count
    mov rank_index, 1

print_rank_loop:
    cmp cx, 0
    je end_ranks

    mov si, 0
    mov bp, -1
    mov dx, -1

find_best:
    cmp si, student_count
    jae best_found
    cmp printed_flags[si], 0
    jne next_i
    mov bx, si
    shl bx, 1
    mov ax, [marks+bx]
    cmp ax, dx
    jle next_i
    mov dx, ax
    mov bp, si
next_i:
    inc si
    jmp find_best

best_found:
    cmp bp, -1
    je end_ranks
    mov bx, bp
    mov byte ptr printed_flags[bx], 1

    lea dx, msg_rank
    mov ah, 9
    int 21h
    mov ax, rank_index
    call PrintDec

    lea dx, msg_name
    mov ah, 9
    int 21h
    call ComputeNameOffset
    mov si, di
    call PrintFixedName

    lea dx, msg_roll
    mov ah, 9
    int 21h
    call ComputeRollOffset
    mov si, di
    call PrintFixedRoll

    lea dx, msg_marks
    mov ah, 9
    int 21h
    mov si, bx
    shl si, 1
    mov ax, [marks+si]
    call PrintDec

    lea dx, msg_newline
    mov ah, 9
    int 21h

    inc rank_index
    dec cx
    jmp print_rank_loop

end_ranks:
    ret
SORT_AND_DISPLAY_RANK ENDP


; ---------------------------------------------------------
; SHOW CLASS TOPPER  (now also prints Grade, per spec)
; ---------------------------------------------------------
SHOW_TOPPER_BY_CLASS PROC
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp

ASK_CLASS:
    lea dx, stu_Class
    mov ah, 9
    int 21h
    lea dx, inputClassNum
    call Read0Ah
    lea di, inputClassNum
    call ParseDec
    cmp ax, 1
    jb ASK_CLASS
    cmp ax, 10
    ja ASK_CLASS

    dec ax
    mov bl, 'A'
    add bl, al

    mov bp, -1
    mov dx, -1
    mov si, 0

TOPPER_SEARCH_LOOP:
    cmp si, student_count
    jae TOPPER_CHECK_FOUND

    mov al, [classes+si]
    cmp al, bl
    jne TOPPER_SKIP

    push bx
    mov bx, si
    shl bx, 1
    mov ax, [marks+bx]
    pop bx
    cmp ax, dx
    jle TOPPER_SKIP
    mov dx, ax
    mov bp, si

TOPPER_SKIP:
    inc si
    jmp TOPPER_SEARCH_LOOP

TOPPER_CHECK_FOUND:
    cmp bp, -1
    je TOPPER_NO_STUDENTS

    lea dx, topper_header
    mov ah, 9
    int 21h

    mov bx, bp

    lea dx, lbl_name
    mov ah, 9
    int 21h
    call ComputeNameOffset
    mov si, di
    call PrintFixedName

    lea dx, lbl_roll
    mov ah, 9
    int 21h
    call ComputeRollOffset
    mov si, di
    call PrintFixedRoll

    lea dx, lbl_marks
    mov ah, 9
    int 21h
    mov si, bx
    shl si, 1
    mov ax, [marks+si]
    call PrintDec

    lea dx, lbl_grade
    mov ah, 9
    int 21h
    call GetGradeStr          ; ax still holds marks (PrintDec preserves ax)
    mov ah, 9
    int 21h

    lea dx, msg_newline
    mov ah, 9
    int 21h
    jmp TOPPER_DONE

TOPPER_NO_STUDENTS:
    lea dx, topper_none
    mov ah, 9
    int 21h

TOPPER_DONE:
    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
SHOW_TOPPER_BY_CLASS ENDP


; ---------------------------------------------------------
; DELETE STUDENT  (fixed: correct sum subtraction, simple
; per-record shift using freshly computed offsets each pass
; instead of the old accumulated-shift arithmetic)
; ---------------------------------------------------------
DELETE_STUDENT_PROC PROC
    cmp student_count, 0
    jne DELETE_START
    lea dx, msg_nf
    mov ah, 9
    int 21h
    ret

DELETE_START:
    lea dx, msg_ask_del
    mov ah, 9
    int 21h
    lea dx, searchInput
    call Read0Ah

    mov si, OFFSET searchInput
    mov cl, [si+1]
    mov ch, 0
    cmp cx, 3
    jne DELETE_NOT_FOUND

    mov al, [si+2]
    cmp al, 'a'
    jb DEL_HAVE_LETTER
    cmp al, 'z'
    ja DEL_HAVE_LETTER
    sub al, 20h
DEL_HAVE_LETTER:
    mov [si+2], al

    mov bx, 0
    mov cx, student_count
DELETE_SEARCH_LOOP:
    call ComputeRollOffset
    mov al, [di]
    cmp al, [searchInput+2]
    jne DELETE_NEXT
    mov al, [di+1]
    cmp al, [searchInput+3]
    jne DELETE_NEXT
    mov al, [di+2]
    cmp al, [searchInput+4]
    je DELETE_FOUND
DELETE_NEXT:
    inc bx
    loop DELETE_SEARCH_LOOP

DELETE_NOT_FOUND:
    lea dx, msg_nf
    mov ah, 9
    int 21h
    ret

DELETE_FOUND:
    mov si, bx
    shl si, 1
    mov ax, [marks+si]
    sub sumWord, ax

    mov delIndex, bx

SHIFT_LOOP:
    mov ax, delIndex
    inc ax
    cmp ax, student_count
    jae DELETE_SHIFT_DONE

    ; ---- shift name ----
    mov bx, delIndex
    mov al, bl
    mov dl, 20
    mul dl
    mov di, OFFSET names
    add di, ax

    mov bx, delIndex
    inc bx
    mov al, bl
    mov dl, 20
    mul dl
    mov si, OFFSET names
    add si, ax

    mov cx, 20
    rep movsb

    ; ---- shift roll ----
    mov bx, delIndex
    mov al, bl
    mov dl, 3
    mul dl
    mov di, OFFSET rolls
    add di, ax

    mov bx, delIndex
    inc bx
    mov al, bl
    mov dl, 3
    mul dl
    mov si, OFFSET rolls
    add si, ax

    mov cx, 3
    rep movsb

    ; ---- shift marks ----
    mov bx, delIndex
    mov di, bx
    shl di, 1
    mov bx, delIndex
    inc bx
    mov si, bx
    shl si, 1
    mov ax, [marks+si]
    mov [marks+di], ax

    ; ---- shift class letter ----
    mov bx, delIndex
    mov al, [classes+bx+1]
    mov [classes+bx], al

    inc delIndex
    jmp SHIFT_LOOP

DELETE_SHIFT_DONE:
    dec student_count
    lea dx, msg_del
    mov ah, 9
    int 21h
    ret
DELETE_STUDENT_PROC ENDP


; ---------------------------------------------------------
; UTILITY PROCS
; ---------------------------------------------------------
CLEAR_SCREEN PROC
    mov ax, 0600h
    mov bh, 07h
    mov cx, 0000h
    mov dx, 184Fh
    int 10h
    mov ah, 02h
    mov bh, 00h
    mov dx, 0000h
    int 10h
    ret
CLEAR_SCREEN ENDP


PrintDec PROC
    push ax
    push bx
    push cx
    push dx
    push si

    mov bx, 10
    mov cx, 0
    mov si, OFFSET numStr
    cmp ax, 0
    jne PD_NOT_ZERO

    mov dl, '0'
    mov ah, 02h
    int 21h
    jmp PD_DONE

PD_NOT_ZERO:
PD_LOOP:
    mov dx, 0
    div bx
    add dl, '0'
    mov [si], dl
    inc si
    inc cx
    cmp ax, 0
    jne PD_LOOP

PD_OUTPUT:
    dec si
    mov dl, [si]
    mov ah, 02h
    int 21h
    dec cx
    cmp cx, 0
    jne PD_OUTPUT

PD_DONE:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
PrintDec ENDP


Read0Ah PROC
    push ax
    mov ah, 0Ah
    int 21h
    pop ax
    ret
Read0Ah ENDP


PrintBufferedRaw PROC
    push ax
    push cx
    push di

    mov cl, [di+1]
    mov ch, 0
    lea di, [di+2]
    cmp cx, 0
    je PBR_DONE

PBR_LOOP:
    mov al, [di]
    cmp al, 13
    je PBR_DONE

    mov dl, al
    mov ah, 02h
    int 21h

    inc di
    dec cx
    cmp cx, 0
    jne PBR_LOOP

PBR_DONE:
    pop di
    pop cx
    pop ax
    ret
PrintBufferedRaw ENDP


PrintFixedName PROC
    push ax
    push cx
    push dx
    push si

    mov cx, 20

PF_LOOP:
    mov al, [si]
    cmp al, 0
    je PF_DONE
    cmp al, 13
    je PF_DONE

    mov dl, al
    mov ah, 02h
    int 21h

    inc si
    dec cx
    cmp cx, 0
    jne PF_LOOP

PF_DONE:
    pop si
    pop dx
    pop cx
    pop ax
    ret
PrintFixedName ENDP


PrintFixedRoll PROC
    push ax
    push cx
    push dx
    push si

    mov cx, 3

PR_LOOP:
    mov al, [si]
    mov dl, al
    mov ah, 02h
    int 21h

    inc si
    dec cx
    cmp cx, 0
    jne PR_LOOP

    pop si
    pop dx
    pop cx
    pop ax
    ret
PrintFixedRoll ENDP


ParseDec PROC
    push bx
    push cx
    push dx
    push si

    mov cl, [di+1]
    mov ch, 0
    lea bx, [di+2]
    mov ax, 0

PBD_LOOP:
    cmp cx, 0
    je PBD_DONE

    mov dl, [bx]
    cmp dl, 13
    je PBD_DONE
    cmp dl, ' '
    je PBD_ADV

    sub dl, '0'
    push dx
    mov si, 10
    mul si
    pop dx
    add al, dl

PBD_ADV:
    inc bx
    dec cx
    cmp cx, 0
    jne PBD_LOOP

PBD_DONE:
    pop si
    pop dx
    pop cx
    pop bx
    ret
ParseDec ENDP


; ---------------------------------------------------------
; GetGradeStr  IN: ax = marks (0-100)  OUT: dx = OFFSET of
; a '$'-terminated grade string. Adjust thresholds as needed.
; ---------------------------------------------------------
GetGradeStr PROC
    cmp ax, 80
    jae GG_Aplus
    cmp ax, 70
    jae GG_A
    cmp ax, 60
    jae GG_Aminus
    cmp ax, 50
    jae GG_B
    cmp ax, 40
    jae GG_C
    cmp ax, 33
    jae GG_D
    jmp GG_F
GG_Aplus:
    mov dx, OFFSET gradeAplus
    ret
GG_A:
    mov dx, OFFSET gradeA
    ret
GG_Aminus:
    mov dx, OFFSET gradeAminus
    ret
GG_B:
    mov dx, OFFSET gradeB
    ret
GG_C:
    mov dx, OFFSET gradeC
    ret
GG_D:
    mov dx, OFFSET gradeD
    ret
GG_F:
    mov dx, OFFSET gradeF
    ret
GetGradeStr ENDP

END MAIN