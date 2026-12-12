.model small
.stack 200h
NUM_ROOMS    equ 20
NAME_LEN     equ 32
NAME_MAX     equ 24
ROOM_BASE    equ 101
MAX_NIGHTS   equ 10
DISC_NIGHTS  equ 7
DISC_PCT_DIV equ 10
TAX_PCT      equ 5
MAX_RES      equ 40
CAL_DAYS     equ 30
PASS_MAX     equ 12
BASE_YEAR    equ 2000
REP_MAX      equ 8192
CR           equ 13
LF           equ 10

.data
dataStart   label byte
fileSig     db 'HRS1'
passMax     db PASS_MAX
passLen     db 5
passTxt     db 'admin', 11 dup(0)
revenueLo   dw 0
revenueHi   dw 0
checkouts   dw 0
resUsed     db MAX_RES dup(0)
resRoom     db MAX_RES dup(0)
resNights   db MAX_RES dup(0)
resIn       dw MAX_RES dup(0)
resBill     dw MAX_RES dup(0)
resNames    db MAX_RES*NAME_LEN dup('$')
fileSum     dw 0
dataEnd     label byte
DATA_SIZE   equ dataEnd - dataStart

roomType    db 8 dup(1), 8 dup(2), 4 dup(3)
rateTable   dw 2000, 3500, 6000
typeNameTbl dw offset tSingle, offset tDouble, offset tSuite
typeAbbrTbl dw offset aSingle, offset aDouble, offset aSuite
tSingle     db 'Single$'
tDouble     db 'Double$'
tSuite      db 'Suite$'
aSingle     db 'Sgl$'
aDouble     db 'Dbl$'
aSuite      db 'Ste$'
monthDays   db 31,28,31,30,31,30,31,31,30,31,30,31

fileName    db 'HOTEL.DAT',0
rpName      db 'RP000000.TXT',0
fileSigChk  db 'HRS1'

today       dw 0
qIn         dw 0
qOut        dw 0
dYear       dw 0
dMonth      db 0
dDay        db 0
loadStatus  db 1
outMode     db 0
repLen      dw 0
cntOcc      db 0
cntRes      db 0
rmState     db 0
billSub     dw 0
billDisc    dw 0
billTax     dw 0
billTotal   dw 0
matchCnt    db 0
repMode     db 0
bkType      db 0
bkNights    db 0
bkRoom      db 0
firstFree   db 0
freeCnt     db 0
calStart    dw 0
cIn         dw 0
cOut        dw 0
cInit       db 0

nameBuf     db NAME_MAX+1, 0, NAME_MAX+2 dup(0)
searchBuf   db NAME_MAX+1, 0, NAME_MAX+2 dup(0)
dateBuf     db 11, 0, 12 dup(0)
passBuf     db PASS_MAX+1, 0, 16 dup(0)
newPassBuf  db PASS_MAX+1, 0, 16 dup(0)
newPassBuf2 db PASS_MAX+1, 0, 16 dup(0)

rpHead      db 'HOTEL RESERVATION SYSTEM - DAILY REPORT',CR,LF,'$'
rpDate      db 'Date                : $'
rpRule      db '------------------------------------------------------------',CR,LF,'$'
rpOcc       db 'Occupied rooms      : $'
rpVac       db 'Vacant rooms        : $'
rpRsv       db 'Rooms reserved later: $'
rpPct       db 'Occupancy rate      : $'
rpOut       db 'Check-outs done     : $'
rpRev       db 'Revenue collected   : Rs $'
rpNone      db '  (none)',CR,LF,'$'
rpT0        db 'ARRIVALS TODAY',CR,LF,'$'
rpT1        db 'DEPARTURES DUE TODAY',CR,LF,'$'
rpT2        db 'IN-HOUSE GUESTS',CR,LF,'$'
rpT3        db 'UPCOMING RESERVATIONS',CR,LF,'$'
rpTitleTbl  dw offset rpT0, offset rpT1, offset rpT2, offset rpT3
txtOf       db ' of $'
txtPct      db ' %$'
txtRs       db 'Rs $'
txtRoom     db 'Room $'
txtNight    db ' night(s)$'
txtTo       db ' - $'
txtCrlf     db CR,LF,'$'

numBuf      db 6, 0, 8 dup(0)
statusMsg   dw 0
askIdx      db 0
crIdx       dw 0
cellCh      db 0

cBanner1    db '==============================================================',CR,LF,'$'
cBanner2    db '            HOTEL RESERVATION SYSTEM  (Air University)',CR,LF,'$'
cToday      db '  Today: $'
cMenu       db '  1. Book a room',CR,LF
            db '  2. Cancel a reservation',CR,LF
            db '  3. View all rooms',CR,LF
            db '  4. Search guest by name',CR,LF
            db '  5. Check-out and bill',CR,LF
            db '  6. Occupancy and revenue',CR,LF
            db '  7. Booking calendar',CR,LF
            db '  8. Daily report to file',CR,LF
            db '  9. Change password',CR,LF
            db '  0. Exit',CR,LF,CR,LF,'$'
cChoose     db '  Your choice (0-9): $'
cStatLine   db '  Occupied rooms now: $'
cPressKey   db CR,LF,'  Press any key to continue...$'
cLoaded     db 'Saved reservations loaded from HOTEL.DAT.$'
cNewData    db 'No saved data found - starting with an empty hotel.$'
cBadFile    db 'HOTEL.DAT is damaged - started with an empty hotel.$'
cSaveErr    db 'WARNING: could not save HOTEL.DAT (disk full or read-only).$'
cBookOK     db 'Reservation confirmed and saved.$'
cCancelOK   db 'Reservation cancelled and saved.$'
cCheckOK    db 'Check-out complete. Payment received. Data saved.$'
cAborted    db 'Action cancelled.$'
cPassOK     db 'Operator password changed and saved.$'
cBye        db CR,LF,'Thank you for using the Hotel Reservation System. Goodbye!',CR,LF,'$'

cLoginTitle db 'OPERATOR LOGIN',CR,LF,'$'
cAskPass    db '  Password: $'
cAskOld     db '  Current password: $'
cAskNew     db '  New password (max 12): $'
cAskNew2    db '  Repeat new password: $'
cBadPass    db '  Wrong password.',CR,LF,'$'
cLocked     db '  Too many wrong attempts. Program closed.',CR,LF,'$'

cBookTitle  db CR,LF,'  --- BOOK A ROOM ---',CR,LF,CR,LF
            db '  1  Single   Rs 2000 / night',CR,LF
            db '  2  Double   Rs 3500 / night',CR,LF
            db '  3  Suite    Rs 6000 / night',CR,LF,CR,LF,'$'
cAskType    db '  Room type (1-3): $'
cAskName    db '  Guest name (max 24, empty = cancel): $'
cAskDate    db '  Check-in date DD/MM/YYYY (ENTER = today): $'
cAskNights  db '  Nights (1-10): $'
cFreeRooms  db '  Free rooms: $'
cAskPick    db '  Room number (ENTER = automatic): $'
cAskRoom    db '  Room number (101-120): $'
cAskSearch  db '  Name or first letters: $'

eBadType    db '  ERROR: invalid room type.',CR,LF,'$'
eFull       db '  Sorry, no room of that type is free on those dates.',CR,LF,'$'
eBadDate    db '  ERROR: invalid date. Use DD/MM/YYYY (2000-2099).',CR,LF,'$'
ePast       db '  ERROR: check-in date cannot be in the past.',CR,LF,'$'
eBadNight   db '  ERROR: nights must be between 1 and 10.',CR,LF,'$'
eBadRoom    db '  ERROR: invalid room number (101 to 120).',CR,LF,'$'
eWrongType  db '  ERROR: that room is not of the chosen type.',CR,LF,'$'
eTaken      db '  ERROR: that room is already booked on those dates.',CR,LF,'$'
eResFull    db '  ERROR: reservation list is full (40 bookings).',CR,LF,'$'
eNoRes      db '  That room has no reservations.',CR,LF,'$'
eNoGuest    db '  No guest is staying in that room now.',CR,LF,'$'
eNoMatch    db '  No guest found with that name.',CR,LF,'$'
eNoSearch   db '  ERROR: search text cannot be empty.',CR,LF,'$'
eMismatch   db '  ERROR: passwords do not match.',CR,LF,'$'
ePassEmpty  db '  ERROR: new password cannot be empty.',CR,LF,'$'
eRepFail    db '  ERROR: could not write the report file.',CR,LF,'$'

cBillTitle  db CR,LF,'  ---------------- BILL ----------------',CR,LF,'$'
cBillRule   db '  --------------------------------------',CR,LF,'$'
lbGuest     db '  Guest      : $'
lbRoom      db '  Room       : $'
lbStay      db '  Stay       : $'
lbNights    db '  Nights     : $'
lbRate      db '  Rate/night : Rs $'
lbSub       db '  Subtotal   : Rs $'
lbDisc      db '  Discount   : Rs $'
lbTax       db '  Tax (5%)   : Rs $'
lbTotal     db '  TOTAL DUE  : Rs $'

cCancelWho  db '  Reservation of $'
cCancelAsk  db '  Cancel this reservation? (Y/N): $'
cStatTitle  db CR,LF,'  --- OCCUPANCY AND REVENUE ---',CR,LF,CR,LF,'$'
lbOcc       db '  Occupied rooms  : $'
lbVac       db '  Vacant rooms    : $'
lbRsvd      db '  Reserved later  : $'
lbPct       db '  Occupancy       : $'
lbOut       db '  Check-outs done : $'
lbRev       db '  Revenue         : Rs $'
cViewHdr    db '  Room  Type    Rate  Status    Guest                     Check-in    Nts',CR,LF
            db '  --------------------------------------------------------------------',CR,LF,'$'
cVacant     db 'Vacant  $'
cOccupied   db 'Occupied$'
cReserved   db 'Reserved$'
cDash       db '-$'
cSearchHdr  db CR,LF,'  --- SEARCH RESULTS ---',CR,LF,'$'
cDailyOK    db '  Daily report written to: $'
cBytes      db ' bytes saved.',CR,LF,'$'
cCalTitle   db ' BOOKING CALENDAR  $'
cCalKeys    db ' N: next week   P: previous week   H: today   Q: quit$'
cCalLegend  db ' .. free   ## booked (letter = first night of a stay)$'
cRoomHdr    db 'Room $'
loginTry    db 0
tileRes     dw 0
tileState   db 0
.data?
loadBuf     db DATA_SIZE dup(?)
repBuf      db REP_MAX dup(?)
calBuf      db NUM_ROOMS*CAL_DAYS dup(?)

.code

main proc
        mov     ax, @data
        mov     ds, ax
        mov     es, ax
        call    TodaySerial
        call    LoadData
        call    Login
        jc      exit_nosave
        mov     statusMsg, offset cLoaded
        cmp     loadStatus, 0
        je      menu_loop
        mov     statusMsg, offset cNewData
        cmp     loadStatus, 1
        je      menu_loop
        mov     statusMsg, offset cBadFile

menu_loop:
        call    ShowMenu
        call    GetKey
        cmp     al, '0'
        je      exit_prog
        cmp     al, '1'
        jb      menu_loop
        cmp     al, '9'
        ja      menu_loop
        sub     al, '1'
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     statusMsg, 0
        call    ClrScr
        call    word ptr menuTable[si]
        jmp     menu_loop

exit_prog:
        call    SaveData
exit_nosave:
        call    ClrScr
        mov     dx, offset cBye
        call    PutStr
        mov     ax, 4C00h
        int     21h
main endp

menuTable   dw offset BookRoom, offset CancelRoom, offset ViewRooms
            dw offset SearchGuest, offset CheckOut, offset Report
            dw offset Calendar, offset DailyReport, offset ChangePass

ClrScr proc
        push    ax
        mov     ax, 0003h
        int     10h
        pop     ax
        ret
ClrScr endp

GetKey proc
        mov     ah, 08h
        int     21h
        ret
GetKey endp

PauseKey proc
        push    ax
        push    dx
        mov     dx, offset cPressKey
        call    PutStr
        call    GetKey
        call    PutCrlf
        pop     dx
        pop     ax
        ret
PauseKey endp

PutCh proc
        cmp     outMode, 0
        je      pc_dos
        push    bx
        mov     bx, repLen
        cmp     bx, REP_MAX
        jae     pc_skip
        mov     repBuf[bx], al
        inc     repLen
pc_skip:
        pop     bx
        ret
pc_dos: push    ax
        push    dx
        mov     dl, al
        mov     ah, 02h
        int     21h
        pop     dx
        pop     ax
        ret
PutCh endp

AutoSave proc
        push    ax
        call    SaveData
        jnc     as_end
        mov     statusMsg, offset cSaveErr
as_end: pop     ax
        ret
AutoSave endp

ReadLine proc
        push    ax
        push    bx
        push    dx
        mov     ah, 0Ah
        int     21h
        call    PutCrlf
        mov     bx, dx
        mov     cl, [bx+1]
        pop     dx
        pop     bx
        pop     ax
        ret
ReadLine endp

ReadMasked proc
        push    ax
        push    bx
        push    dx
        xor     bx, bx
rm_loop:
        call    GetKey
        cmp     al, 13
        je      rm_done
        cmp     al, 8
        je      rm_back
        cmp     al, 32
        jb      rm_loop
        cmp     al, 126
        ja      rm_loop
        cmp     bl, PASS_MAX
        jae     rm_loop
        mov     [di+bx+2], al
        inc     bl
        mov     al, '*'
        call    PutCh
        jmp     short rm_loop
rm_back:
        or      bl, bl
        jz      rm_loop
        dec     bl
        mov     al, 8
        call    PutCh
        mov     al, ' '
        call    PutCh
        mov     al, 8
        call    PutCh
        jmp     short rm_loop
rm_done:
        mov     [di+1], bl
        mov     byte ptr [di+bx+2], 13
        call    PutCrlf
        pop     dx
        pop     bx
        pop     ax
        ret
ReadMasked endp

ReadNumber proc
        push    cx
        push    dx
        push    si
        mov     dx, offset numBuf
        call    ReadLine
        mov     si, offset numBuf
        mov     cl, [si+1]
        xor     ch, ch
        add     si, 2
        call    NextNum
        pop     si
        pop     dx
        pop     cx
        ret
ReadNumber endp

ShowMenu proc
        push    ax
        push    dx
        call    ClrScr
        mov     dx, offset cBanner1
        call    PutStr
        mov     dx, offset cBanner2
        call    PutStr
        mov     dx, offset cBanner1
        call    PutStr
        mov     dx, offset cToday
        call    PutStr
        call    TodaySerial
        call    PutDate
        call    PutCrlf
        mov     dx, offset cStatLine
        call    PutStr
        call    CountRooms
        mov     al, cntOcc
        xor     ah, ah
        call    PutNum
        mov     al, '/'
        call    PutCh
        mov     ax, NUM_ROOMS
        call    PutNum
        call    PutCrlf
        call    PutCrlf
        mov     dx, offset cMenu
        call    PutStr
        cmp     statusMsg, 0
        je      sm_ask
        mov     al, ' '
        call    PutCh
        call    PutCh
        mov     dx, statusMsg
        call    PutStr
        call    PutCrlf
        call    PutCrlf
sm_ask: mov     dx, offset cChoose
        call    PutStr
        pop     dx
        pop     ax
        ret
ShowMenu endp

Login proc
        push    ax
        push    dx
        push    di
        mov     loginTry, 3
lg_again:
        call    ClrScr
        mov     dx, offset cLoginTitle
        call    PutStr
        call    PutCrlf
        mov     dx, offset cAskPass
        call    PutStr
        mov     di, offset passBuf
        call    ReadMasked
        call    CheckPass
        je      lg_ok
        mov     dx, offset cBadPass
        call    PutStr
        call    PauseKey
        dec     loginTry
        jnz     lg_again
        mov     dx, offset cLocked
        call    PutStr
        stc
        jmp     short lg_end
lg_ok:  clc
lg_end: pop     di
        pop     dx
        pop     ax
        ret
Login endp

ChangePass proc
        push    ax
        push    dx
        push    si
        push    di
        mov     dx, offset cAskOld
        call    PutStr
        mov     di, offset passBuf
        call    ReadMasked
        call    CheckPass
        jne     cp_wrong
        mov     dx, offset cAskNew
        call    PutStr
        mov     di, offset newPassBuf
        call    ReadMasked
        cmp     newPassBuf+1, 0
        je      cp_empty
        mov     dx, offset cAskNew2
        call    PutStr
        mov     di, offset newPassBuf2
        call    ReadMasked
        mov     si, offset newPassBuf
        mov     di, offset newPassBuf2
        call    BufEq
        jne     cp_mismatch
        mov     si, offset newPassBuf
        mov     di, offset passMax
        mov     cx, 18
        cld
        rep     movsb
        mov     statusMsg, offset cPassOK
        call    AutoSave
        jmp     short cp_end
cp_wrong:
        mov     dx, offset cBadPass
        jmp     short cp_err
cp_empty:
        mov     dx, offset ePassEmpty
        jmp     short cp_err
cp_mismatch:
        mov     dx, offset eMismatch
cp_err: call    PutStr
        call    PauseKey
        mov     statusMsg, offset cAborted
cp_end: pop     di
        pop     si
        pop     dx
        pop     ax
        ret
ChangePass endp

Fail proc
        call    PutStr
        call    PauseKey
        mov     statusMsg, offset cAborted
        ret
Fail endp

BookRoom proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        mov     dx, offset cBookTitle
        call    PutStr
        mov     dx, offset cAskType
        call    PutStr
        call    GetKey
        call    PutCh
        call    PutCrlf
        cmp     al, '1'
        jb      bk_badtype
        cmp     al, '3'
        ja      bk_badtype
        sub     al, '0'
        mov     bkType, al

        mov     dx, offset cAskName
        call    PutStr
        mov     dx, offset nameBuf
        call    ReadLine
        or      cl, cl
        jz      bk_cancel

        mov     dx, offset cAskDate
        call    PutStr
        mov     dx, offset dateBuf
        call    ReadLine
        call    ParseDate
        jc      bk_baddate
        cmp     ax, today
        jb      bk_past
        mov     qIn, ax

        mov     dx, offset cAskNights
        call    PutStr
        call    ReadNumber
        jc      bk_badnight
        cmp     ax, 1
        jb      bk_badnight
        cmp     ax, MAX_NIGHTS
        ja      bk_badnight
        mov     bkNights, al
        add     ax, qIn
        mov     qOut, ax

        mov     dx, offset cFreeRooms
        call    PutStr
        call    ListFree
        call    PutCrlf
        cmp     freeCnt, 0
        je      bk_full

        mov     dx, offset cAskPick
        call    PutStr
        call    ReadNumber
        jc      bk_auto
        or      ax, ax
        jz      bk_auto
        sub     ax, ROOM_BASE
        jb      bk_badroom
        cmp     ax, NUM_ROOMS
        jae     bk_badroom
        mov     bx, ax
        mov     al, roomType[bx]
        cmp     al, bkType
        jne     bk_wrongtype
        call    RoomFreeFor
        jc      bk_taken
        jmp     short bk_have
bk_auto:
        mov     bl, firstFree
        xor     bh, bh
bk_have:
        mov     bkRoom, bl
        call    NewResSlot
        jc      bk_resfull
        mov     byte ptr resUsed[bx], 1
        mov     al, bkRoom
        mov     resRoom[bx], al
        mov     al, bkNights
        mov     resNights[bx], al
        mov     si, bx
        shl     si, 1
        mov     ax, qIn
        mov     resIn[si], ax
        call    StoreName
        call    CalcBill
        mov     ax, billTotal
        mov     resBill[si], ax
        call    ShowBill
        mov     statusMsg, offset cBookOK
        call    AutoSave
        jmp     short bk_end

bk_badtype:
        mov     dx, offset eBadType
        jmp     short bk_err
bk_full:
        mov     dx, offset eFull
        jmp     short bk_err
bk_baddate:
        mov     dx, offset eBadDate
        jmp     short bk_err
bk_past:
        mov     dx, offset ePast
        jmp     short bk_err
bk_badnight:
        mov     dx, offset eBadNight
        jmp     short bk_err
bk_badroom:
        mov     dx, offset eBadRoom
        jmp     short bk_err
bk_wrongtype:
        mov     dx, offset eWrongType
        jmp     short bk_err
bk_taken:
        mov     dx, offset eTaken
        jmp     short bk_err
bk_resfull:
        mov     dx, offset eResFull
bk_err: call    Fail
        jmp     short bk_end
bk_cancel:
        mov     statusMsg, offset cAborted
bk_end: pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
BookRoom endp

AskRoom proc
        push    ax
        push    dx
        mov     dx, offset cAskRoom
        call    PutStr
        call    ReadNumber
        jc      ar_bad
        sub     ax, ROOM_BASE
        jb      ar_bad
        cmp     ax, NUM_ROOMS
        jae     ar_bad
        mov     bx, ax
        clc
        jmp     short ar_end
ar_bad: mov     dx, offset eBadRoom
        call    Fail
        stc
ar_end: pop     dx
        pop     ax
        ret
AskRoom endp

ShowBill proc
        push    ax
        push    dx
        push    si
        mov     dx, offset cBillTitle
        call    PutStr
        mov     dx, offset lbGuest
        call    PutStr
        call    GetNameOffset
        lea     dx, resNames[si]
        call    PutStr
        call    PutCrlf
        mov     dx, offset lbRoom
        call    PutStr
        mov     al, resRoom[bx]
        xor     ah, ah
        add     ax, ROOM_BASE
        call    PutNum
        mov     al, ' '
        call    PutCh
        mov     al, '('
        call    PutCh
        call    TypeIdx
        mov     dx, typeNameTbl[si]
        call    PutStr
        mov     al, ')'
        call    PutCh
        call    PutCrlf
        mov     dx, offset lbStay
        call    PutStr
        mov     si, bx
        shl     si, 1
        mov     ax, resIn[si]
        call    PutDate
        mov     dx, offset txtTo
        call    PutStr
        mov     al, resNights[bx]
        xor     ah, ah
        add     ax, resIn[si]
        call    PutDate
        call    PutCrlf
        mov     dx, offset lbNights
        call    PutStr
        mov     al, resNights[bx]
        xor     ah, ah
        call    PutNum
        call    PutCrlf
        mov     dx, offset lbRate
        call    PutStr
        call    TypeIdx
        mov     ax, rateTable[si]
        call    PutNum
        call    PutCrlf
        mov     dx, offset cBillRule
        call    PutStr
        mov     dx, offset lbSub
        call    PutStr
        mov     ax, billSub
        call    PutNum
        call    PutCrlf
        mov     dx, offset lbDisc
        call    PutStr
        mov     ax, billDisc
        call    PutNum
        call    PutCrlf
        mov     dx, offset lbTax
        call    PutStr
        mov     ax, billTax
        call    PutNum
        call    PutCrlf
        mov     dx, offset cBillRule
        call    PutStr
        mov     dx, offset lbTotal
        call    PutStr
        mov     ax, billTotal
        call    PutNum
        call    PutCrlf
        call    PauseKey
        pop     si
        pop     dx
        pop     ax
        ret
ShowBill endp

CancelRoom proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        call    AskRoom
        jc      cr_abort
        mov     askIdx, bl
        mov     matchCnt, 0
        mov     crIdx, 0
cr_loop:
        mov     bx, crIdx
        cmp     bx, MAX_RES
        jae     cr_done
        cmp     byte ptr resUsed[bx], 0
        je      cr_next
        mov     al, resRoom[bx]
        cmp     al, askIdx
        jne     cr_next
        inc     matchCnt
        mov     dx, offset cCancelWho
        call    PutStr
        call    GetNameOffset
        lea     dx, resNames[si]
        call    PutStr
        mov     al, ' '
        call    PutCh
        mov     si, bx
        shl     si, 1
        mov     ax, resIn[si]
        call    PutDate
        mov     dx, offset txtTo
        call    PutStr
        mov     al, resNights[bx]
        xor     ah, ah
        add     ax, resIn[si]
        call    PutDate
        call    PutCrlf
        mov     dx, offset cCancelAsk
        call    PutStr
        call    GetKey
        call    PutCh
        call    PutCrlf
        cmp     al, 'y'
        je      cr_do
        cmp     al, 'Y'
        je      cr_do
        cmp     al, 27
        je      cr_abort
cr_next:
        inc     crIdx
        jmp     cr_loop
cr_do:  mov     bx, crIdx
        call    ClearRes
        mov     statusMsg, offset cCancelOK
        call    AutoSave
        jmp     short cr_end
cr_done:
        cmp     matchCnt, 0
        jne     cr_abort
        mov     dx, offset eNoRes
        call    PutStr
        call    PauseKey
cr_abort:
        mov     statusMsg, offset cAborted
cr_end: pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
CancelRoom endp

ViewRooms proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        mov     dx, offset cViewHdr
        call    PutStr
        xor     bx, bx
vr_row: mov     al, ' '
        call    PutCh
        call    PutCh
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PutNum
        mov     al, ' '
        call    PutCh
        call    PutCh
        mov     al, roomType[bx]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     dx, typeNameTbl[si]
        mov     cl, 8
        call    PutStrPad
        mov     ax, rateTable[si]
        call    PutNum
        mov     al, ' '
        call    PutCh
        call    PutCh
        call    RoomState
        mov     tileState, al
        mov     tileRes, si
        cmp     tileState, 0
        jne     vr_busy
        mov     dx, offset cVacant
        call    PutStr
        mov     al, ' '
        call    PutCh
        call    PutCh
        mov     dx, offset cDash
        call    PutStr
        jmp     short vr_next
vr_busy:
        mov     dx, offset cOccupied
        cmp     tileState, 1
        je      vr_stat
        mov     dx, offset cReserved
vr_stat:
        call    PutStr
        mov     al, ' '
        call    PutCh
        call    PutCh
        push    bx
        mov     bx, tileRes
        call    GetNameOffset
        lea     dx, resNames[si]
        mov     cl, 26
        call    PutStrPad
        mov     si, bx
        shl     si, 1
        mov     ax, resIn[si]
        call    PutDate
        mov     al, ' '
        call    PutCh
        call    PutCh
        mov     al, resNights[bx]
        xor     ah, ah
        call    PutNum
        pop     bx
vr_next:
        call    PutCrlf
        inc     bx
        cmp     bx, NUM_ROOMS
        jb      vr_row
        call    PauseKey
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
ViewRooms endp

SearchGuest proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     dx, offset cAskSearch
        call    PutStr
        mov     dx, offset searchBuf
        call    ReadLine
        or      cl, cl
        jz      sg_empty
        mov     dx, offset cSearchHdr
        call    PutStr
        mov     matchCnt, 0
        xor     bx, bx
sg_res: cmp     byte ptr resUsed[bx], 0
        je      sg_next
        call    GetNameOffset
        lea     si, resNames[si]
        mov     di, offset searchBuf
        add     di, 2
        mov     cl, searchBuf[1]
        call    MatchPrefix
        jne     sg_next
        mov     al, ' '
        call    PutCh
        call    PutCh
        call    PutResLine
        inc     matchCnt
sg_next:
        inc     bx
        cmp     bx, MAX_RES
        jb      sg_res
        cmp     matchCnt, 0
        jne     sg_wait
        mov     dx, offset eNoMatch
        call    PutStr
sg_wait:
        call    PauseKey
        jmp     short sg_end
sg_empty:
        mov     dx, offset eNoSearch
        call    Fail
sg_end: pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
SearchGuest endp

CheckOut proc
        push    ax
        push    bx
        push    dx
        push    si
        call    AskRoom
        jc      co_abort
        call    RoomState
        cmp     al, 1
        jne     co_noguest
        mov     bx, si
        call    CalcBill
        call    ShowBill
        mov     ax, billTotal
        add     revenueLo, ax
        adc     revenueHi, 0
        inc     checkouts
        call    ClearRes
        mov     statusMsg, offset cCheckOK
        call    AutoSave
        jmp     short co_end
co_noguest:
        mov     dx, offset eNoGuest
        call    PutStr
        call    PauseKey
co_abort:
        mov     statusMsg, offset cAborted
co_end: pop     si
        pop     dx
        pop     bx
        pop     ax
        ret
CheckOut endp

Report proc
        push    ax
        push    dx
        mov     dx, offset cStatTitle
        call    PutStr
        call    CountRooms
        mov     dx, offset lbOcc
        call    PutStr
        mov     al, cntOcc
        xor     ah, ah
        call    PutNum
        mov     dx, offset txtOf
        call    PutStr
        mov     ax, NUM_ROOMS
        call    PutNum
        call    PutCrlf
        mov     dx, offset lbVac
        call    PutStr
        mov     al, NUM_ROOMS
        sub     al, cntOcc
        xor     ah, ah
        call    PutNum
        call    PutCrlf
        mov     dx, offset lbRsvd
        call    PutStr
        mov     al, cntRes
        xor     ah, ah
        call    PutNum
        call    PutCrlf
        mov     dx, offset lbPct
        call    PutStr
        mov     al, cntOcc
        mov     dl, 100
        mul     dl
        mov     dl, NUM_ROOMS
        div     dl
        xor     ah, ah
        call    PutNum
        mov     dx, offset txtPct
        call    PutStr
        call    PutCrlf
        mov     dx, offset lbOut
        call    PutStr
        mov     ax, checkouts
        call    PutNum
        call    PutCrlf
        mov     dx, offset lbRev
        call    PutStr
        mov     ax, revenueLo
        mov     dx, revenueHi
        call    PutDword
        call    PutCrlf
        call    PauseKey
        pop     dx
        pop     ax
        ret
Report endp

DailyReport proc
        push    ax
        push    dx
        push    si
        call    TodaySerial
        call    BuildReport
        call    WriteReport
        jc      dr_fail
        mov     dx, offset cDailyOK
        call    PutStr
        mov     si, offset rpName
dr_name:
        lodsb
        or      al, al
        jz      dr_len
        call    PutCh
        jmp     short dr_name
dr_len: mov     al, ' '
        call    PutCh
        mov     ax, repLen
        call    PutNum
        mov     dx, offset cBytes
        call    PutStr
        call    PauseKey
        jmp     short dr_end
dr_fail:
        mov     dx, offset eRepFail
        call    Fail
dr_end: pop     si
        pop     dx
        pop     ax
        ret
DailyReport endp

CalDraw proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        call    ClrScr
        mov     dx, offset cCalTitle
        call    PutStr
        mov     ax, calStart
        call    PutDate
        mov     dx, offset txtTo
        call    PutStr
        mov     ax, calStart
        add     ax, CAL_DAYS-1
        call    PutDate
        call    PutCrlf
        call    FillCalBuf
        mov     dx, offset cRoomHdr
        call    PutStr
        xor     bx, bx
ch_l:   mov     ax, calStart
        add     ax, bx
        call    SerialToDate
        mov     al, dl
        call    Put2
        inc     bx
        cmp     bx, CAL_DAYS
        jb      ch_l
        call    PutCrlf
        xor     bx, bx
cr_room:
        mov     al, ' '
        call    PutCh
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PutNum
        mov     al, ' '
        call    PutCh
        mov     al, bl
        mov     cl, CAL_DAYS
        mul     cl
        mov     si, offset calBuf
        add     si, ax
        xor     di, di
cr_cell:
        mov     al, [si]
        inc     si
        or      al, al
        jnz     cr_busy
        mov     al, '.'
        call    PutCh
        call    PutCh
        jmp     short cr_nx
cr_busy:
        cmp     al, 1
        jne     cr_first
        mov     al, '#'
        call    PutCh
        call    PutCh
        jmp     short cr_nx
cr_first:
        call    PutCh
        mov     al, '#'
        call    PutCh
cr_nx:  inc     di
        cmp     di, CAL_DAYS
        jb      cr_cell
        call    PutCrlf
        inc     bx
        cmp     bx, NUM_ROOMS
        jb      cr_room
        mov     dx, offset cCalLegend
        call    PutStr
        call    PutCrlf
        mov     dx, offset cCalKeys
        call    PutStr
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
CalDraw endp

Calendar proc
        push    ax
        mov     ax, today
        mov     calStart, ax
cal_draw:
        call    CalDraw
cal_key:
        call    GetKey
        cmp     al, 'q'
        je      cal_exit
        cmp     al, 'Q'
        je      cal_exit
        cmp     al, 27
        je      cal_exit
        cmp     al, 'n'
        je      cal_next
        cmp     al, 'N'
        je      cal_next
        cmp     al, 'p'
        je      cal_prev
        cmp     al, 'P'
        je      cal_prev
        cmp     al, 'h'
        je      cal_home
        cmp     al, 'H'
        je      cal_home
        jmp     short cal_key
cal_next:
        mov     ax, calStart
        add     ax, 7
        cmp     ax, 60000
        ja      cal_key
        jmp     short cal_set
cal_prev:
        mov     ax, calStart
        sub     ax, 7
        jnb     cal_set
        xor     ax, ax
        jmp     short cal_set
cal_home:
        mov     ax, today
cal_set:
        mov     calStart, ax
        jmp     cal_draw
cal_exit:
        pop     ax
        ret
Calendar endp
IsLeap proc
        push    ax
        mov     ax, cx
        and     ax, 3
        pop     ax
        ret
IsLeap endp

DaysInMonth proc
        push    bx
        mov     bl, dh
        xor     bh, bh
        mov     al, monthDays[bx-1]
        cmp     dh, 2
        jne     dim_done
        call    IsLeap
        jne     dim_done
        inc     al
dim_done:
        pop     bx
        ret
DaysInMonth endp

DateToSerial proc
        push    bx
        push    cx
        push    dx
        push    si
        mov     dMonth, dh
        mov     dDay, dl
        mov     dYear, cx
        mov     ax, cx
        sub     ax, BASE_YEAR
        mov     si, ax
        mov     bx, 365
        mul     bx
        mov     bx, si
        add     bx, 3
        shr     bx, 1
        shr     bx, 1
        add     ax, bx
        mov     bl, dMonth
        xor     bh, bh
        dec     bx
        mov     cx, bx
        xor     si, si
        jcxz    dts_leap
dts_m:  mov     dl, monthDays[si]
        xor     dh, dh
        add     ax, dx
        inc     si
        loop    dts_m
dts_leap:
        cmp     dMonth, 2
        jbe     dts_day
        mov     cx, dYear
        call    IsLeap
        jne     dts_day
        inc     ax
dts_day:
        mov     dl, dDay
        xor     dh, dh
        dec     dx
        add     ax, dx
        pop     si
        pop     dx
        pop     cx
        pop     bx
        ret
DateToSerial endp

SerialToDate proc
        push    ax
        push    bx
        push    si
        mov     cx, BASE_YEAR
std_y:  mov     bx, 365
        call    IsLeap
        jne     std_y1
        inc     bx
std_y1: cmp     ax, bx
        jb      std_ydone
        sub     ax, bx
        inc     cx
        jmp     short std_y
std_ydone:
        mov     si, ax
        mov     dh, 1
std_m:  call    DaysInMonth
        xor     ah, ah
        cmp     si, ax
        jb      std_mdone
        sub     si, ax
        inc     dh
        jmp     short std_m
std_mdone:
        mov     ax, si
        inc     al
        mov     dl, al
        pop     si
        pop     bx
        pop     ax
        ret
SerialToDate endp

ValidateDate proc
        push    ax
        cmp     cx, BASE_YEAR
        jb      vd_bad
        cmp     cx, BASE_YEAR+99
        ja      vd_bad
        cmp     dh, 1
        jb      vd_bad
        cmp     dh, 12
        ja      vd_bad
        cmp     dl, 1
        jb      vd_bad
        call    DaysInMonth
        cmp     dl, al
        ja      vd_bad
        clc
        jmp     short vd_end
vd_bad: stc
vd_end: pop     ax
        ret
ValidateDate endp

TodaySerial proc
        push    cx
        push    dx
        mov     ah, 2Ah
        int     21h
        cmp     cx, BASE_YEAR
        jae     ts_conv
        xor     ax, ax
        jmp     short ts_store
ts_conv:
        call    DateToSerial
ts_store:
        mov     today, ax
        pop     dx
        pop     cx
        ret
TodaySerial endp

NextNum proc
        push    bx
        push    dx
nn_skip:
        jcxz    nn_fail
        mov     al, [si]
        cmp     al, '0'
        jb      nn_step
        cmp     al, '9'
        jbe     nn_digits
nn_step:
        inc     si
        dec     cx
        jmp     short nn_skip
nn_digits:
        xor     bx, bx
nn_loop:
        jcxz    nn_ok
        mov     al, [si]
        cmp     al, '0'
        jb      nn_ok
        cmp     al, '9'
        ja      nn_ok
        sub     al, '0'
        xor     ah, ah
        push    ax
        mov     ax, bx
        mov     dx, 10
        mul     dx
        pop     dx
        add     ax, dx
        mov     bx, ax
        inc     si
        dec     cx
        cmp     bx, 9999
        ja      nn_fail
        jmp     short nn_loop
nn_ok:  mov     ax, bx
        clc
        jmp     short nn_end
nn_fail:
        stc
nn_end: pop     dx
        pop     bx
        ret
NextNum endp

ParseDate proc
        push    bx
        push    cx
        push    dx
        push    si
        mov     si, offset dateBuf
        mov     cl, [si+1]
        xor     ch, ch
        add     si, 2
        or      cx, cx
        jnz     prd_go
        mov     ax, today
        clc
        jmp     short prd_end
prd_go: call    NextNum
        jc      prd_bad
        mov     dDay, al
        call    NextNum
        jc      prd_bad
        mov     dMonth, al
        call    NextNum
        jc      prd_bad
        cmp     ax, 100
        jae     prd_year
        add     ax, BASE_YEAR
prd_year:
        mov     cx, ax
        mov     dh, dMonth
        mov     dl, dDay
        call    ValidateDate
        jc      prd_bad
        call    DateToSerial
        clc
        jmp     short prd_end
prd_bad:
        stc
prd_end:
        pop     si
        pop     dx
        pop     cx
        pop     bx
        ret
ParseDate endp

Put2 proc
        push    ax
        push    cx
        xor     ah, ah
        mov     cl, 10
        div     cl
        add     al, '0'
        add     ah, '0'
        push    ax
        call    PutCh
        pop     ax
        mov     al, ah
        call    PutCh
        pop     cx
        pop     ax
        ret
Put2 endp

PutDate proc
        push    ax
        push    cx
        push    dx
        call    SerialToDate
        mov     al, dl
        call    Put2
        mov     al, '/'
        call    PutCh
        mov     al, dh
        call    Put2
        mov     al, '/'
        call    PutCh
        mov     ax, cx
        call    PutNum
        pop     dx
        pop     cx
        pop     ax
        ret
PutDate endp

PutCrlf proc
        push    ax
        mov     al, CR
        call    PutCh
        mov     al, LF
        call    PutCh
        pop     ax
        ret
PutCrlf endp

PutStrPad proc
        push    ax
        push    bx
        push    si
        mov     si, dx
        mov     bl, cl
psp_l:  lodsb
        cmp     al, '$'
        je      psp_pad
        or      bl, bl
        jz      psp_l
        call    PutCh
        dec     bl
        jmp     short psp_l
psp_pad:
        or      bl, bl
        jz      psp_end
        mov     al, ' '
        call    PutCh
        dec     bl
        jmp     short psp_pad
psp_end:
        pop     si
        pop     bx
        pop     ax
        ret
PutStrPad endp

GetNameOffset proc
        push    cx
        mov     si, bx
        mov     cl, 5
        shl     si, cl
        pop     cx
        ret
GetNameOffset endp

ToLower proc
        cmp     al, 'A'
        jb      tl_end
        cmp     al, 'Z'
        ja      tl_end
        or      al, 20h
tl_end:
        ret
ToLower endp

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
        jne     mp_end
        dec     cl
        jnz     mp_loop
mp_end:
        pop     di
        pop     si
        pop     cx
        pop     ax
        ret
MatchPrefix endp

BufEq proc
        push    ax
        push    cx
        push    si
        push    di
        mov     al, [si+1]
        cmp     al, [di+1]
        jne     be_end
        xor     ch, ch
        mov     cl, al
        add     si, 2
        add     di, 2
        cld
        repe    cmpsb
be_end: pop     di
        pop     si
        pop     cx
        pop     ax
        ret
BufEq endp

CheckPass proc
        push    si
        push    di
        mov     si, offset passBuf
        mov     di, offset passMax
        call    BufEq
        pop     di
        pop     si
        ret
CheckPass endp

RoomFreeFor proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     dx, bx
        xor     si, si
        xor     di, di
        mov     cx, MAX_RES
rf_l:   cmp     byte ptr resUsed[si], 0
        je      rf_n
        mov     al, resRoom[si]
        cmp     al, dl
        jne     rf_n
        mov     bx, resIn[di]
        mov     al, resNights[si]
        xor     ah, ah
        add     ax, bx
        cmp     bx, qOut
        jae     rf_n
        cmp     qIn, ax
        jae     rf_n
        stc
        jmp     short rf_end
rf_n:   inc     si
        add     di, 2
        loop    rf_l
        clc
rf_end: pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
RoomFreeFor endp

FindFreeRoom proc
        push    cx
        xor     bx, bx
        mov     cx, NUM_ROOMS
ff_l:   cmp     roomType[bx], al
        jne     ff_n
        call    RoomFreeFor
        jnc     ff_found
ff_n:   inc     bx
        loop    ff_l
        stc
        jmp     short ff_end
ff_found:
        clc
ff_end: pop     cx
        ret
FindFreeRoom endp

NewResSlot proc
        push    cx
        xor     bx, bx
        mov     cx, MAX_RES
ns_l:   cmp     byte ptr resUsed[bx], 0
        je      ns_found
        inc     bx
        loop    ns_l
        stc
        jmp     short ns_end
ns_found:
        clc
ns_end: pop     cx
        ret
NewResSlot endp

ClearRes proc
        push    ax
        push    cx
        push    di
        push    si
        mov     byte ptr resUsed[bx], 0
        mov     byte ptr resRoom[bx], 0
        mov     byte ptr resNights[bx], 0
        mov     si, bx
        shl     si, 1
        mov     resIn[si], 0
        mov     resBill[si], 0
        call    GetNameOffset
        lea     di, resNames[si]
        mov     al, '$'
        mov     cx, NAME_LEN
        cld
        rep     stosb
        pop     si
        pop     di
        pop     cx
        pop     ax
        ret
ClearRes endp

StoreName proc
        push    ax
        push    cx
        push    si
        push    di
        mov     si, offset nameBuf
        mov     cl, [si+1]
        xor     ch, ch
        add     si, 2
sn_fix: jcxz    sn_go
        cmp     byte ptr [si], '$'
        jne     sn_nx
        mov     byte ptr [si], '-'
sn_nx:  inc     si
        dec     cx
        jmp     short sn_fix
sn_go:  call    GetNameOffset
        lea     di, resNames[si]
        mov     si, offset nameBuf
        mov     cl, [si+1]
        xor     ch, ch
        add     si, 2
        push    di
        cld
        rep     movsb
        mov     byte ptr [di], '$'
        pop     di
        mov     al, [di]
        cmp     al, 'a'
        jb      sn_done
        cmp     al, 'z'
        ja      sn_done
        and     al, 0DFh
        mov     [di], al
sn_done:
        pop     di
        pop     si
        pop     cx
        pop     ax
        ret
StoreName endp

RoomFirstRes proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        mov     dx, bx
        mov     ax, 0FFFFh
        mov     si, 0FFFFh
        xor     di, di
        mov     cx, MAX_RES
rr_l:   cmp     byte ptr resUsed[di], 0
        je      rr_n
        cmp     resRoom[di], dl
        jne     rr_n
        mov     bx, di
        shl     bx, 1
        mov     bx, resIn[bx]
        cmp     bx, ax
        jae     rr_n
        mov     ax, bx
        mov     si, di
rr_n:   inc     di
        loop    rr_l
        cmp     si, 0FFFFh
        je      rr_none
        clc
        jmp     short rr_end
rr_none:
        stc
rr_end: pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
RoomFirstRes endp

RoomState proc
        push    di
        call    RoomFirstRes
        jc      rs_vacant
        mov     di, si
        shl     di, 1
        mov     ax, resIn[di]
        cmp     ax, today
        ja      rs_later
        mov     al, 1
        jmp     short rs_end
rs_later:
        mov     al, 2
        jmp     short rs_end
rs_vacant:
        xor     al, al
rs_end: pop     di
        ret
RoomState endp

CountRooms proc
        push    ax
        push    bx
        push    cx
        push    si
        mov     cntOcc, 0
        mov     cntRes, 0
        xor     bx, bx
        mov     cx, NUM_ROOMS
cr_l:   call    RoomState
        cmp     al, 1
        jne     cr_2
        inc     cntOcc
        jmp     short cr_n
cr_2:   cmp     al, 2
        jne     cr_n
        inc     cntRes
cr_n:   inc     bx
        loop    cr_l
        pop     si
        pop     cx
        pop     bx
        pop     ax
        ret
CountRooms endp

CalcBill proc
        push    ax
        push    cx
        push    dx
        push    si
        mov     al, resRoom[bx]
        xor     ah, ah
        mov     si, ax
        mov     al, roomType[si]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     ax, rateTable[si]
        mov     cl, resNights[bx]
        xor     ch, ch
        mul     cx
        mov     billSub, ax
        mov     billDisc, 0
        cmp     cl, DISC_NIGHTS
        jb      cb_tax
        xor     dx, dx
        mov     cx, DISC_PCT_DIV
        div     cx
        mov     billDisc, ax
cb_tax: mov     ax, billSub
        sub     ax, billDisc
        mov     cx, TAX_PCT
        mul     cx
        mov     cx, 100
        div     cx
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

SumBytes proc
        push    cx
        push    si
        xor     ax, ax
        push    dx
sb_l:   mov     dl, [si]
        xor     dh, dh
        add     ax, dx
        inc     si
        loop    sb_l
        pop     dx
        pop     si
        pop     cx
        ret
SumBytes endp

WriteFileBuf proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    cx
        xor     cx, cx
        mov     ah, 3Ch
        int     21h
        pop     cx
        jc      wf_fail
        mov     bx, ax
        mov     dx, si
        mov     ah, 40h
        int     21h
        jc      wf_cfail
        cmp     ax, cx
        jne     wf_cfail
        mov     ah, 3Eh
        int     21h
        clc
        jmp     short wf_end
wf_cfail:
        mov     ah, 3Eh
        int     21h
wf_fail:
        stc
wf_end: pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
WriteFileBuf endp

SaveData proc
        push    ax
        push    cx
        push    dx
        push    si
        mov     si, offset dataStart
        mov     cx, DATA_SIZE-2
        call    SumBytes
        mov     fileSum, ax
        mov     dx, offset fileName
        mov     si, offset dataStart
        mov     cx, DATA_SIZE
        call    WriteFileBuf
        pop     si
        pop     dx
        pop     cx
        pop     ax
        ret
SaveData endp

LoadData proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     loadStatus, 1
        mov     dx, offset fileName
        mov     ax, 3D00h
        int     21h
        jc      ld_end
        mov     bx, ax
        mov     loadStatus, 2
        mov     dx, offset loadBuf
        mov     cx, DATA_SIZE
        mov     ah, 3Fh
        int     21h
        mov     si, ax
        pushf
        mov     ah, 3Eh
        int     21h
        popf
        jc      ld_end
        cmp     si, DATA_SIZE
        jne     ld_end
        mov     si, offset loadBuf
        mov     di, offset fileSigChk
        mov     cx, 4
        cld
        repe    cmpsb
        jne     ld_end
        mov     si, offset loadBuf
        mov     cx, DATA_SIZE-2
        call    SumBytes
        cmp     ax, word ptr loadBuf[DATA_SIZE-2]
        jne     ld_end
        mov     si, offset loadBuf
        mov     di, offset dataStart
        mov     cx, DATA_SIZE
        cld
        rep     movsb
        mov     loadStatus, 0
ld_end: pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
LoadData endp

SetTwo proc
        push    ax
        push    cx
        xor     ah, ah
        mov     cl, 10
        div     cl
        add     al, '0'
        add     ah, '0'
        mov     [di], al
        mov     [di+1], ah
        pop     cx
        pop     ax
        ret
SetTwo endp

BuildRpName proc
        push    ax
        push    cx
        push    dx
        push    di
        mov     ax, today
        call    SerialToDate
        sub     cx, BASE_YEAR
        mov     al, cl
        mov     di, offset rpName
        add     di, 2
        call    SetTwo
        mov     al, dh
        add     di, 2
        call    SetTwo
        mov     al, dl
        add     di, 2
        call    SetTwo
        pop     di
        pop     dx
        pop     cx
        pop     ax
        ret
BuildRpName endp

ResMatch proc
        push    ax
        push    cx
        push    dx
        push    si
        mov     si, bx
        shl     si, 1
        mov     ax, resIn[si]
        mov     cl, resNights[bx]
        xor     ch, ch
        add     cx, ax
        cmp     dl, 0
        jne     rm_1
        cmp     ax, today
        je      rm_yes
        jmp     short rm_no
rm_1:   cmp     dl, 1
        jne     rm_2
        cmp     cx, today
        je      rm_yes
        jmp     short rm_no
rm_2:   cmp     dl, 2
        jne     rm_3
        cmp     ax, today
        jbe     rm_yes
        jmp     short rm_no
rm_3:   cmp     ax, today
        ja      rm_yes
rm_no:  stc
        jmp     short rm_end
rm_yes: clc
rm_end: pop     si
        pop     dx
        pop     cx
        pop     ax
        ret
ResMatch endp

PutResLine proc
        push    ax
        push    cx
        push    dx
        push    si
        mov     dx, offset txtRoom
        call    PutStr
        mov     al, resRoom[bx]
        xor     ah, ah
        add     ax, ROOM_BASE
        call    PutNum
        mov     al, ' '
        call    PutCh
        call    PutCh
        call    GetNameOffset
        lea     dx, resNames[si]
        mov     cl, NAME_MAX
        call    PutStrPad
        mov     al, ' '
        call    PutCh
        mov     al, resRoom[bx]
        xor     ah, ah
        mov     si, ax
        mov     al, roomType[si]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     dx, typeNameTbl[si]
        mov     cl, 6
        call    PutStrPad
        mov     al, ' '
        call    PutCh
        mov     si, bx
        shl     si, 1
        mov     ax, resIn[si]
        call    PutDate
        mov     dx, offset txtTo
        call    PutStr
        mov     al, resNights[bx]
        xor     ah, ah
        add     ax, resIn[si]
        call    PutDate
        mov     al, ' '
        call    PutCh
        call    PutCh
        mov     dx, offset txtRs
        call    PutStr
        mov     ax, resBill[si]
        call    PutNum
        call    PutCrlf
        pop     si
        pop     dx
        pop     cx
        pop     ax
        ret
PutResLine endp

BuildReport proc
        push    ax
        push    bx
        push    dx
        push    si
        mov     outMode, 1
        mov     repLen, 0
        mov     dx, offset rpHead
        call    PutStr
        mov     dx, offset rpDate
        call    PutStr
        mov     ax, today
        call    PutDate
        call    PutCrlf
        mov     dx, offset rpRule
        call    PutStr
        call    CountRooms
        mov     dx, offset rpOcc
        call    PutStr
        mov     al, cntOcc
        xor     ah, ah
        call    PutNum
        mov     dx, offset txtOf
        call    PutStr
        mov     ax, NUM_ROOMS
        call    PutNum
        call    PutCrlf
        mov     dx, offset rpVac
        call    PutStr
        mov     al, NUM_ROOMS
        sub     al, cntOcc
        xor     ah, ah
        call    PutNum
        call    PutCrlf
        mov     dx, offset rpRsv
        call    PutStr
        mov     al, cntRes
        xor     ah, ah
        call    PutNum
        call    PutCrlf
        mov     dx, offset rpPct
        call    PutStr
        mov     al, cntOcc
        mov     bl, 100
        mul     bl
        mov     bl, NUM_ROOMS
        div     bl
        xor     ah, ah
        call    PutNum
        mov     dx, offset txtPct
        call    PutStr
        call    PutCrlf
        mov     dx, offset rpOut
        call    PutStr
        mov     ax, checkouts
        call    PutNum
        call    PutCrlf
        mov     dx, offset rpRev
        call    PutStr
        mov     ax, revenueLo
        mov     dx, revenueHi
        call    PutDword
        call    PutCrlf
        call    PutCrlf
        mov     repMode, 0
bp_sec: mov     al, repMode
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     dx, rpTitleTbl[si]
        call    PutStr
        mov     matchCnt, 0
        xor     bx, bx
bp_res: cmp     byte ptr resUsed[bx], 0
        je      bp_nx
        mov     dl, repMode
        call    ResMatch
        jc      bp_nx
        call    PutResLine
        inc     matchCnt
bp_nx:  inc     bx
        cmp     bx, MAX_RES
        jb      bp_res
        cmp     matchCnt, 0
        jne     bp_gap
        mov     dx, offset rpNone
        call    PutStr
bp_gap: call    PutCrlf
        inc     repMode
        cmp     repMode, 4
        jb      bp_sec
        mov     outMode, 0
        pop     si
        pop     dx
        pop     bx
        pop     ax
        ret
BuildReport endp

WriteReport proc
        push    cx
        push    dx
        push    si
        call    BuildRpName
        mov     dx, offset rpName
        mov     si, offset repBuf
        mov     cx, repLen
        call    WriteFileBuf
        pop     si
        pop     dx
        pop     cx
        ret
WriteReport endp

TypeIdx proc
        push    ax
        mov     al, resRoom[bx]
        xor     ah, ah
        mov     si, ax
        mov     al, roomType[si]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        pop     ax
        ret
TypeIdx endp

PutStr proc
        push    ax
        push    si
        mov     si, dx
ps_next:
        lodsb
        cmp     al, '$'
        je      ps_done
        call    PutCh
        jmp     short ps_next
ps_done:
        pop     si
        pop     ax
        ret
PutStr endp

PutNum proc
        push    ax
        push    bx
        push    cx
        push    dx
        xor     cx, cx
        mov     bx, 10
pn_div:
        xor     dx, dx
        div     bx
        push    dx
        inc     cx
        or      ax, ax
        jnz     pn_div
pn_out:
        pop     dx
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
        mov     si, ax
        mov     ax, dx
        xor     dx, dx
        div     bx
        mov     di, ax
        mov     ax, si
        div     bx
        push    dx
        inc     cx
        mov     dx, di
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

ListFree proc
        push    ax
        push    bx
        push    cx
        push    dx
        mov     freeCnt, 0
        xor     bx, bx
        mov     cx, NUM_ROOMS
lf_l:   mov     al, roomType[bx]
        cmp     al, bkType
        jne     lf_n
        call    RoomFreeFor
        jc      lf_n
        cmp     freeCnt, 0
        jne     lf_print
        mov     firstFree, bl
lf_print:
        inc     freeCnt
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PutNum
        mov     al, ' '
        call    PutCh
lf_n:   inc     bx
        loop    lf_l
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
ListFree endp

FillCalBuf proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     di, offset calBuf
        mov     cx, NUM_ROOMS*CAL_DAYS
        xor     al, al
        cld
        rep     stosb
        xor     bx, bx
cd_res: cmp     byte ptr resUsed[bx], 0
        je      cd_nr
        mov     si, bx
        shl     si, 1
        mov     ax, resIn[si]
        mov     cIn, ax
        mov     al, resNights[bx]
        xor     ah, ah
        add     ax, cIn
        mov     cOut, ax
        call    GetNameOffset
        mov     al, resNames[si]
        mov     cInit, al
        mov     al, resRoom[bx]
        mov     cl, CAL_DAYS
        mul     cl
        mov     di, offset calBuf
        add     di, ax
        mov     dx, calStart
        mov     cx, CAL_DAYS
cd_day: cmp     dx, cIn
        jb      cd_skip
        cmp     dx, cOut
        jae     cd_skip
        mov     byte ptr [di], 1
        cmp     dx, cIn
        jne     cd_skip
        mov     al, cInit
        mov     [di], al
cd_skip:
        inc     di
        inc     dx
        loop    cd_day
cd_nr:  inc     bx
        cmp     bx, MAX_RES
        jb      cd_res
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
FillCalBuf endp

end main
