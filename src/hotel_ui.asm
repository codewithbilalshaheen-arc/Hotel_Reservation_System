;==============================================================================
;  PROJECT   : HOTEL RESERVATION SYSTEM  -  TEXT-MODE USER INTERFACE VERSION
;  COURSE    : CS-226/L  Computer Organization and Assembly Language
;  UNIVERSITY: Air University Islamabad - Dept. of Creative Technologies
;  PROCESSOR : Intel 8086 (16-bit real mode, DOS)   SYNTAX: MASM/TASM/JWasm
;
;  UI IDEA   : Instead of printing lines with DOS, this version writes
;              characters + colour attributes DIRECTLY into video memory
;              (segment B800h, 80x25 text mode).  Each screen cell is a WORD:
;                      high byte = attribute (bg*16 + fg)   low byte = ASCII
;              It draws windows, a highlighted menu (UP/DOWN/ENTER), a live
;              colour room map, pop-up forms and a status panel.
;
;  KEYS      : UP/DOWN + ENTER, or press 1-6.   0 or ESC = exit.
;              Inside forms: type, BACKSPACE edits, ENTER accepts, ESC cancels.
;
;  CONCEPTS (tagged [CONCEPT]): data types & memory, addressing modes,
;     arithmetic/logic, control flow, procedures, stack, string/array
;     handling, input/output (INT 10h, INT 16h, INT 21h, video memory).
;==============================================================================

.model small
.stack 200h

;--- [CONCEPT: Data types] EQU = compile-time constants -----------------------
NUM_ROOMS    equ 10
NAME_LEN     equ 16          ; bytes per guest-name slot (16 -> SHL by 4)
ROOM_BASE    equ 101
MAX_NIGHTS   equ 10
DISC_NIGHTS  equ 7
DISC_PCT_DIV equ 10
TAX_PCT      equ 5
VIDSEG       equ 0B800h      ; colour text-mode video memory

;--- colour attributes: high nibble = background, low nibble = foreground ----
A_DESK   equ 17h             ; light grey on blue   (desktop)
A_TITLE  equ 3Fh             ; white on cyan        (title bar)
A_WIN    equ 70h             ; black on light grey  (window body)
A_BORD   equ 7Fh             ; white on light grey  (window border)
A_WTTL   equ 71h             ; blue on light grey   (window title)
A_SEL    equ 2Fh             ; white on green       (selected menu item)
A_VAC    equ 2Fh             ; white on green       (vacant room tile)
A_OCC    equ 4Fh             ; white on red         (occupied room tile)
A_ERR    equ 4Fh             ; white on red         (error box)
A_FIELD  equ 1Fh             ; white on blue        (input field)
A_MSG    equ 1Eh             ; yellow on blue       (status message)
A_DIM    equ 78h             ; dark grey on grey    (hints)

.data
;--- parallel arrays: element i describes room (ROOM_BASE + i) ---------------
roomStatus  db NUM_ROOMS dup(0)                 ; 0 vacant, 1 occupied
roomType    db 1,1,1,1,2,2,2,2,3,3              ; 1 Single, 2 Double, 3 Suite
roomNights  db NUM_ROOMS dup(0)
roomBill    dw NUM_ROOMS dup(0)
guestNames  db NUM_ROOMS*NAME_LEN dup('$')

rateTable   dw 2000, 3500, 6000
typeNameTbl dw offset tSingle, offset tDouble, offset tSuite
tSingle     db 'Single$'
tDouble     db 'Double$'
tSuite      db 'Suite$'

revenueLo   dw 0
revenueHi   dw 0
checkouts   dw 0

billSub     dw 0
billDisc    dw 0
billTax     dw 0
billTotal   dw 0

nameBuf     db NAME_LEN-1, 0, NAME_LEN+2 dup(0)   ; DOS-style [max][len][text]
searchBuf   db NAME_LEN-1, 0, NAME_LEN+2 dup(0)

;--- UI state -----------------------------------------------------------------
curRow   db 0                ; software text cursor (row, column, attribute)
curCol   db 0
curAttr  db A_WIN
boxR     db 0                ; last drawn box: row, column, height, width
boxC     db 0
boxH     db 0
boxW     db 0
selItem  db 0                ; highlighted menu item 0..6
msgPtr   dw 0                ; status message (0 = none)
msgAttr  db A_MSG
bkIdx    db 0                ; room index chosen while booking
occCnt   db 0
statRow  db 0
statCol  db 0
pctVal   db 0
matchCnt db 0

;--- jump table for the menu (indirect CALL through a table) ------------------
menuTable   dw offset BookRoom, offset CancelRoom, offset ViewRooms
            dw offset SearchGuest, offset CheckOut, offset Report

menuText    dw offset mn1, offset mn2, offset mn3, offset mn4
            dw offset mn5, offset mn6, offset mn0
mn1 db '1  Book a room$'
mn2 db '2  Cancel a reservation$'
mn3 db '3  View all rooms$'
mn4 db '4  Search guest by name$'
mn5 db '5  Check-out and bill$'
mn6 db '6  Occupancy and revenue$'
mn0 db '0  Exit$'

;--- text -----------------------------------------------------------------------
msgTitle    db 'HOTEL RESERVATION SYSTEM$'
msgTitle2   db 'Air University - COAL Project$'
msgHints    db ' UP/DOWN: select   ENTER: open   1-6: shortcut   0 / ESC: exit$'
ttMenu      db ' MAIN MENU $'
ttMap       db ' LIVE ROOM MAP $'
ttStat      db ' HOTEL STATUS $'
ttBook      db ' BOOK A ROOM $'
ttCancel    db ' CANCEL RESERVATION $'
ttRooms     db ' ALL ROOMS $'
ttSearch    db ' SEARCH GUEST $'
ttCheckout  db ' CHECK-OUT $'
ttReport    db ' HOTEL REPORT $'
ttConfirm   db ' RESERVATION CONFIRMED $'
ttBill      db ' FINAL BILL $'

msgVacant   db 'Vacant$'
msgOccupied db 'Occupied$'
msgFree     db 'FREE$'
msgWelcome  db 'Welcome! Choose an option from the menu.$'
msgBookOK   db 'Reservation confirmed. The room map has been updated.$'
msgCancelOK db 'Reservation cancelled. Room is vacant again.$'
msgCheckOK  db 'Check-out complete. Payment received. Room is vacant.$'
msgAborted  db 'Action cancelled.$'
msgBye      db 'Thank you for using the Hotel Reservation System. Goodbye!',13,10,'$'

tType1      db '1   Single    Rs 2000 / night$'
tType2      db '2   Double    Rs 3500 / night$'
tType3      db '3   Suite     Rs 6000 / night$'
msgAskType  db 'Select room type (1-3):$'
msgAskName  db 'Guest name (max 14):$'
msgAskNight db 'Nights (1-10):$'
msgEscHint  db 'ESC = cancel$'
msgAskRoom  db 'Room number (101-110):$'
msgCancelQ  db 'Cancel reservation of $'
msgYN       db '? (Y/N)$'
msgAskSrch  db 'Name or first letters:$'

msgBadType  db 'Invalid room type. Choose 1, 2 or 3.$'
msgFull     db 'Sorry, no vacant room of that type.$'
msgEmpty    db 'Name cannot be empty.$'
msgBadNight db 'Nights must be between 1 and 10.$'
msgBadRoom  db 'Invalid room number (101 to 110).$'
msgNotOcc   db 'That room is not currently occupied.$'
msgNoSrch   db 'Search text cannot be empty.$'
msgAnyKey   db 'Press any key...$'
msgNoMatch  db 'No guest found with that name.$'

lbGuest     db 'Guest      :$'
lbRoom      db 'Room       :$'
lbNights    db 'Nights     :$'
lbRate      db 'Rate/night :$'
lbSub       db 'Subtotal   :$'
lbDisc      db 'Discount   :$'
lbTax       db 'Tax (5%)   :$'
lbTotal     db 'TOTAL DUE  :$'
msgDiscNote db '  (10% for 7+ nights)$'
msgRs       db 'Rs $'
msgOf       db ' of 10$'
msgPct      db ' %$'

lbOcc       db 'Occupied rooms  :$'
lbVac       db 'Vacant rooms    :$'
lbPct       db 'Occupancy       :$'
lbOut       db 'Check-outs done :$'
lbRev       db 'Revenue (Rs)    :$'

msgRoomWord  db 'Room $'
msgNightWord db ' night(s))$'
hdrRooms    db 'Room  Type    Rate   Status     Nights  Guest$'

;==============================================================================
.code
;==============================================================================

;------------------------------------------------------------------------------
; main : set video mode, draw the screen, then run the key loop
;------------------------------------------------------------------------------
main proc
        mov     ax, @data               ; [Addressing: immediate]
        mov     ds, ax
        mov     es, ax                  ; ES = DS (needed by MOVSB / STOSB)
        mov     ax, 0003h               ; BIOS: 80x25 colour text mode (clears)
        int     10h
        call    CursorOff
        mov     selItem, 0
        mov     msgPtr, offset msgWelcome
        call    DrawAll

key_loop:
        call    ReadKey                 ; AL = ASCII, AH = scan code
        mov     msgPtr, 0               ; old message disappears on any key
        cmp     al, 0                   ; AL = 0 -> extended key (arrows)
        jne     k_ascii
        cmp     ah, 48h                 ; scan code of UP arrow
        je      k_up
        cmp     ah, 50h                 ; scan code of DOWN arrow
        je      k_down
        jmp     key_loop

k_ascii:
        cmp     al, 27                  ; ESC
        je      exit_prog
        cmp     al, '0'
        je      exit_prog
        cmp     al, 13                  ; ENTER
        je      k_enter
        cmp     al, '1'
        jb      key_loop
        cmp     al, '6'
        ja      key_loop
        sub     al, '1'                 ; key '1'..'6' -> item 0..5
        mov     selItem, al
        call    DrawMenu
        jmp     short k_run

k_up:   cmp     selItem, 0
        jne     ku_dec
        mov     selItem, 6              ; wrap from top to bottom
        jmp     short k_redraw
ku_dec: dec     selItem
        jmp     short k_redraw
k_down: cmp     selItem, 6
        jne     kd_inc
        mov     selItem, 0              ; wrap from bottom to top
        jmp     short k_redraw
kd_inc: inc     selItem
k_redraw:
        call    DrawMenu
        call    DrawMsg
        jmp     key_loop

k_enter:
        cmp     selItem, 6              ; last item = Exit
        je      exit_prog
k_run:
        mov     al, selItem             ; [Addressing: indirect through table]
        xor     ah, ah
        shl     ax, 1                   ; word table -> index * 2
        mov     si, ax
        call    word ptr menuTable[si]
        call    DrawAll                 ; pop-up closed -> repaint screen
        jmp     key_loop

exit_prog:
        mov     ax, 0003h               ; clear screen, reset cursor
        int     10h
        mov     dx, offset msgBye
        mov     ah, 09h
        int     21h
        mov     ax, 4C00h
        int     21h
main endp

;==============================================================================
;                        LOW-LEVEL VIDEO PROCEDURES
;==============================================================================

;------------------------------------------------------------------------------
; RCtoDI : DH = row, DL = column  ->  DI = byte offset in video memory
;          offset = (row * 80 + column) * 2        [MUL, ADD, SHL]
;------------------------------------------------------------------------------
RCtoDI proc
        push    ax
        push    bx
        mov     al, 80
        mul     dh                      ; AX = row * 80
        mov     bl, dl
        xor     bh, bh
        add     ax, bx                  ; + column
        shl     ax, 1                   ; x2 : each cell is 2 bytes
        mov     di, ax
        pop     bx
        pop     ax
        ret
RCtoDI endp

;------------------------------------------------------------------------------
; SetPos : set the software cursor.  DH = row, DL = column
;------------------------------------------------------------------------------
SetPos proc
        mov     curRow, dh
        mov     curCol, dl
        ret
SetPos endp

;------------------------------------------------------------------------------
; PutCh : write the character in AL at the cursor using curAttr, advance cursor
;         [CONCEPT: I/O] writes a WORD straight into video memory
;------------------------------------------------------------------------------
PutCh proc
        push    ax
        push    dx
        push    di
        push    es
        push    ax                      ; keep the character
        mov     dh, curRow
        mov     dl, curCol
        call    RCtoDI
        mov     ax, VIDSEG
        mov     es, ax                  ; ES -> video memory
        pop     ax                      ; AL = character again
        mov     ah, curAttr             ; AH = colour attribute
        mov     es:[di], ax             ; [Addressing: register indirect]
        inc     curCol
        pop     es
        pop     di
        pop     dx
        pop     ax
        ret
PutCh endp

;------------------------------------------------------------------------------
; PutStr : print the '$'-terminated string at DS:DX with curAttr
;------------------------------------------------------------------------------
PutStr proc
        push    ax
        push    si
        mov     si, dx
ps_next:
        lodsb                           ; AL = [SI], SI++   (string instruction)
        cmp     al, '$'
        je      ps_done
        call    PutCh
        jmp     short ps_next
ps_done:
        pop     si
        pop     ax
        ret
PutStr endp

;------------------------------------------------------------------------------
; PutNum : print unsigned 16-bit number in AX in decimal
;   [CONCEPT: Stack] remainders of /10 come out last-digit-first, so every
;   digit is PUSHed and then POPped to print them in the right order.
;------------------------------------------------------------------------------
PutNum proc
        push    ax
        push    bx
        push    cx
        push    dx
        xor     cx, cx                  ; digit counter
        mov     bx, 10
pn_div:
        xor     dx, dx
        div     bx                      ; AX = AX / 10, DX = remainder
        push    dx                      ; save digit on the stack
        inc     cx
        or      ax, ax
        jnz     pn_div
pn_out:
        pop     dx                      ; digits come back in reverse
        add     dl, '0'
        mov     al, dl
        call    PutCh
        loop    pn_out
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
PutNum endp

;------------------------------------------------------------------------------
; PutDword : print the 32-bit unsigned number DX:AX in decimal (revenue)
;   32-bit / 10 is done with two 16-bit DIVs (high word first).
;------------------------------------------------------------------------------
PutDword proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     bx, 10
        xor     cx, cx
pd_div:
        mov     si, ax                  ; save low word
        mov     ax, dx                  ; high word
        xor     dx, dx
        div     bx                      ; AX = high quotient, DX = remainder
        mov     di, ax                  ; DI = high quotient
        mov     ax, si                  ; low word (DX = carried remainder)
        div     bx                      ; AX = low quotient, DX = remainder
        push    dx                      ; digit
        inc     cx
        mov     dx, di                  ; DX:AX = new quotient
        mov     si, ax
        or      si, dx
        jnz     pd_div
pd_out:
        pop     dx
        add     dl, '0'
        mov     al, dl
        call    PutCh
        loop    pd_out
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
PutDword endp

;------------------------------------------------------------------------------
; FillRect : fill a rectangle with one character + attribute
;   IN : DH = row, DL = col, CH = height, CL = width, AH = attr, AL = char
;   [CONCEPT: String] REP STOSW writes a whole row of cells in one instruction
;------------------------------------------------------------------------------
FillRect proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        push    es
        push    si
        mov     si, ax                  ; SI = attr:char word to store
        mov     ax, VIDSEG
        mov     es, ax
        mov     bh, ch                  ; BH = rows left
fr_row:
        call    RCtoDI                  ; DI = start of this row
        push    cx
        xor     ch, ch                  ; CX = width
        mov     ax, si
        cld
        rep     stosw                   ; store AX CX times, DI += 2 each
        pop     cx
        inc     dh                      ; next row
        dec     bh
        jnz     fr_row
        pop     si
        pop     es
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
FillRect endp

;------------------------------------------------------------------------------
; ShadeRect : turn a rectangle "dark" (shadow) but keep the characters.
;   IN : DH = row, DL = col, CH = height, CL = width
;   [Logical/Addressing] writes only the attribute byte:  ES:[DI+1]
;------------------------------------------------------------------------------
ShadeRect proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        push    es
        mov     ax, VIDSEG
        mov     es, ax
        mov     bh, ch
sr_row:
        call    RCtoDI
        push    cx
        xor     ch, ch
sr_cell:
        mov     byte ptr es:[di+1], 08h ; dark grey on black
        add     di, 2
        loop    sr_cell
        pop     cx
        inc     dh
        dec     bh
        jnz     sr_row
        pop     es
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
ShadeRect endp

;------------------------------------------------------------------------------
; HLine : draw one horizontal border row of the last box (uses boxC / boxW)
;   IN : DH = row, AL = left corner, BL = middle char, BH = right corner
;------------------------------------------------------------------------------
HLine proc
        push    ax
        push    cx
        mov     curRow, dh
        mov     cl, boxC
        mov     curCol, cl
        call    PutCh                   ; left corner
        mov     al, bl
        mov     cl, boxW
        sub     cl, 2
        xor     ch, ch
hl_mid:
        call    PutCh
        loop    hl_mid
        mov     al, bh
        call    PutCh                   ; right corner
        pop     cx
        pop     ax
        ret
HLine endp

;------------------------------------------------------------------------------
; DrawBox : filled box with a double-line border (IBM code page 437)
;   IN : DH = row, DL = col, CH = height, CL = width, AH = attribute
;------------------------------------------------------------------------------
DrawBox proc
        push    ax
        push    bx
        push    cx
        push    dx
        mov     boxR, dh
        mov     boxC, dl
        mov     boxH, ch
        mov     boxW, cl
        mov     curAttr, ah
        mov     al, ' '
        call    FillRect                ; background
        mov     al, 0C9h                ; top-left corner
        mov     bl, 0CDh                ; horizontal bar
        mov     bh, 0BBh                ; top-right corner
        mov     dh, boxR
        call    HLine
        mov     al, 0C8h                ; bottom-left
        mov     bh, 0BCh                ; bottom-right
        mov     dh, boxR
        add     dh, boxH
        dec     dh
        call    HLine
        mov     bl, boxH                ; vertical sides
        sub     bl, 2
        mov     dh, boxR
        inc     dh
db_side:
        mov     curRow, dh
        mov     al, boxC
        mov     curCol, al
        mov     al, 0BAh                ; vertical bar
        call    PutCh
        mov     al, boxC
        add     al, boxW
        dec     al
        mov     curCol, al
        mov     al, 0BAh
        call    PutCh
        inc     dh
        dec     bl
        jnz     db_side
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
DrawBox endp

;------------------------------------------------------------------------------
; ShadowBox : dark shadow on the right and below the last box
;------------------------------------------------------------------------------
ShadowBox proc
        push    cx
        push    dx
        mov     dh, boxR
        inc     dh
        mov     dl, boxC
        add     dl, boxW
        mov     ch, boxH
        mov     cl, 2
        call    ShadeRect               ; right strip
        mov     dh, boxR
        add     dh, boxH
        mov     dl, boxC
        add     dl, 2
        mov     ch, 1
        mov     cl, boxW
        call    ShadeRect               ; bottom strip
        pop     dx
        pop     cx
        ret
ShadowBox endp

;------------------------------------------------------------------------------
; WinOpen : normal window = box + shadow.   IN: DH,DL,CH,CL as for DrawBox
;------------------------------------------------------------------------------
WinOpen proc
        push    ax
        mov     ah, A_BORD
        call    DrawBox
        call    ShadowBox
        pop     ax
        ret
WinOpen endp

;------------------------------------------------------------------------------
; WinTitle : write the title string (DX) into the top border of the last box
;------------------------------------------------------------------------------
WinTitle proc
        push    dx
        mov     curAttr, A_WTTL
        mov     dh, boxR
        mov     dl, boxC
        add     dl, 2
        call    SetPos
        pop     dx
        call    PutStr
        mov     curAttr, A_WIN
        ret
WinTitle endp

;------------------------------------------------------------------------------
; ErrBox : red pop-up with the message in DX, waits for a key
;------------------------------------------------------------------------------
ErrBox proc
        push    ax
        push    cx
        push    dx
        push    dx                      ; keep message pointer
        mov     dh, 9
        mov     dl, 19
        mov     ch, 6
        mov     cl, 42
        mov     ah, A_ERR
        call    DrawBox
        call    ShadowBox
        mov     curAttr, A_ERR
        mov     dh, 11
        mov     dl, 22
        call    SetPos
        pop     dx
        call    PutStr                  ; the message
        mov     dh, 12
        mov     dl, 22
        call    SetPos
        mov     dx, offset msgAnyKey
        call    PutStr
        call    ReadKey
        mov     curAttr, A_WIN
        pop     dx
        pop     cx
        pop     ax
        ret
ErrBox endp

;==============================================================================
;                              KEYBOARD INPUT
;==============================================================================

;------------------------------------------------------------------------------
; ReadKey : wait for a key via BIOS INT 16h.  OUT: AL = ASCII, AH = scan code
;------------------------------------------------------------------------------
ReadKey proc
        xor     ah, ah                  ; AH = 0 : wait for key
        int     16h
        ret
ReadKey endp

CursorOff proc
        push    ax
        push    cx
        mov     ah, 01h
        mov     cx, 2000h               ; bit 5 set = hidden cursor
        int     10h
        pop     cx
        pop     ax
        ret
CursorOff endp

CursorOn proc
        push    ax
        push    cx
        mov     ah, 01h
        mov     cx, 0607h               ; normal underline cursor
        int     10h
        pop     cx
        pop     ax
        ret
CursorOn endp

UpdateCursor proc                       ; put the hardware cursor at curRow/curCol
        push    ax
        push    bx
        push    dx
        mov     ah, 02h
        xor     bh, bh
        mov     dh, curRow
        mov     dl, curCol
        int     10h
        pop     dx
        pop     bx
        pop     ax
        ret
UpdateCursor endp

;------------------------------------------------------------------------------
; InputText : edit a line at the cursor.  DI -> buffer [max][len][text],
;             CL = max characters.  OUT: CL = length, CF = 1 if ESC pressed.
;   BACKSPACE deletes, ENTER accepts.  Printable keys only.
;------------------------------------------------------------------------------
InputText proc
        push    ax
        push    bx
        push    dx
        xor     bx, bx                  ; BX = characters typed so far
        mov     dl, cl                  ; DL = maximum
        call    CursorOn
        call    UpdateCursor
it_loop:
        call    ReadKey
        cmp     al, 27
        je      it_esc
        cmp     al, 13
        je      it_done
        cmp     al, 8
        je      it_back
        cmp     al, 32                  ; printable ASCII only (32..126)
        jb      it_loop
        cmp     al, 126
        ja      it_loop
        cmp     bl, dl                  ; buffer full?
        jae     it_loop
        mov     [di+bx+2], al           ; [Addressing: based-indexed]
        call    PutCh
        inc     bl
        call    UpdateCursor
        jmp     short it_loop
it_back:
        or      bl, bl
        jz      it_loop
        dec     bl
        dec     curCol
        mov     al, ' '
        call    PutCh                   ; erase the character on screen
        dec     curCol
        call    UpdateCursor
        jmp     short it_loop
it_done:
        mov     [di+1], bl              ; store the length
        mov     byte ptr [di+bx+2], '$' ; terminate for later printing
        mov     cl, bl
        clc
        jmp     short it_exit
it_esc:
        stc
it_exit:
        call    CursorOff
        pop     dx
        pop     bx
        pop     ax
        ret
InputText endp

;------------------------------------------------------------------------------
; InputNum : read an unsigned number, CL = max digits.  OUT: AX = value
;            CF = 1 if ESC.   Algorithm: value = value * 10 + digit
;------------------------------------------------------------------------------
InputNum proc
        push    bx
        push    cx
        push    dx
        push    si
        xor     bx, bx                  ; BX = value
        mov     ch, 0                   ; CH = digits typed
        call    CursorOn
        call    UpdateCursor
in_loop:
        call    ReadKey
        cmp     al, 27
        je      in_esc
        cmp     al, 13
        je      in_done
        cmp     al, 8
        je      in_back
        cmp     al, '0'
        jb      in_loop
        cmp     al, '9'
        ja      in_loop
        cmp     ch, cl                  ; too many digits?
        jae     in_loop
        call    PutCh                   ; echo the digit
        sub     al, '0'
        xor     ah, ah
        mov     si, ax                  ; SI = digit
        mov     ax, bx
        mov     dx, 10
        mul     dx                      ; AX = value * 10
        add     ax, si
        mov     bx, ax
        inc     ch
        call    UpdateCursor
        jmp     short in_loop
in_back:
        or      ch, ch
        jz      in_loop
        dec     ch
        mov     ax, bx
        xor     dx, dx
        mov     bx, 10
        div     bx                      ; drop the last digit
        mov     bx, ax
        dec     curCol
        mov     al, ' '
        call    PutCh
        dec     curCol
        call    UpdateCursor
        jmp     short in_loop
in_done:
        mov     ax, bx
        clc
        jmp     short in_exit
in_esc:
        stc
in_exit:
        call    CursorOff
        pop     si
        pop     dx
        pop     cx
        pop     bx
        ret
InputNum endp

;==============================================================================
;                              DRAWING THE SCREEN
;==============================================================================
DrawAll proc
        call    DrawBack
        call    DrawMenu
        call    DrawMap
        call    DrawStats
        call    DrawMsg
        ret
DrawAll endp

;------------------------------------------------------------------------------
; DrawBack : blue desktop, title bar (row 0) and hint bar (row 24)
;------------------------------------------------------------------------------
DrawBack proc
        push    ax
        push    cx
        push    dx
        mov     dh, 0
        mov     dl, 0
        mov     ch, 25
        mov     cl, 80
        mov     ah, A_DESK
        mov     al, ' '
        call    FillRect                ; whole desktop
        mov     ch, 1
        mov     ah, A_TITLE
        call    FillRect                ; title bar (row 0)
        mov     curAttr, A_TITLE
        mov     dh, 0
        mov     dl, 2
        call    SetPos
        mov     dx, offset msgTitle
        call    PutStr
        mov     dh, 0
        mov     dl, 48
        call    SetPos
        mov     dx, offset msgTitle2
        call    PutStr
        mov     dh, 24
        mov     dl, 0
        mov     ch, 1
        mov     cl, 80
        mov     ah, A_WIN
        mov     al, ' '
        call    FillRect                ; hint bar (row 24)
        mov     curAttr, A_WIN
        mov     dh, 24
        mov     dl, 0
        call    SetPos
        mov     dx, offset msgHints
        call    PutStr
        pop     dx
        pop     cx
        pop     ax
        ret
DrawBack endp

;------------------------------------------------------------------------------
; DrawMenu : menu window with the selected item highlighted
;------------------------------------------------------------------------------
DrawMenu proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        mov     dh, 2
        mov     dl, 2
        mov     ch, 11
        mov     cl, 30
        call    WinOpen
        mov     dx, offset ttMenu
        call    WinTitle
        xor     bl, bl                  ; BL = item number 0..6
dm_loop:
        mov     dh, bl
        add     dh, 4                   ; item row = 4 + index
        mov     dl, 3
        mov     ch, 1
        mov     cl, 28
        mov     ah, A_WIN
        cmp     bl, selItem
        jne     dm_attr
        mov     ah, A_SEL               ; selected -> green bar
dm_attr:
        mov     curAttr, ah
        mov     al, ' '
        call    FillRect
        mov     dl, 4
        call    SetPos
        mov     al, bl                  ; [Addressing: based-indexed table]
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     dx, menuText[si]
        call    PutStr
        inc     bl
        cmp     bl, 7
        jb      dm_loop
        mov     curAttr, A_WIN
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
DrawMenu endp

;------------------------------------------------------------------------------
; DrawMap : window with 10 colour tiles (green = vacant, red = occupied)
;------------------------------------------------------------------------------
DrawMap proc
        push    ax
        push    bx
        push    cx
        push    dx
        mov     dh, 2
        mov     dl, 34
        mov     ch, 11
        mov     cl, 44
        call    WinOpen
        mov     dx, offset ttMap
        call    WinTitle
        xor     bx, bx
dmp_loop:
        call    DrawTile                ; BX = room index
        inc     bx
        cmp     bx, NUM_ROOMS
        jb      dmp_loop
        mov     dh, 11                  ; legend
        mov     dl, 36
        mov     ch, 1
        mov     cl, 3
        mov     ah, A_VAC
        mov     al, ' '
        call    FillRect
        mov     dl, 52
        mov     ah, A_OCC
        call    FillRect
        mov     curAttr, A_WIN
        mov     dh, 11
        mov     dl, 40
        call    SetPos
        mov     dx, offset msgVacant
        call    PutStr
        mov     dh, 11
        mov     dl, 56
        call    SetPos
        mov     dx, offset msgOccupied
        call    PutStr
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
DrawMap endp

;------------------------------------------------------------------------------
; DrawTile : draw the 7x3 tile of room BX  (5 tiles per row, 2 rows)
;   column group = BX mod 5, row group = BX div 5  -> DIV by 5
;------------------------------------------------------------------------------
DrawTile proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        mov     ax, bx
        mov     cl, 5
        div     cl                      ; AL = row group, AH = column group
        mov     dl, ah
        mov     cl, 3
        shl     dl, cl                  ; column * 8
        add     dl, 36                  ; DL = tile column
        mov     cl, 2
        shl     al, cl                  ; row group * 4
        add     al, 4
        mov     dh, al                  ; DH = tile row
        mov     ah, A_VAC
        cmp     roomStatus[bx], 0
        je      dt_col
        mov     ah, A_OCC
dt_col: mov     curAttr, ah
        mov     ch, 3
        mov     cl, 7
        mov     al, ' '
        call    FillRect
        inc     dl                      ; 1 space inside the tile
        call    SetPos
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PutNum                  ; room number
        inc     dh
        call    SetPos
        mov     al, roomType[bx]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        push    dx
        mov     dx, typeNameTbl[si]
        call    PutStr                  ; Single / Double / Suite
        pop     dx
        inc     dh
        call    SetPos
        cmp     roomStatus[bx], 0
        jne     dt_name
        mov     dx, offset msgFree
        call    PutStr
        jmp     short dt_end
dt_name:
        call    GetNameOffset           ; SI = BX * 16
        lea     si, guestNames[si]
        mov     cx, 6                   ; show at most 6 letters
dt_nl:  lodsb
        cmp     al, '$'
        je      dt_end
        call    PutCh
        loop    dt_nl
dt_end:
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
DrawTile endp

;------------------------------------------------------------------------------
; DrawStats : bottom window with live occupancy and revenue figures
;------------------------------------------------------------------------------
DrawStats proc
        push    cx
        push    dx
        mov     dh, 14
        mov     dl, 2
        mov     ch, 8
        mov     cl, 76
        call    WinOpen
        mov     dx, offset ttStat
        call    WinTitle
        mov     dh, 16
        mov     dl, 5
        call    StatLines
        pop     dx
        pop     cx
        ret
DrawStats endp

;------------------------------------------------------------------------------
; StatLines : 5 lines (occupied, vacant, % + bar, check-outs, revenue)
;   IN : DH = first row, DL = label column.  Values start at DL + 19.
;------------------------------------------------------------------------------
StatLines proc
        push    ax
        push    bx
        push    cx
        push    dx
        mov     statRow, dh
        mov     statCol, dl
        mov     curAttr, A_WIN
        call    CountOcc                ; AL = occupied rooms
        mov     occCnt, al
        mov     bl, 100                 ; percent = occupied * 100 / NUM_ROOMS
        mul     bl                      ; AX = occupied * 100   [MUL]
        mov     bl, NUM_ROOMS
        div     bl                      ; AL = percent          [DIV]
        mov     pctVal, al

        mov     dh, statRow             ; line 1: occupied
        mov     dl, statCol
        call    SetPos
        mov     dx, offset lbOcc
        call    PutStr
        mov     dh, statRow
        mov     dl, statCol
        add     dl, 19
        call    SetPos
        mov     al, occCnt
        xor     ah, ah
        call    PutNum
        mov     dx, offset msgOf
        call    PutStr

        inc     statRow                 ; line 2: vacant
        mov     dh, statRow
        mov     dl, statCol
        call    SetPos
        mov     dx, offset lbVac
        call    PutStr
        mov     dh, statRow
        mov     dl, statCol
        add     dl, 19
        call    SetPos
        mov     al, NUM_ROOMS
        sub     al, occCnt
        xor     ah, ah
        call    PutNum

        inc     statRow                 ; line 3: percent + bar
        mov     dh, statRow
        mov     dl, statCol
        call    SetPos
        mov     dx, offset lbPct
        call    PutStr
        mov     dh, statRow
        mov     dl, statCol
        add     dl, 19
        mov     ch, 1
        mov     cl, 20
        mov     ah, A_DIM
        mov     al, 0B0h                ; light-shade block = empty bar
        call    FillRect
        mov     cl, occCnt
        shl     cl, 1                   ; 2 cells per room
        mov     ah, 7Ah                 ; bright green on grey
        mov     al, 0DBh                ; full block = filled bar
        call    FillRect
        mov     dh, statRow
        mov     dl, statCol
        add     dl, 41
        call    SetPos
        mov     curAttr, A_WIN
        mov     al, pctVal
        xor     ah, ah
        call    PutNum
        mov     dx, offset msgPct
        call    PutStr

        inc     statRow                 ; line 4: check-outs
        mov     dh, statRow
        mov     dl, statCol
        call    SetPos
        mov     dx, offset lbOut
        call    PutStr
        mov     dh, statRow
        mov     dl, statCol
        add     dl, 19
        call    SetPos
        mov     ax, checkouts
        call    PutNum

        inc     statRow                 ; line 5: revenue (32-bit)
        mov     dh, statRow
        mov     dl, statCol
        call    SetPos
        mov     dx, offset lbRev
        call    PutStr
        mov     dh, statRow
        mov     dl, statCol
        add     dl, 19
        call    SetPos
        mov     dx, offset msgRs
        call    PutStr
        mov     ax, revenueLo
        mov     dx, revenueHi
        call    PutDword

        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
StatLines endp

;------------------------------------------------------------------------------
; DrawMsg : status message line (row 23)
;------------------------------------------------------------------------------
DrawMsg proc
        push    ax
        push    cx
        push    dx
        mov     dh, 23
        mov     dl, 0
        mov     ch, 1
        mov     cl, 80
        mov     ah, A_DESK
        mov     al, ' '
        call    FillRect
        cmp     msgPtr, 0
        je      dmsg_end
        mov     al, msgAttr
        mov     curAttr, al
        mov     dh, 23
        mov     dl, 2
        call    SetPos
        mov     dx, msgPtr
        call    PutStr
        mov     curAttr, A_WIN
dmsg_end:
        pop     dx
        pop     cx
        pop     ax
        ret
DrawMsg endp

;==============================================================================
;                              MENU ACTIONS
;==============================================================================

;------------------------------------------------------------------------------
; BookRoom : pop-up form -> choose type, name, nights -> confirmation bill
;------------------------------------------------------------------------------
BookRoom proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        mov     dh, 5
        mov     dl, 17
        mov     ch, 13
        mov     cl, 46
        call    WinOpen
        mov     dx, offset ttBook
        call    WinTitle
        mov     curAttr, A_WIN
        mov     dh, 7
        mov     dl, 21
        call    SetPos
        mov     dx, offset tType1
        call    PutStr
        mov     dh, 8
        mov     dl, 21
        call    SetPos
        mov     dx, offset tType2
        call    PutStr
        mov     dh, 9
        mov     dl, 21
        call    SetPos
        mov     dx, offset tType3
        call    PutStr
        mov     dh, 15
        mov     dl, 21
        call    SetPos
        mov     curAttr, A_DIM
        mov     dx, offset msgEscHint
        call    PutStr
        mov     curAttr, A_WIN

        mov     dh, 11                  ; --- step 1 : room type -------------
        mov     dl, 21
        call    SetPos
        mov     dx, offset msgAskType
        call    PutStr
        call    ReadKey
        cmp     al, 27
        je      bk_cancel
        cmp     al, '1'
        jb      bk_badtype
        cmp     al, '3'
        ja      bk_badtype
        call    PutCh                   ; echo the chosen digit
        sub     al, '0'                 ; AL = 1..3
        call    FindVacant              ; BX = room index, CF = 1 if none
        jc      bk_full
        mov     bkIdx, bl

        mov     dh, 12                  ; --- step 2 : guest name -------------
        mov     dl, 21
        call    SetPos
        mov     dx, offset msgAskName
        call    PutStr
        mov     dh, 12
        mov     dl, 42
        mov     ch, 1
        mov     cl, 16
        mov     ah, A_FIELD
        mov     al, ' '
        call    FillRect
        mov     curAttr, A_FIELD
        call    SetPos
        mov     di, offset nameBuf
        mov     cl, NAME_LEN-1
        call    InputText
        mov     curAttr, A_WIN
        jc      bk_cancel
        or      cl, cl                  ; empty name?
        jz      bk_noname

        mov     dh, 13                  ; --- step 3 : nights -----------------
        mov     dl, 21
        call    SetPos
        mov     dx, offset msgAskNight
        call    PutStr
        mov     dh, 13
        mov     dl, 42
        mov     ch, 1
        mov     cl, 4
        mov     ah, A_FIELD
        mov     al, ' '
        call    FillRect
        mov     curAttr, A_FIELD
        call    SetPos
        mov     cl, 2
        call    InputNum
        mov     curAttr, A_WIN
        jc      bk_cancel
        cmp     ax, 1                   ; validate 1..MAX_NIGHTS
        jb      bk_badnight
        cmp     ax, MAX_NIGHTS
        ja      bk_badnight

        mov     bl, bkIdx               ; --- store the reservation ----------
        xor     bh, bh
        mov     byte ptr roomStatus[bx], 1
        mov     roomNights[bx], al
        call    StoreName
        call    CalcBill
        mov     si, bx
        shl     si, 1
        mov     ax, billTotal
        mov     roomBill[si], ax
        mov     msgPtr, offset msgBookOK
        mov     dx, offset ttConfirm
        call    ShowBill
        jmp     short bk_end

bk_badtype:
        mov     dx, offset msgBadType
        jmp     short bk_err
bk_full:
        mov     dx, offset msgFull
        jmp     short bk_err
bk_noname:
        mov     dx, offset msgEmpty
        jmp     short bk_err
bk_badnight:
        mov     dx, offset msgBadNight
bk_err: call    ErrBox
        jmp     short bk_end
bk_cancel:
        mov     msgPtr, offset msgAborted
bk_end:
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
BookRoom endp

;------------------------------------------------------------------------------
; AskRoom : prompt in the open window (row 9), read a room number and check
;           that the room is occupied.  OUT: CF = 0, BX = index  |  CF = 1
;           (an error box was already shown, or ESC was pressed)
;------------------------------------------------------------------------------
AskRoom proc
        push    ax
        push    cx
        push    dx
        mov     curAttr, A_WIN
        mov     dh, 9
        mov     dl, 21
        call    SetPos
        mov     dx, offset msgAskRoom
        call    PutStr
        mov     dh, 9
        mov     dl, 44
        mov     ch, 1
        mov     cl, 5
        mov     ah, A_FIELD
        mov     al, ' '
        call    FillRect
        mov     curAttr, A_FIELD
        call    SetPos
        mov     cl, 3
        call    InputNum
        mov     curAttr, A_WIN
        jc      ar_fail                 ; ESC
        sub     ax, ROOM_BASE           ; AX = index (carry if < 101)
        jb      ar_bad
        cmp     ax, NUM_ROOMS
        jae     ar_bad
        mov     bx, ax
        cmp     roomStatus[bx], 1
        jne     ar_vacant
        clc
        jmp     short ar_exit
ar_bad: mov     dx, offset msgBadRoom
        call    ErrBox
        jmp     short ar_fail
ar_vacant:
        mov     dx, offset msgNotOcc
        call    ErrBox
ar_fail:
        stc
ar_exit:
        pop     dx
        pop     cx
        pop     ax
        ret
AskRoom endp

;------------------------------------------------------------------------------
; CancelRoom : ask for a room, confirm with Y/N, free the room
;------------------------------------------------------------------------------
CancelRoom proc
        push    ax
        push    bx
        push    dx
        mov     dh, 7
        mov     dl, 18
        mov     ch, 9
        mov     cl, 44
        call    WinOpen
        mov     dx, offset ttCancel
        call    WinTitle
        call    AskRoom                 ; BX = room index
        jc      cr_cancel
        mov     dh, 11
        mov     dl, 21
        call    SetPos
        mov     dx, offset msgCancelQ
        call    PutStr
        call    GetNameOffset
        lea     dx, guestNames[si]
        call    PutStr                  ; guest name
        mov     dx, offset msgYN
        call    PutStr
        call    ReadKey
        cmp     al, 'y'
        je      cr_do
        cmp     al, 'Y'
        jne     cr_cancel
cr_do:  call    ClearRoom
        mov     msgPtr, offset msgCancelOK
        jmp     short cr_end
cr_cancel:
        mov     msgPtr, offset msgAborted
cr_end:
        pop     dx
        pop     bx
        pop     ax
        ret
CancelRoom endp

;------------------------------------------------------------------------------
; ViewRooms : table of all rooms
;------------------------------------------------------------------------------
ViewRooms proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        mov     dh, 3
        mov     dl, 8
        mov     ch, 17
        mov     cl, 64
        call    WinOpen
        mov     dx, offset ttRooms
        call    WinTitle
        mov     curAttr, A_WTTL
        mov     dh, 5
        mov     dl, 11
        call    SetPos
        mov     dx, offset hdrRooms
        call    PutStr
        mov     curAttr, A_WIN
        mov     dh, 6                   ; separator line
        mov     dl, 11
        call    SetPos
        mov     cx, 56
vr_sep: mov     al, 0C4h                ; horizontal line character
        call    PutCh
        loop    vr_sep
        xor     bx, bx                  ; BX = room index
vr_row:
        mov     curAttr, A_WIN
        mov     dh, bl
        add     dh, 7                   ; row = 7 + index
        mov     dl, 11
        call    SetPos
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PutNum                  ; room number
        mov     dl, 17
        call    SetPos
        mov     al, roomType[bx]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        push    dx
        mov     dx, typeNameTbl[si]
        call    PutStr                  ; type name
        pop     dx
        mov     dl, 25
        call    SetPos
        mov     ax, rateTable[si]
        call    PutNum                  ; rate per night
        mov     dl, 32
        call    SetPos
        cmp     roomStatus[bx], 0
        jne     vr_occ
        mov     curAttr, 72h            ; green text = vacant
        mov     dx, offset msgVacant
        call    PutStr
        mov     curAttr, A_WIN
        mov     dh, bl                  ; PutStr's DX load destroyed DH: reload row
        add     dh, 7
        mov     dl, 43
        call    SetPos
        mov     al, '-'
        call    PutCh
        mov     dl, 51
        call    SetPos
        mov     al, '-'
        call    PutCh
        jmp     short vr_next
vr_occ: mov     curAttr, 74h            ; red text = occupied
        mov     dx, offset msgOccupied
        call    PutStr
        mov     curAttr, A_WIN
        mov     dh, bl                  ; reload row (DX was overwritten)
        add     dh, 7
        mov     dl, 43
        call    SetPos
        mov     al, roomNights[bx]
        xor     ah, ah
        call    PutNum                  ; nights
        mov     dl, 51
        call    SetPos
        call    GetNameOffset
        lea     dx, guestNames[si]
        call    PutStr                  ; guest name
vr_next:
        inc     bx
        cmp     bx, NUM_ROOMS
        jb      vr_row
        mov     curAttr, A_DIM
        mov     dh, 18
        mov     dl, 11
        call    SetPos
        mov     dx, offset msgAnyKey
        call    PutStr
        call    ReadKey
        mov     curAttr, A_WIN
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
ViewRooms endp

;------------------------------------------------------------------------------
; SearchGuest : case-insensitive "starts with" search (string comparison)
;------------------------------------------------------------------------------
SearchGuest proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     dh, 3
        mov     dl, 12
        mov     ch, 18
        mov     cl, 56
        call    WinOpen
        mov     dx, offset ttSearch
        call    WinTitle
        mov     curAttr, A_WIN
        mov     dh, 5
        mov     dl, 15
        call    SetPos
        mov     dx, offset msgAskSrch
        call    PutStr
        mov     dh, 5
        mov     dl, 38
        mov     ch, 1
        mov     cl, 16
        mov     ah, A_FIELD
        mov     al, ' '
        call    FillRect
        mov     curAttr, A_FIELD
        call    SetPos
        mov     di, offset searchBuf
        mov     cl, NAME_LEN-1
        call    InputText
        mov     curAttr, A_WIN
        jc      sg_cancel
        or      cl, cl
        jz      sg_empty
        mov     matchCnt, 0
        xor     bx, bx
sg_room:
        cmp     byte ptr roomStatus[bx], 1
        jne     sg_next                 ; skip vacant rooms
        call    GetNameOffset
        lea     si, guestNames[si]      ; SI -> stored name
        mov     di, offset searchBuf
        add     di, 2                   ; DI -> typed text
        mov     cl, searchBuf[1]
        call    MatchPrefix             ; ZF = 1 if the name starts with it
        jne     sg_next
        mov     dh, matchCnt            ; print one result line
        add     dh, 7
        mov     dl, 15
        call    SetPos
        mov     curAttr, A_WIN
        mov     dx, offset msgRoomWord
        call    PutStr
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PutNum
        mov     al, ' '
        call    PutCh
        mov     al, ' '
        call    PutCh
        call    GetNameOffset
        lea     dx, guestNames[si]
        call    PutStr
        mov     al, ' '
        call    PutCh
        mov     al, '('
        call    PutCh
        mov     al, roomType[bx]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     dx, typeNameTbl[si]
        call    PutStr
        mov     al, ','
        call    PutCh
        mov     al, ' '
        call    PutCh
        mov     al, roomNights[bx]
        xor     ah, ah
        call    PutNum
        mov     dx, offset msgNightWord
        call    PutStr
        inc     matchCnt
sg_next:
        inc     bx
        cmp     bx, NUM_ROOMS
        jb      sg_room
        cmp     matchCnt, 0
        jne     sg_wait
        mov     dh, 7
        mov     dl, 15
        call    SetPos
        mov     dx, offset msgNoMatch
        call    PutStr
sg_wait:
        mov     curAttr, A_DIM
        mov     dh, 19
        mov     dl, 15
        call    SetPos
        mov     dx, offset msgAnyKey
        call    PutStr
        call    ReadKey
        mov     curAttr, A_WIN
        jmp     short sg_end
sg_empty:
        mov     dx, offset msgNoSrch
        call    ErrBox
        jmp     short sg_end
sg_cancel:
        mov     msgPtr, offset msgAborted
sg_end:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
SearchGuest endp

;------------------------------------------------------------------------------
; CheckOut : ask room -> show final bill -> add to revenue (ADD/ADC) -> free
;------------------------------------------------------------------------------
CheckOut proc
        push    ax
        push    bx
        push    cx
        push    dx
        mov     dh, 7
        mov     dl, 18
        mov     ch, 9
        mov     cl, 44
        call    WinOpen
        mov     dx, offset ttCheckout
        call    WinTitle
        call    AskRoom                 ; BX = room index
        jc      co_cancel
        call    CalcBill
        mov     dx, offset ttBill
        call    ShowBill
        mov     ax, billTotal           ; [CONCEPT: Arithmetic] 32-bit sum
        add     revenueLo, ax           ; add low words
        adc     revenueHi, 0            ; + carry into the high word
        inc     checkouts
        call    ClearRoom
        mov     msgPtr, offset msgCheckOK
        jmp     short co_end
co_cancel:
        mov     msgPtr, offset msgAborted
co_end:
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
CheckOut endp

;------------------------------------------------------------------------------
; Report : occupancy and revenue pop-up (re-uses StatLines)
;------------------------------------------------------------------------------
Report proc
        push    ax
        push    cx
        push    dx
        mov     dh, 5
        mov     dl, 14
        mov     ch, 12
        mov     cl, 52
        call    WinOpen
        mov     dx, offset ttReport
        call    WinTitle
        mov     dh, 7
        mov     dl, 17
        call    StatLines
        mov     curAttr, A_DIM
        mov     dh, 14
        mov     dl, 17
        call    SetPos
        mov     dx, offset msgAnyKey
        call    PutStr
        call    ReadKey
        mov     curAttr, A_WIN
        pop     dx
        pop     cx
        pop     ax
        ret
Report endp

;------------------------------------------------------------------------------
; ShowBill : bill window for room BX.  IN: DX = window title.  Waits for a key.
;------------------------------------------------------------------------------
ShowBill proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    dx                      ; keep the title pointer
        call    DrawAll                 ; repaint so the old form window vanishes
        mov     dh, 4
        mov     dl, 18
        mov     ch, 15
        mov     cl, 47
        call    WinOpen
        pop     dx
        call    WinTitle
        mov     curAttr, A_WIN

        mov     dh, 6                   ; Guest
        mov     dl, 21
        call    SetPos
        mov     dx, offset lbGuest
        call    PutStr
        mov     dh, 6
        mov     dl, 34
        call    SetPos
        call    GetNameOffset
        lea     dx, guestNames[si]
        call    PutStr

        mov     dh, 7                   ; Room number + type
        mov     dl, 21
        call    SetPos
        mov     dx, offset lbRoom
        call    PutStr
        mov     dh, 7
        mov     dl, 34
        call    SetPos
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PutNum
        mov     al, ' '
        call    PutCh
        mov     al, '('
        call    PutCh
        mov     al, roomType[bx]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     dx, typeNameTbl[si]
        call    PutStr
        mov     al, ')'
        call    PutCh

        mov     dh, 8                   ; Nights
        mov     dl, 21
        call    SetPos
        mov     dx, offset lbNights
        call    PutStr
        mov     dh, 8
        mov     dl, 34
        call    SetPos
        mov     al, roomNights[bx]
        xor     ah, ah
        call    PutNum

        mov     dh, 9                   ; Rate per night
        mov     dl, 21
        call    SetPos
        mov     dx, offset lbRate
        call    PutStr
        mov     dh, 9
        mov     dl, 34
        call    SetPos
        mov     dx, offset msgRs
        call    PutStr
        mov     ax, rateTable[si]
        call    PutNum

        mov     dh, 10                  ; separator
        mov     dl, 21
        call    SetPos
        mov     cx, 38
sb_l1:  mov     al, 0C4h
        call    PutCh
        loop    sb_l1

        mov     dh, 11                  ; Subtotal
        mov     dl, 21
        call    SetPos
        mov     dx, offset lbSub
        call    PutStr
        mov     dh, 11
        mov     dl, 34
        call    SetPos
        mov     dx, offset msgRs
        call    PutStr
        mov     ax, billSub
        call    PutNum

        mov     dh, 12                  ; Discount
        mov     dl, 21
        call    SetPos
        mov     dx, offset lbDisc
        call    PutStr
        mov     dh, 12
        mov     dl, 34
        call    SetPos
        mov     dx, offset msgRs
        call    PutStr
        mov     ax, billDisc
        call    PutNum
        cmp     billDisc, 0
        je      sb_tax
        mov     dx, offset msgDiscNote
        call    PutStr

sb_tax: mov     dh, 13                  ; Tax
        mov     dl, 21
        call    SetPos
        mov     dx, offset lbTax
        call    PutStr
        mov     dh, 13
        mov     dl, 34
        call    SetPos
        mov     dx, offset msgRs
        call    PutStr
        mov     ax, billTax
        call    PutNum

        mov     dh, 14                  ; separator
        mov     dl, 21
        call    SetPos
        mov     cx, 38
sb_l2:  mov     al, 0C4h
        call    PutCh
        loop    sb_l2

        mov     dh, 15                  ; TOTAL DUE highlighted
        mov     dl, 20
        mov     ch, 1
        mov     cl, 40
        mov     ah, A_SEL
        mov     al, ' '
        call    FillRect
        mov     curAttr, A_SEL
        mov     dl, 21
        call    SetPos
        mov     dx, offset lbTotal
        call    PutStr
        mov     dh, 15
        mov     dl, 34
        call    SetPos
        mov     dx, offset msgRs
        call    PutStr
        mov     ax, billTotal
        call    PutNum

        mov     curAttr, A_DIM
        mov     dh, 17
        mov     dl, 21
        call    SetPos
        mov     dx, offset msgAnyKey
        call    PutStr
        call    ReadKey
        mov     curAttr, A_WIN
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
ShowBill endp

;==============================================================================
;                       DATA-HANDLING PROCEDURES (logic)
;==============================================================================

;------------------------------------------------------------------------------
; CountOcc : AL = number of occupied rooms   (loop + array)
;------------------------------------------------------------------------------
CountOcc proc
        push    bx
        push    cx
        xor     al, al
        xor     bx, bx
        mov     cx, NUM_ROOMS
co_loop:
        add     al, roomStatus[bx]      ; status is 0 or 1 -> simple sum
        inc     bx
        loop    co_loop
        pop     cx
        pop     bx
        ret
CountOcc endp

;------------------------------------------------------------------------------
; FindVacant : first vacant room of type AL.  OUT: BX = index, CF = 1 if none
;------------------------------------------------------------------------------
FindVacant proc
        push    cx
        xor     bx, bx
        mov     cx, NUM_ROOMS
fv_loop:
        cmp     roomType[bx], al
        jne     fv_next
        cmp     byte ptr roomStatus[bx], 0
        je      fv_found
fv_next:
        inc     bx
        loop    fv_loop
        stc
        jmp     short fv_end
fv_found:
        clc
fv_end:
        pop     cx
        ret
FindVacant endp

;------------------------------------------------------------------------------
; CalcBill : bill of room BX -> billSub / billDisc / billTax / billTotal
;   subtotal = rate * nights ; discount = subtotal / 10 if nights >= 7
;   tax = (subtotal - discount) * 5 / 100 ; total = subtotal - discount + tax
;------------------------------------------------------------------------------
CalcBill proc
        push    ax
        push    cx
        push    dx
        push    si
        mov     al, roomType[bx]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     ax, rateTable[si]       ; AX = rate per night
        mov     cl, roomNights[bx]
        xor     ch, ch                  ; CX = nights
        mul     cx                      ; DX:AX = rate * nights
        mov     billSub, ax
        mov     billDisc, 0
        cmp     cl, DISC_NIGHTS
        jb      cb_tax                  ; short stay -> no discount
        xor     dx, dx
        mov     cx, DISC_PCT_DIV
        div     cx                      ; AX = subtotal / 10
        mov     billDisc, ax
cb_tax:
        mov     ax, billSub
        sub     ax, billDisc            ; taxable amount
        mov     cx, TAX_PCT
        mul     cx
        mov     cx, 100
        div     cx                      ; AX = amount * 5 / 100
        mov     billTax, ax
        mov     ax, billSub
        sub     ax, billDisc
        add     ax, billTax
        mov     billTotal, ax
        pop     si
        pop     dx
        pop     cx
        pop     ax
        ret
CalcBill endp

;------------------------------------------------------------------------------
; ClearRoom : make room BX vacant and blank its name (REP STOSB)
;------------------------------------------------------------------------------
ClearRoom proc
        push    ax
        push    cx
        push    di
        push    si
        mov     byte ptr roomStatus[bx], 0
        mov     byte ptr roomNights[bx], 0
        mov     si, bx
        shl     si, 1
        mov     roomBill[si], 0
        call    GetNameOffset
        lea     di, guestNames[si]
        mov     al, '$'
        mov     cx, NAME_LEN
        cld
        rep     stosb                   ; fill the 16-byte slot with '$'
        pop     si
        pop     di
        pop     cx
        pop     ax
        ret
ClearRoom endp

;------------------------------------------------------------------------------
; StoreName : copy nameBuf into the name slot of room BX, capitalise 1st letter
;------------------------------------------------------------------------------
StoreName proc
        push    ax
        push    cx
        push    si
        push    di
        call    GetNameOffset
        lea     di, guestNames[si]
        mov     si, offset nameBuf
        mov     cl, [si+1]              ; [Addressing: based] length typed
        xor     ch, ch
        add     si, 2
        push    di
        cld
        rep     movsb                   ; copy DS:SI -> ES:DI, CX bytes
        mov     byte ptr [di], '$'
        pop     di
        mov     al, [di]
        cmp     al, 'a'
        jb      sn_done
        cmp     al, 'z'
        ja      sn_done
        and     al, 0DFh                ; [Logical] clear bit 5 -> upper case
        mov     [di], al
sn_done:
        pop     di
        pop     si
        pop     cx
        pop     ax
        ret
StoreName endp

;------------------------------------------------------------------------------
; GetNameOffset : SI = BX * 16   (SHL by 4)
;------------------------------------------------------------------------------
GetNameOffset proc
        push    cx
        mov     si, bx
        mov     cl, 4
        shl     si, cl
        pop     cx
        ret
GetNameOffset endp

;------------------------------------------------------------------------------
; MatchPrefix : does stored name DS:SI start with typed text DS:DI ?
;   IN : CL = chars to compare.  OUT: ZF = 1 if it matches (case-insensitive)
;------------------------------------------------------------------------------
MatchPrefix proc
        push    ax
        push    cx
        push    si
        push    di
mp_loop:
        lodsb
        call    ToLower
        mov     ah, al
        mov     al, [di]
        call    ToLower
        inc     di
        cmp     al, ah
        jne     mp_end                  ; ZF = 0 -> mismatch
        dec     cl
        jnz     mp_loop                 ; ends with ZF = 1 -> match
mp_end:
        pop     di
        pop     si
        pop     cx
        pop     ax
        ret
MatchPrefix endp

ToLower proc
        cmp     al, 'A'
        jb      tl_end
        cmp     al, 'Z'
        ja      tl_end
        or      al, 20h                 ; [Logical] set bit 5 -> lower case
tl_end:
        ret
ToLower endp

end main
