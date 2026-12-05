;==============================================================================
;  PROJECT   : HOTEL RESERVATION SYSTEM
;  COURSE    : CS-226/L  Computer Organization and Assembly Language
;  UNIVERSITY: Air University Islamabad - Dept. of Creative Technologies
;  PROCESSOR : Intel 8086 (16-bit real mode, DOS)
;  SYNTAX    : MASM / TASM / JWasm  (also runs in emu8086 - see README.md)
;
;  FEATURES  : 1) Book a room          4) Search guest by name
;              2) Cancel reservation   5) Check-out and final bill
;              3) View all rooms       6) Occupancy and revenue report
;
;  CONCEPTS DEMONSTRATED (each one is tagged in the comments as [CONCEPT]):
;    * Data types & memory allocation : DB, DW, EQU, DUP, tables, buffers
;    * Addressing modes               : immediate, register, direct, register
;                                       indirect, based, indexed, based-indexed
;    * Arithmetic & logical           : ADD ADC SUB INC DEC MUL DIV AND OR XOR
;                                       TEST SHL NEG CMP
;    * Control flow                   : CMP + Jcc, JMP, LOOP, nested loops
;    * Procedures                     : CALL / RET, parameters in registers
;    * Stack                          : PUSH / POP (save registers, digit
;                                       reversal while printing numbers)
;    * String / array manipulation    : room arrays, REP MOVSB, REP STOSB,
;                                       LODSB, case-insensitive compare
;    * Input / Output                 : DOS INT 21h (AH=01,02,08,09,0A,4C),
;                                       BIOS INT 10h (clear screen)
;==============================================================================

.model small
.stack 100h

;------------------------------------------------------------------------------
; [CONCEPT: Data types & constants]  EQU defines compile-time constants
;------------------------------------------------------------------------------
NUM_ROOMS    equ 10          ; total rooms in the hotel
NAME_LEN     equ 16          ; bytes reserved per guest name (power of 2 -> SHL)
ROOM_BASE    equ 101         ; first room number (rooms 101 .. 110)
MAX_NIGHTS   equ 10          ; longest stay allowed (keeps totals inside 16 bits)
DISC_NIGHTS  equ 7           ; stay >= 7 nights earns a discount
DISC_PCT_DIV equ 10          ; discount = subtotal / 10  (10 %)
TAX_PCT      equ 5           ; service tax percentage
CR           equ 13
LF           equ 10

;==============================================================================
;                               DATA SEGMENT
;==============================================================================
.data

;--- Parallel arrays: element i of every array describes room (ROOM_BASE + i) --
; [CONCEPT: Data types & memory allocation]  DB = byte, DW = word, DUP = repeat
roomStatus  db NUM_ROOMS dup(0)                 ; 0 = vacant, 1 = occupied
roomType    db 1,1,1,1,2,2,2,2,3,3              ; 1 = Single, 2 = Double, 3 = Suite
roomNights  db NUM_ROOMS dup(0)                 ; nights booked
roomBill    dw NUM_ROOMS dup(0)                 ; final amount (16-bit word each)
guestNames  db NUM_ROOMS*NAME_LEN dup('$')      ; 10 slots x 16 bytes, '$'-terminated

;--- Lookup tables ------------------------------------------------------------
rateTable   dw 2000, 3500, 6000                 ; price per night: Single/Double/Suite
typeNameTbl dw offset tSingle, offset tDouble, offset tSuite   ; table of pointers
tSingle     db 'Single$'
tDouble     db 'Double$'
tSuite      db 'Suite$'

;--- Statistics (revenue is 32-bit: low word + high word) ---------------------
revenueLo   dw 0
revenueHi   dw 0
checkouts   dw 0

;--- Bill work area (filled by CalcBill) --------------------------------------
billSub     dw 0
billDisc    dw 0
billTax     dw 0
billTotal   dw 0

;--- DOS buffered-input buffers: [max length][actual length][characters...] ---
nameBuf     db NAME_LEN-1, 0, NAME_LEN dup(0)
searchBuf   db NAME_LEN-1, 0, NAME_LEN dup(0)

;--- Jump table for the main menu (indirect addressing through table) ---------
menuTable   dw offset BookRoom, offset CancelRoom, offset ViewRooms
            dw offset SearchGuest, offset CheckOut, offset Report

;--- Messages ('$' terminates a string for INT 21h / AH=09h) ------------------
msgBanner   db CR,LF
            db '==================================================',CR,LF
            db '           HOTEL RESERVATION SYSTEM',CR,LF
            db '       Air University - COAL Semester Project',CR,LF
            db '==================================================',CR,LF,'$'
msgMenu     db CR,LF
            db '   1. Book a room',CR,LF
            db '   2. Cancel a reservation',CR,LF
            db '   3. View all rooms',CR,LF
            db '   4. Search guest by name',CR,LF
            db '   5. Check-out and final bill',CR,LF
            db '   6. Occupancy and revenue report',CR,LF
            db '   0. Exit',CR,LF,'$'
msgChoice   db CR,LF,'   Enter your choice (0-6): $'
msgBadChoice db CR,LF,'   [!] Invalid choice. Please enter 0 to 6.',CR,LF,'$'
msgPause    db CR,LF,'   Press any key to return to the menu...$'
msgBye      db CR,LF,'   Thank you for using the Hotel Reservation System. Goodbye!',CR,LF,'$'

msgTypes    db CR,LF,'   ROOM TYPES',CR,LF
            db '   1. Single  - Rs 2000 per night',CR,LF
            db '   2. Double  - Rs 3500 per night',CR,LF
            db '   3. Suite   - Rs 6000 per night',CR,LF,'$'
msgAskType  db CR,LF,'   Select room type (1-3): $'
msgBadType  db CR,LF,'   [!] Invalid room type.',CR,LF,'$'
msgFull     db CR,LF,'   [!] Sorry, no vacant room of that type.',CR,LF,'$'
msgAskName  db CR,LF,'   Guest name (max 14 chars): $'
msgEmptyName db CR,LF,'   [!] Name cannot be empty.',CR,LF,'$'
msgAskNights db CR,LF,'   Number of nights (1-10): $'
msgBadNights db CR,LF,'   [!] Nights must be between 1 and 10.',CR,LF,'$'
msgBooked   db CR,LF,'   Reservation CONFIRMED!',CR,LF,'$'

msgAskRoom  db CR,LF,'   Enter room number (101-110): $'
msgBadRoom  db CR,LF,'   [!] Invalid room number.',CR,LF,'$'
msgNotOcc   db CR,LF,'   [!] That room is not currently occupied.',CR,LF,'$'
msgCancelled db CR,LF,'   Reservation cancelled. Room is vacant again.',CR,LF,'$'
msgCheckedOut db CR,LF,'   Check-out complete. Payment received. Room is vacant.',CR,LF,'$'

msgTblHdr   db CR,LF
            db '   Room  Type    Rate   Status    Nights  Guest',CR,LF
            db '   ----  ------  ----   --------  ------  --------------',CR,LF,'$'
msgVacant   db 'VACANT  $'
msgOccupied db 'OCCUPIED$'
msgDash     db '-$'

msgAskSearch db CR,LF,'   Enter name (or first letters) to search: $'
msgNoSearch db CR,LF,'   [!] Search text cannot be empty.',CR,LF,'$'
msgFound    db CR,LF,'   Match found -> Room $'
msgNotFound db CR,LF,'   No guest found with that name.',CR,LF,'$'

msgBillHdr  db CR,LF,'   ------------------ BILL ------------------',CR,LF,'$'
msgBGuest   db '   Guest      : $'
msgBRoom    db '   Room       : $'
msgBNights  db '   Nights     : $'
msgBRate    db '   Rate/night : Rs $'
msgBSub     db '   Subtotal   : Rs $'
msgBDisc    db '   Discount   : Rs $'
msgBDiscNote db '  (10% for 7+ nights)$'
msgBTax     db '   Tax (5%)   : Rs $'
msgBTotal   db '   TOTAL DUE  : Rs $'
msgBLine    db '   ------------------------------------------',CR,LF,'$'

msgRepHdr   db CR,LF,'   ------------- HOTEL REPORT -------------',CR,LF,'$'
msgRepOcc   db '   Occupied rooms      : $'
msgRepVac   db '   Vacant rooms        : $'
msgRepPct   db '   Occupancy rate      : $'
msgRepOut   db '   Completed check-outs: $'
msgRepRev   db '   Revenue collected   : Rs $'
msgOf       db ' of $'
msgPct      db ' %$'
msgOpen     db ' ($'
msgClose    db ')$'

;==============================================================================
;                                CODE SEGMENT
;==============================================================================
.code

;------------------------------------------------------------------------------
; main : program entry, shows the menu and dispatches through a jump table
;------------------------------------------------------------------------------
main proc
        mov     ax, @data               ; [Addressing: immediate] load data seg
        mov     ds, ax                  ; DS -> our data segment
        mov     es, ax                  ; ES = DS (needed by MOVSB / STOSB)

menu_loop:
        call    ClearScreen
        mov     dx, offset msgBanner
        call    PrintStr
        mov     dx, offset msgMenu
        call    PrintStr
        mov     dx, offset msgChoice
        call    PrintStr

        call    ReadKey                 ; AL = key pressed
        call    NewLine

        cmp     al, '0'                 ; [Control flow] range check with CMP/Jcc
        je      exit_prog
        cmp     al, '1'
        jb      bad_choice
        cmp     al, '6'
        ja      bad_choice

        ; [Addressing: indirect/indexed] AL = '1'..'6' -> index 0..5 -> word table
        sub     al, '1'                 ; convert key to 0-based index
        xor     ah, ah                  ; AX = index
        shl     ax, 1                   ; x2 because each table entry is a word
        mov     si, ax
        call    word ptr menuTable[si]  ; call the selected procedure indirectly
        jmp     short wait_key

bad_choice:
        mov     dx, offset msgBadChoice
        call    PrintStr
wait_key:
        call    WaitKey
        jmp     menu_loop

exit_prog:
        mov     dx, offset msgBye
        call    PrintStr
        mov     ax, 4C00h               ; DOS: terminate program, return code 0
        int     21h
main endp

;==============================================================================
;                          MAIN FEATURE PROCEDURES
;==============================================================================

;------------------------------------------------------------------------------
; BookRoom : choose type -> find vacant room -> read guest + nights -> bill
;------------------------------------------------------------------------------
BookRoom proc
        push    ax
        push    bx
        push    cx
        push    dx

        mov     dx, offset msgTypes
        call    PrintStr
        mov     dx, offset msgAskType
        call    PrintStr
        call    ReadKey                 ; AL = '1'..'3'
        call    NewLine
        cmp     al, '1'
        jb      bk_badtype
        cmp     al, '3'
        ja      bk_badtype
        sub     al, '0'                 ; AL = type number 1..3 (ASCII -> value)

        call    FindVacant              ; in: AL = type   out: CF=0,BX=index / CF=1
        jc      bk_full

        push    bx                      ; keep room index safe across input calls
bk_name:
        mov     dx, offset msgAskName
        call    PrintStr
        mov     dx, offset nameBuf
        call    ReadLine                ; fills nameBuf, returns CL = length
        call    NewLine
        or      cl, cl                  ; [Logical] OR sets ZF when CL = 0
        jnz     bk_nights
        mov     dx, offset msgEmptyName
        call    PrintStr
        jmp     bk_name                 ; ask again

bk_nights:
        mov     dx, offset msgAskNights
        call    PrintStr
        call    ReadNumber              ; AX = nights typed
        call    NewLine
        cmp     ax, 1
        jb      bk_badnights
        cmp     ax, MAX_NIGHTS
        ja      bk_badnights

        pop     bx                      ; BX = room index again
        mov     [roomNights+bx], al     ; [Addressing: based/indexed] store nights
        mov     byte ptr roomStatus[bx], 1      ; mark room occupied
        call    StoreName               ; copy name into this room's slot
        call    CalcBill                ; fills billSub/Disc/Tax/Total
        mov     si, bx
        shl     si, 1                   ; word array -> byte offset = index * 2
        mov     ax, billTotal
        mov     roomBill[si], ax        ; remember the amount for check-out

        mov     dx, offset msgBooked
        call    PrintStr
        call    PrintBill               ; show confirmation bill
        jmp     short bk_done

bk_badnights:
        pop     bx                      ; discard saved index (stack balance!)
        mov     dx, offset msgBadNights
        call    PrintStr
        jmp     short bk_done
bk_full:
        mov     dx, offset msgFull
        call    PrintStr
        jmp     short bk_done
bk_badtype:
        mov     dx, offset msgBadType
        call    PrintStr
bk_done:
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
BookRoom endp

;------------------------------------------------------------------------------
; CancelRoom : free an occupied room without payment
;------------------------------------------------------------------------------
CancelRoom proc
        push    bx
        push    dx
        mov     dx, offset msgAskRoom
        call    PrintStr
        call    ReadRoomNo              ; BX = index, CF = 1 if invalid
        jc      cn_done
        cmp     byte ptr roomStatus[bx], 1
        jne     cn_notocc
        call    ClearRoom
        mov     dx, offset msgCancelled
        call    PrintStr
        jmp     short cn_done
cn_notocc:
        mov     dx, offset msgNotOcc
        call    PrintStr
cn_done:
        pop     dx
        pop     bx
        ret
CancelRoom endp

;------------------------------------------------------------------------------
; ViewRooms : print a table of all rooms (loop over the parallel arrays)
;------------------------------------------------------------------------------
ViewRooms proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si

        mov     dx, offset msgTblHdr
        call    PrintStr

        xor     bx, bx                  ; BX = room index 0..9
        mov     cx, NUM_ROOMS           ; CX = rows left to print
vr_loop:
        mov     al, 3
        call    PrintSpaces             ; left margin
        mov     ax, bx
        add     ax, ROOM_BASE           ; room number = index + 101
        call    PrintNum
        mov     al, 3
        call    PrintSpaces

        ; type name and rate  (table lookup: index = type-1, scaled by 2)
        mov     al, roomType[bx]
        dec     al
        xor     ah, ah
        shl     ax, 1                   ; word tables -> offset = index * 2
        mov     si, ax
        mov     dx, typeNameTbl[si]     ; [Addressing: indexed] pointer from table
        call    PrintStr
        mov     al, 2                   ; 2 spaces after the type name, plus one
        cmp     byte ptr roomType[bx], 3
        jne     vr_rate                 ; more because "Suite" is 1 char shorter
        inc     al
vr_rate:
        call    PrintSpaces
        mov     ax, rateTable[si]
        call    PrintNum
        mov     al, 3
        call    PrintSpaces

        ; status, nights, guest
        cmp     byte ptr roomStatus[bx], 0
        jne     vr_occ
        mov     dx, offset msgVacant
        call    PrintStr
        mov     al, 2
        call    PrintSpaces
        mov     dx, offset msgDash      ; nights column shows '-'
        call    PrintStr
        jmp     short vr_next
vr_occ:
        mov     dx, offset msgOccupied
        call    PrintStr
        mov     al, 2
        call    PrintSpaces
        mov     al, roomNights[bx]
        xor     ah, ah
        call    PrintNum
        mov     al, 7                   ; pad: 7 spaces after 1-digit nights,
        cmp     roomNights[bx], 10      ; 6 spaces after the 2-digit "10"
        jb      vr_pad
        dec     al
vr_pad:
        call    PrintSpaces
        call    GetNameOffset           ; SI = BX * NAME_LEN
        lea     dx, guestNames[si]      ; [Addressing: indexed] address of name
        call    PrintStr
vr_next:
        call    NewLine
        inc     bx
        dec     cx
        jz      vr_end                  ; (LOOP would be out of short range)
        jmp     vr_loop
vr_end:
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
ViewRooms endp

;------------------------------------------------------------------------------
; SearchGuest : case-insensitive "starts with" search over all occupied rooms
;------------------------------------------------------------------------------
SearchGuest proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di

        mov     dx, offset msgAskSearch
        call    PrintStr
        mov     dx, offset searchBuf
        call    ReadLine                ; CL = length typed
        call    NewLine
        or      cl, cl
        jnz     sg_start
        mov     dx, offset msgNoSearch
        call    PrintStr
        jmp     sg_done

sg_start:
        xor     bx, bx                  ; BX = room index
        xor     dl, dl                  ; DL = number of matches found
sg_room:
        cmp     byte ptr roomStatus[bx], 1
        jne     sg_next                 ; skip vacant rooms
        call    GetNameOffset
        lea     si, guestNames[si]      ; SI -> stored name
        mov     di, offset searchBuf
        add     di, 2                   ; DI -> first char typed
        call    MatchPrefix             ; CL = length ; ZF=1 if matches
        jne     sg_next
        inc     dl                      ; one more match
        push    dx
        mov     dx, offset msgFound
        call    PrintStr
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PrintNum
        mov     dx, offset msgOpen
        call    PrintStr
        call    GetNameOffset
        lea     dx, guestNames[si]
        call    PrintStr
        mov     dx, offset msgClose
        call    PrintStr
        call    NewLine
        pop     dx
sg_next:
        mov     cl, searchBuf[1]        ; reload length (MatchPrefix uses CL)
        inc     bx
        cmp     bx, NUM_ROOMS
        jb      sg_room
        or      dl, dl                  ; any matches?
        jnz     sg_done
        mov     dx, offset msgNotFound
        call    PrintStr
sg_done:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
SearchGuest endp

;------------------------------------------------------------------------------
; CheckOut : print final bill, add it to revenue (32-bit ADD/ADC), free room
;------------------------------------------------------------------------------
CheckOut proc
        push    ax
        push    bx
        push    dx
        mov     dx, offset msgAskRoom
        call    PrintStr
        call    ReadRoomNo
        jc      co_done
        cmp     byte ptr roomStatus[bx], 1
        jne     co_notocc

        call    CalcBill
        call    PrintBill
        ; [Arithmetic] 32-bit accumulation with ADD then ADC (add with carry)
        mov     ax, billTotal
        add     revenueLo, ax
        adc     revenueHi, 0            ; carry from the low word goes to high word
        inc     checkouts
        call    ClearRoom
        mov     dx, offset msgCheckedOut
        call    PrintStr
        jmp     short co_done
co_notocc:
        mov     dx, offset msgNotOcc
        call    PrintStr
co_done:
        pop     dx
        pop     bx
        pop     ax
        ret
CheckOut endp

;------------------------------------------------------------------------------
; Report : occupancy statistics and 32-bit revenue total
;------------------------------------------------------------------------------
Report proc
        push    ax
        push    bx
        push    cx
        push    dx

        ; count occupied rooms: sum of the 0/1 flags in roomStatus
        xor     bx, bx
        xor     cx, cx
        xor     ax, ax
rp_loop:
        add     al, roomStatus[bx]      ; flag is 0 or 1, so ADD counts rooms
        inc     bx
        cmp     bx, NUM_ROOMS
        jb      rp_loop
        mov     cl, al                  ; CL = occupied count (kept for later)

        mov     dx, offset msgRepHdr
        call    PrintStr

        mov     dx, offset msgRepOcc
        call    PrintStr
        mov     al, cl
        xor     ah, ah
        call    PrintNum
        mov     dx, offset msgOf
        call    PrintStr
        mov     ax, NUM_ROOMS
        call    PrintNum
        call    NewLine

        mov     dx, offset msgRepVac
        call    PrintStr
        mov     ax, NUM_ROOMS
        sub     al, cl                  ; vacant = total - occupied
        call    PrintNum
        call    NewLine

        ; occupancy % = occupied * 100 / total   (MUL then DIV)
        mov     dx, offset msgRepPct
        call    PrintStr
        mov     al, cl
        xor     ah, ah
        mov     bx, 100
        mul     bx                      ; DX:AX = occupied * 100
        mov     bx, NUM_ROOMS
        div     bx                      ; AX = percentage, DX = remainder
        call    PrintNum
        mov     dx, offset msgPct
        call    PrintStr
        call    NewLine

        mov     dx, offset msgRepOut
        call    PrintStr
        mov     ax, checkouts
        call    PrintNum
        call    NewLine

        mov     dx, offset msgRepRev
        call    PrintStr
        mov     ax, revenueLo
        mov     dx, revenueHi
        call    PrintDword              ; DX:AX = 32-bit revenue
        call    NewLine

        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
Report endp

;==============================================================================
;                          HELPER / UTILITY PROCEDURES
;==============================================================================

;------------------------------------------------------------------------------
; FindVacant : search the room array for a vacant room of a given type
;   IN : AL = room type (1..3)
;   OUT: CF = 0 and BX = room index if found, CF = 1 if none available
;------------------------------------------------------------------------------
FindVacant proc
        push    cx
        xor     bx, bx
        mov     cx, NUM_ROOMS
fv_loop:
        cmp     roomType[bx], al        ; right type?
        jne     fv_next
        cmp     byte ptr roomStatus[bx], 0   ; and vacant?
        je      fv_found
fv_next:
        inc     bx
        loop    fv_loop                 ; [Control flow] LOOP decrements CX
        stc                             ; set carry = failure
        jmp     short fv_end
fv_found:
        clc                             ; clear carry = success
fv_end:
        pop     cx
        ret
FindVacant endp

;------------------------------------------------------------------------------
; CalcBill : compute the bill of the room at index BX
;   Uses MUL / DIV / SUB / ADD. Results stored in billSub/Disc/Tax/Total.
;      subtotal = rate * nights
;      discount = subtotal / 10   if nights >= 7, else 0
;      tax      = (subtotal - discount) * 5 / 100
;      total    = subtotal - discount + tax
;------------------------------------------------------------------------------
CalcBill proc
        push    ax
        push    cx
        push    dx
        push    si

        mov     al, roomType[bx]        ; type 1..3
        dec     al                      ; -> 0..2
        xor     ah, ah
        shl     ax, 1                   ; word table -> index * 2
        mov     si, ax
        mov     ax, rateTable[si]       ; AX = rate per night
        mov     cl, roomNights[bx]
        xor     ch, ch                  ; CX = nights
        mul     cx                      ; DX:AX = rate * nights (DX = 0 here)
        mov     billSub, ax

        mov     billDisc, 0             ; [Addressing: direct/immediate]
        cmp     cl, DISC_NIGHTS
        jb      cb_tax                  ; short stay -> no discount
        xor     dx, dx
        mov     cx, DISC_PCT_DIV
        div     cx                      ; AX = subtotal / 10
        mov     billDisc, ax

cb_tax:
        mov     ax, billSub
        sub     ax, billDisc            ; AX = taxable amount
        mov     cx, TAX_PCT
        mul     cx                      ; DX:AX = amount * 5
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
; PrintBill : print the bill for room BX (CalcBill must be called first)
;------------------------------------------------------------------------------
PrintBill proc
        push    ax
        push    dx
        push    si

        mov     dx, offset msgBillHdr
        call    PrintStr

        mov     dx, offset msgBGuest
        call    PrintStr
        call    GetNameOffset
        lea     dx, guestNames[si]
        call    PrintStr
        call    NewLine

        mov     dx, offset msgBRoom
        call    PrintStr
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PrintNum
        mov     dx, offset msgOpen
        call    PrintStr
        mov     al, roomType[bx]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     dx, typeNameTbl[si]
        call    PrintStr
        mov     dx, offset msgClose
        call    PrintStr
        call    NewLine

        mov     dx, offset msgBNights
        call    PrintStr
        mov     al, roomNights[bx]
        xor     ah, ah
        call    PrintNum
        call    NewLine

        mov     dx, offset msgBRate
        call    PrintStr
        mov     ax, rateTable[si]       ; SI still holds the type index
        call    PrintNum
        call    NewLine

        mov     dx, offset msgBLine
        call    PrintStr
        mov     dx, offset msgBSub
        call    PrintStr
        mov     ax, billSub
        call    PrintNum
        call    NewLine

        mov     dx, offset msgBDisc
        call    PrintStr
        mov     ax, billDisc
        call    PrintNum
        cmp     billDisc, 0
        je      pb_notax
        mov     dx, offset msgBDiscNote
        call    PrintStr
pb_notax:
        call    NewLine

        mov     dx, offset msgBTax
        call    PrintStr
        mov     ax, billTax
        call    PrintNum
        call    NewLine

        mov     dx, offset msgBLine
        call    PrintStr
        mov     dx, offset msgBTotal
        call    PrintStr
        mov     ax, billTotal
        call    PrintNum
        call    NewLine

        pop     si
        pop     dx
        pop     ax
        ret
PrintBill endp

;------------------------------------------------------------------------------
; ClearRoom : mark room BX vacant and wipe its data  (REP STOSB demo)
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

        call    GetNameOffset           ; SI = BX * 16
        lea     di, guestNames[si]      ; DI -> this room's name slot
        mov     al, '$'
        mov     cx, NAME_LEN
        cld                             ; direction flag = forward
        rep     stosb                   ; fill the slot with '$' (blank name)

        pop     si
        pop     di
        pop     cx
        pop     ax
        ret
ClearRoom endp

;------------------------------------------------------------------------------
; StoreName : copy nameBuf text into the name slot of room BX and capitalise
;             the first letter (AND 0DFh clears bit 5 : 'a'->'A')
;------------------------------------------------------------------------------
StoreName proc
        push    ax
        push    cx
        push    si
        push    di

        call    GetNameOffset           ; SI = BX * 16
        lea     di, guestNames[si]      ; DI = destination slot
        mov     si, offset nameBuf
        mov     cl, [si+1]              ; [Addressing: based] CL = length typed
        xor     ch, ch
        add     si, 2                   ; SI -> first character
        push    di                      ; remember slot start
        cld
        rep     movsb                   ; copy CX bytes  DS:SI -> ES:DI
        mov     byte ptr [di], '$'      ; [Addressing: register indirect] terminator
        pop     di                      ; DI = slot start again

        mov     al, [di]                ; first letter
        cmp     al, 'a'
        jb      sn_done
        cmp     al, 'z'
        ja      sn_done
        and     al, 0DFh                ; [Logical] force upper case
        mov     [di], al
sn_done:
        pop     di
        pop     si
        pop     cx
        pop     ax
        ret
StoreName endp

;------------------------------------------------------------------------------
; GetNameOffset : SI = BX * NAME_LEN  (SHL by 4 = multiply by 16)
;------------------------------------------------------------------------------
GetNameOffset proc
        push    cx
        mov     si, bx
        mov     cl, 4
        shl     si, cl                  ; 8086 needs the shift count in CL
        pop     cx
        ret
GetNameOffset endp

;------------------------------------------------------------------------------
; MatchPrefix : does the stored name (DS:SI) start with the search text (DS:DI)?
;   IN : SI, DI = strings   CL = number of chars to compare
;   OUT: ZF = 1 if matched, ZF = 0 otherwise   (case-insensitive)
;------------------------------------------------------------------------------
MatchPrefix proc
        push    ax
        push    cx
        push    si
        push    di
mp_loop:
        lodsb                           ; AL = [SI], SI++
        call    ToLower
        mov     ah, al                  ; AH = stored char (lower case)
        mov     al, [di]
        call    ToLower
        inc     di
        cmp     al, ah
        jne     mp_end                  ; ZF = 0 -> mismatch
        dec     cl
        jnz     mp_loop                 ; loop ends with ZF = 1 -> match
mp_end:
        pop     di
        pop     si
        pop     cx
        pop     ax
        ret
MatchPrefix endp

;------------------------------------------------------------------------------
; ToLower : convert the letter in AL to lower case (OR 20h sets bit 5)
;------------------------------------------------------------------------------
ToLower proc
        cmp     al, 'A'
        jb      tl_end
        cmp     al, 'Z'
        ja      tl_end
        or      al, 20h                 ; [Logical] 'A'(41h) -> 'a'(61h)
tl_end:
        ret
ToLower endp

;------------------------------------------------------------------------------
; ReadRoomNo : read a room number 101..110
;   OUT: CF = 0, BX = index 0..9  |  CF = 1 if invalid (message already shown)
;------------------------------------------------------------------------------
ReadRoomNo proc
        push    ax
        push    dx
        call    ReadNumber
        call    NewLine
        sub     ax, ROOM_BASE
        jb      rr_bad                  ; below 101
        cmp     ax, NUM_ROOMS
        jae     rr_bad                  ; above 110
        mov     bx, ax
        clc
        jmp     short rr_end
rr_bad:
        mov     dx, offset msgBadRoom
        call    PrintStr
        stc
rr_end:
        pop     dx
        pop     ax
        ret
ReadRoomNo endp

;==============================================================================
;                          INPUT / OUTPUT PROCEDURES
;==============================================================================

;------------------------------------------------------------------------------
; PrintSpaces : print AL blank characters (used to align table columns)
;------------------------------------------------------------------------------
PrintSpaces proc
        push    ax
        push    cx
        push    dx
        mov     cl, al
        xor     ch, ch                  ; CX = how many spaces
        jcxz    ps_end                  ; nothing to do when AL = 0
        mov     ah, 02h
        mov     dl, ' '
ps_loop:
        int     21h
        loop    ps_loop
ps_end:
        pop     dx
        pop     cx
        pop     ax
        ret
PrintSpaces endp

;------------------------------------------------------------------------------
; PrintStr : print the '$'-terminated string at DS:DX   (INT 21h, AH = 09h)
;------------------------------------------------------------------------------
PrintStr proc
        push    ax
        mov     ah, 09h
        int     21h
        pop     ax
        ret
PrintStr endp

;------------------------------------------------------------------------------
; NewLine : print carriage return + line feed
;------------------------------------------------------------------------------
NewLine proc
        push    ax
        push    dx
        mov     ah, 02h                 ; DOS: print character in DL
        mov     dl, CR
        int     21h
        mov     dl, LF
        int     21h
        pop     dx
        pop     ax
        ret
NewLine endp

;------------------------------------------------------------------------------
; ReadKey : wait for one key with echo, returns it in AL   (INT 21h, AH = 01h)
;------------------------------------------------------------------------------
ReadKey proc
        mov     ah, 01h
        int     21h
        ret
ReadKey endp

;------------------------------------------------------------------------------
; WaitKey : wait for any key without echo                    (INT 21h, AH = 08h)
;------------------------------------------------------------------------------
WaitKey proc
        push    ax
        push    dx
        mov     dx, offset msgPause
        call    PrintStr
        mov     ah, 08h
        int     21h
        pop     dx
        pop     ax
        ret
WaitKey endp

;------------------------------------------------------------------------------
; ClearScreen : scroll the whole window up (BIOS INT 10h, AH = 06h) and home
;------------------------------------------------------------------------------
ClearScreen proc
        push    ax
        push    bx
        push    cx
        push    dx
        mov     ax, 0600h               ; AH=06 scroll up, AL=0 -> clear all
        mov     bh, 07h                 ; attribute: light grey on black
        xor     cx, cx                  ; top-left = (0,0)
        mov     dx, 184Fh               ; bottom-right = (row 24, col 79)
        int     10h
        mov     ah, 02h                 ; set cursor position
        xor     bh, bh                  ; page 0
        xor     dx, dx                  ; row 0, col 0
        int     10h
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
ClearScreen endp

;------------------------------------------------------------------------------
; ReadLine : buffered keyboard input (INT 21h, AH = 0Ah)
;   IN : DX = buffer ([max][len][data..])
;   OUT: CL = number of characters typed; data is '$'-terminated
;------------------------------------------------------------------------------
ReadLine proc
        push    ax
        push    bx
        push    si
        mov     ah, 0Ah
        int     21h
        mov     si, dx
        mov     bl, [si+1]              ; actual length typed
        xor     bh, bh
        mov     byte ptr [si+bx+2], '$' ; [Addressing: based-indexed] terminate
        mov     cl, bl                  ; return length in CL
        pop     si
        pop     bx
        pop     ax
        ret
ReadLine endp

;------------------------------------------------------------------------------
; ReadNumber : read an unsigned decimal number (digits then Enter)
;   OUT: AX = value.  Non-digit keys are ignored.  Input is capped to 16 bits.
;   Algorithm: acc = acc * 10 + digit
;------------------------------------------------------------------------------
ReadNumber proc
        push    bx
        push    cx
        push    dx
        xor     bx, bx                  ; BX = accumulator = 0
rn_loop:
        mov     ah, 01h
        int     21h                     ; AL = key
        cmp     al, CR
        je      rn_done                 ; Enter ends the number
        cmp     al, '0'
        jb      rn_loop                 ; ignore non-digits
        cmp     al, '9'
        ja      rn_loop
        cmp     bx, 6553                ; would acc*10 overflow 65535 ?
        ja      rn_loop
        sub     al, '0'                 ; ASCII -> 0..9
        xor     ah, ah
        mov     cx, ax                  ; CX = digit
        mov     ax, bx
        mov     dx, 10
        mul     dx                      ; AX = acc * 10
        add     ax, cx                  ; + digit
        mov     bx, ax
        jmp     rn_loop
rn_done:
        mov     ax, bx
        pop     dx
        pop     cx
        pop     bx
        ret
ReadNumber endp

;------------------------------------------------------------------------------
; PrintNum : print the unsigned 16-bit number in AX in decimal
;   [CONCEPT: Stack] digits come out last-first (remainders of /10), so each
;   one is PUSHed, then POPped to print them in the correct order.
;------------------------------------------------------------------------------
PrintNum proc
        push    ax
        push    bx
        push    cx
        push    dx
        xor     cx, cx                  ; CX = digit counter
        mov     bx, 10
pn_div:
        xor     dx, dx                  ; DX:AX / 10 -> AX = quotient, DX = digit
        div     bx
        push    dx                      ; save digit
        inc     cx
        or      ax, ax                  ; quotient zero ?
        jnz     pn_div
pn_out:
        pop     dx                      ; most significant digit first
        add     dl, '0'                 ; value -> ASCII
        mov     ah, 02h
        int     21h
        loop    pn_out
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
PrintNum endp

;------------------------------------------------------------------------------
; PrintDword : print the unsigned 32-bit number in DX:AX in decimal
;   A 32-bit / 16-bit division is done in two steps: first the high word,
;   then (remainder:low word) so the quotient never overflows.
;------------------------------------------------------------------------------
PrintDword proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        xor     cx, cx                  ; digit counter
        mov     bx, 10
pd_loop:
        mov     si, ax                  ; SI = low word
        mov     ax, dx                  ; AX = high word
        xor     dx, dx
        div     bx                      ; AX = high quotient, DX = remainder
        xchg    ax, si                  ; AX = low word, SI = high quotient
        div     bx                      ; (remainder:low)/10 -> AX = low quotient
        push    dx                      ; DX = digit (final remainder)
        inc     cx
        mov     dx, si                  ; DX:AX = new 32-bit quotient
        mov     si, ax
        or      si, dx                  ; both words zero ?
        jnz     pd_loop
pd_out:
        pop     dx
        add     dl, '0'
        mov     ah, 02h
        int     21h
        loop    pd_out
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
PrintDword endp

        end     main
