.model small
.stack 200h

VIDSEG       equ 0B800h
A_DESK       equ 17h
A_TITLE      equ 3Fh
A_WIN        equ 70h
A_BORD       equ 7Fh
A_WTTL       equ 71h
A_SEL        equ 2Fh
A_VAC        equ 2Fh
A_OCC        equ 4Fh
A_RSV        equ 6Fh
A_ERR        equ 4Fh
A_FIELD      equ 1Fh
A_MSG        equ 1Eh
A_DIM        equ 78h
FC           equ 37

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

curRow      db 0
curCol      db 0
curAttr     db A_WIN
boxR        db 0
boxC        db 0
boxH        db 0
boxW        db 0
selItem     db 0
msgPtr      dw 0
msgAttr     db A_MSG
statRow     db 0
statCol     db 0
pctVal      db 0
inMask      db 0
mouseOn     db 0
lastBtn     db 0
loginTry    db 0
tileRes     dw 0
tileState   db 0
crIdx       dw 0
askRoomIdx  db 0
pageNo      db 0
rowNo       db 0

menuTable   dw offset BookRoom, offset CancelRoom, offset ViewRooms
            dw offset SearchGuest, offset CheckOut, offset Report
            dw offset Calendar, offset DailyReport, offset ChangePass

menuText    dw offset mn1, offset mn2, offset mn3, offset mn4, offset mn5
            dw offset mn6, offset mn7, offset mn8, offset mn9, offset mn0
mn1 db '1  Book a room$'
mn2 db '2  Cancel a reservation$'
mn3 db '3  View all rooms$'
mn4 db '4  Search guest by name$'
mn5 db '5  Check-out and bill$'
mn6 db '6  Occupancy and revenue$'
mn7 db '7  Booking calendar$'
mn8 db '8  Daily report to file$'
mn9 db '9  Change password$'
mn0 db '0  Exit$'

msgTitle    db 'HOTEL RESERVATION SYSTEM$'
msgTitle2   db 'Air University - COAL Project$'
msgToday    db 'Today: $'
msgHints    db ' UP/DOWN/mouse: select  ENTER/click: open  1-9: shortcut  0 / ESC: exit$'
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
ttLogin     db ' OPERATOR LOGIN $'
ttPass      db ' CHANGE PASSWORD $'
ttDaily     db ' DAILY REPORT $'
ttCal       db ' BOOKING CALENDAR $'

msgVacant   db 'Vacant$'
msgOccupied db 'Occupied$'
msgReserved db 'Reserved$'
msgFree     db 'FREE$'
msgWelcome  db 'Welcome! Choose an option from the menu.$'
msgLoaded   db 'Saved reservations loaded from HOTEL.DAT.$'
msgNewData  db 'No saved data found - starting with an empty hotel.$'
msgBadFile  db 'HOTEL.DAT is damaged - started with an empty hotel.$'
msgSaveErr  db 'WARNING: could not save HOTEL.DAT (disk full or read-only).$'
msgBookOK   db 'Reservation confirmed and saved. The room map has been updated.$'
msgCancelOK db 'Reservation cancelled and saved.$'
msgCheckOK  db 'Check-out complete. Payment received. Data saved.$'
msgAborted  db 'Action cancelled.$'
msgPassOK   db 'Operator password changed and saved.$'
msgBye      db 'Thank you for using the Hotel Reservation System. Goodbye!',13,10,'$'

tType1      db '1   Single    Rs 2000 / night$'
tType2      db '2   Double    Rs 3500 / night$'
tType3      db '3   Suite     Rs 6000 / night$'
msgAskType  db 'Select room type (1-3):$'
msgAskName  db 'Guest name (max 24):$'
msgAskDate  db 'Check-in (DD/MM/YYYY):$'
msgAskNight db 'Nights (1-10):$'
msgFreeRms  db 'Free rooms:$'
msgAskPick  db 'Room (ENTER = auto):$'
msgEscHint  db 'ENTER on the date = today        ESC = cancel$'
msgAskRoom  db 'Room number (101-120):$'
msgAskSrch  db 'Name or first letters:$'
msgAskPass  db 'Password:$'
msgAskOld   db 'Current password:$'
msgAskNew   db 'New password (max 12):$'
msgAskNew2  db 'Repeat new password:$'

msgBadType  db 'Invalid room type. Choose 1, 2 or 3.$'
msgFull     db 'No room of that type is free on those dates.$'
msgEmpty    db 'Name cannot be empty.$'
msgBadDate  db 'Invalid date. Use DD/MM/YYYY (2000-2099).$'
msgPastDate db 'Check-in date cannot be in the past.$'
msgBadNight db 'Nights must be between 1 and 10.$'
msgBadRoom  db 'Invalid room number (101 to 120).$'
msgWrongTyp db 'That room is not of the chosen type.$'
msgTaken    db 'That room is already booked on those dates.$'
msgResFull  db 'Reservation list is full (40 bookings).$'
msgNoRes    db 'That room has no reservations.$'
msgNoGuest  db 'No guest is staying in that room now.$'
msgNoSrch   db 'Search text cannot be empty.$'
msgBadPass  db 'Wrong password.$'
msgLocked   db 'Too many wrong attempts. Program closed.$'
msgNoMatch2 db 'Passwords do not match.$'
msgPassEmp  db 'New password cannot be empty.$'
msgRepFail  db 'Could not write the report file.$'
msgAnyKey   db 'Press any key...$'
msgNoMatch  db 'No guest found with that name.$'

lbGuest     db 'Guest      :$'
lbRoom      db 'Room       :$'
lbStay      db 'Stay       :$'
lbNights    db 'Nights     :$'
lbRate      db 'Rate/night :$'
lbSub       db 'Subtotal   :$'
lbDisc      db 'Discount   :$'
lbTax       db 'Tax (5%)   :$'
lbTotal     db 'TOTAL DUE  :$'
msgDiscNote db '  (10% for 7+ nights)$'
msgRs       db 'Rs $'
msgOf       db ' of 20$'
msgPct      db ' %$'

lbOcc       db 'Occupied rooms  :$'
lbVac       db 'Vacant rooms    :$'
lbPct       db 'Occupancy       :$'
lbOut       db 'Check-outs done :$'
lbRev       db 'Revenue (Rs)    :$'

msgRoomWord  db 'Room $'
msgNightWord db ' night(s)$'
hdrRooms     db 'Room  Type    Rate  Status    Guest                     Check-in   Nts$'
msgPage      db ' Page $'
msgPageKeys  db '   ENTER: next page   ESC: close$'
msgCancelWho db 'Reservation of $'
msgCancelAsk db 'Cancel this reservation? (Y/N)$'
msgCalFrom   db ' BOOKING CALENDAR   $'
msgCalKeys   db 'LEFT/RIGHT: week  PGUP/PGDN: month  HOME: today  ESC: close$'
msgCalFree   db ' Free $'
msgCalBook   db ' Booked $'
msgRepSaved  db 'Daily report written to:$'
msgRepBytes  db ' bytes saved.$'
msgLegVac    db 'Vacant$'
msgLegOcc    db 'Occupied$'
msgLegRsv    db 'Reserved$'
cellCh      db 0
txtRoomHdr  db 'Room$'
txtLegFree  db 'Free$'
txtLegBook  db 'Booked$'
.data?
loadBuf     db DATA_SIZE dup(?)
repBuf      db REP_MAX dup(?)
calBuf      db NUM_ROOMS*CAL_DAYS dup(?)

.code

main proc
        mov     ax, @data
        mov     ds, ax
        mov     es, ax
        mov     ax, 0003h
        int     10h
        call    CursorOff
        call    MouseInit
        call    TodaySerial
        call    LoadData
        call    Login
        jc      exit_nosave
        mov     selItem, 0
        mov     msgAttr, A_MSG
        mov     msgPtr, offset msgLoaded
        cmp     loadStatus, 0
        je      mn_msg
        mov     msgPtr, offset msgNewData
        cmp     loadStatus, 1
        je      mn_msg
        mov     msgPtr, offset msgBadFile
        mov     msgAttr, A_ERR
mn_msg: call    DrawAll

key_loop:
        call    WaitEvent
        mov     msgPtr, 0
        mov     msgAttr, A_MSG
        jc      k_click
        cmp     al, 0
        jne     k_ascii
        cmp     ah, 48h
        je      k_up
        cmp     ah, 50h
        je      k_down
        jmp     key_loop

k_ascii:
        cmp     al, 27
        je      exit_prog
        cmp     al, '0'
        je      exit_prog
        cmp     al, 13
        je      k_enter
        cmp     al, '1'
        jb      key_loop
        cmp     al, '9'
        ja      key_loop
        sub     al, '1'
        mov     selItem, al
        call    DrawMenu
        jmp     short k_run

k_up:   cmp     selItem, 0
        jne     ku_dec
        mov     selItem, 9
        jmp     short k_redraw
ku_dec: dec     selItem
        jmp     short k_redraw
k_down: cmp     selItem, 9
        jne     kd_inc
        mov     selItem, 0
        jmp     short k_redraw
kd_inc: inc     selItem
k_redraw:
        call    DrawMenu
        call    DrawMsg
        jmp     key_loop

k_click:
        cmp     dh, 4
        jb      key_loop
        cmp     dh, 13
        ja      key_loop
        cmp     dl, 3
        jb      key_loop
        cmp     dl, 30
        ja      key_loop
        mov     al, dh
        sub     al, 4
        mov     selItem, al
        call    DrawMenu
        cmp     selItem, 9
        je      exit_prog
        jmp     short k_run

k_enter:
        cmp     selItem, 9
        je      exit_prog
k_run:
        mov     al, selItem
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        call    word ptr menuTable[si]
        call    DrawAll
        jmp     key_loop

exit_prog:
        call    SaveData
exit_nosave:
        mov     ax, 0003h
        int     10h
        mov     dx, offset msgBye
        mov     ah, 09h
        int     21h
        mov     ax, 4C00h
        int     21h
main endp

MouseInit proc
        push    ax
        push    bx
        mov     mouseOn, 0
        mov     ax, 3533h
        int     21h
        mov     ax, es
        or      ax, bx
        push    ds
        pop     es
        jz      mi_end
        xor     ax, ax
        int     33h
        or      ax, ax
        jz      mi_end
        mov     mouseOn, 1
mi_end: pop     bx
        pop     ax
        ret
MouseInit endp

MouseShow proc
        push    ax
        cmp     mouseOn, 0
        je      msw_end
        mov     ax, 1
        int     33h
msw_end:
        pop     ax
        ret
MouseShow endp

MouseHide proc
        push    ax
        cmp     mouseOn, 0
        je      mh_end
        mov     ax, 2
        int     33h
mh_end: pop     ax
        ret
MouseHide endp

MousePoll proc
        push    ax
        push    bx
        push    cx
        mov     ax, 3
        int     33h
        test    bl, 1
        jnz     mp_down
        mov     lastBtn, 0
        clc
        jmp     short mp_end
mp_down:
        cmp     lastBtn, 1
        je      mp_held
        mov     lastBtn, 1
        mov     ax, cx
        mov     cl, 3
        shr     ax, cl
        shr     dx, cl
        mov     dh, dl
        mov     dl, al
        stc
        jmp     short mp_end
mp_held:
        clc
mp_end: pop     cx
        pop     bx
        pop     ax
        ret
MousePoll endp

WaitEvent proc
        call    MouseShow
we_poll:
        mov     ah, 1
        int     16h
        jnz     we_key
        cmp     mouseOn, 0
        je      we_poll
        call    MousePoll
        jnc     we_poll
        call    MouseHide
        stc
        ret
we_key: call    MouseHide
        xor     ah, ah
        int     16h
        clc
        ret
WaitEvent endp

WaitAnyKey proc
        push    ax
        push    dx
        call    WaitEvent
        pop     dx
        pop     ax
        ret
WaitAnyKey endp

AutoSave proc
        push    ax
        call    SaveData
        jnc     as_end
        mov     msgPtr, offset msgSaveErr
        mov     msgAttr, A_ERR
as_end: pop     ax
        ret
AutoSave endp

RCtoDI proc
        push    ax
        push    bx
        mov     al, 80
        mul     dh
        mov     bl, dl
        xor     bh, bh
        add     ax, bx
        shl     ax, 1
        mov     di, ax
        pop     bx
        pop     ax
        ret
RCtoDI endp

SetPos proc
        mov     curRow, dh
        mov     curCol, dl
        ret
SetPos endp

PutCh proc
        cmp     outMode, 0
        je      pc_video
        push    bx
        mov     bx, repLen
        cmp     bx, REP_MAX
        jae     pc_skip
        mov     repBuf[bx], al
        inc     repLen
pc_skip:
        pop     bx
        ret
pc_video:
        push    ax
        push    dx
        push    di
        push    es
        push    ax
        mov     dh, curRow
        mov     dl, curCol
        call    RCtoDI
        mov     ax, VIDSEG
        mov     es, ax
        pop     ax
        mov     ah, curAttr
        mov     es:[di], ax
        inc     curCol
        pop     es
        pop     di
        pop     dx
        pop     ax
        ret
PutCh endp

PutAt proc
        push    dx
        mov     curAttr, ah
        call    SetPos
        mov     dx, si
        call    PutStr
        pop     dx
        ret
PutAt endp

OpenField proc
        push    ax
        push    cx
        mov     ch, 1
        mov     ah, A_FIELD
        mov     al, ' '
        call    FillRect
        mov     curAttr, A_FIELD
        call    SetPos
        pop     cx
        pop     ax
        ret
OpenField endp

FillRect proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        push    es
        push    si
        mov     si, ax
        mov     ax, VIDSEG
        mov     es, ax
        mov     bh, ch
fr_row:
        call    RCtoDI
        push    cx
        xor     ch, ch
        mov     ax, si
        cld
        rep     stosw
        pop     cx
        inc     dh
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
        mov     byte ptr es:[di+1], 08h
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

HLine proc
        push    ax
        push    cx
        mov     curRow, dh
        mov     cl, boxC
        mov     curCol, cl
        call    PutCh
        mov     al, bl
        mov     cl, boxW
        sub     cl, 2
        xor     ch, ch
hl_mid:
        call    PutCh
        loop    hl_mid
        mov     al, bh
        call    PutCh
        pop     cx
        pop     ax
        ret
HLine endp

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
        call    FillRect
        mov     al, 0C9h
        mov     bl, 0CDh
        mov     bh, 0BBh
        mov     dh, boxR
        call    HLine
        mov     al, 0C8h
        mov     bh, 0BCh
        mov     dh, boxR
        add     dh, boxH
        dec     dh
        call    HLine
        mov     bl, boxH
        sub     bl, 2
        mov     dh, boxR
        inc     dh
db_side:
        mov     curRow, dh
        mov     al, boxC
        mov     curCol, al
        mov     al, 0BAh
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

ShadowBox proc
        push    cx
        push    dx
        mov     dh, boxR
        inc     dh
        mov     dl, boxC
        add     dl, boxW
        mov     ch, boxH
        mov     cl, 2
        call    ShadeRect
        mov     dh, boxR
        add     dh, boxH
        mov     dl, boxC
        add     dl, 2
        mov     ch, 1
        mov     cl, boxW
        call    ShadeRect
        pop     dx
        pop     cx
        ret
ShadowBox endp

WinOpen proc
        push    ax
        mov     ah, A_BORD
        call    DrawBox
        call    ShadowBox
        pop     ax
        ret
WinOpen endp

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

ErrBox proc
        push    ax
        push    cx
        push    dx
        push    dx
        mov     dh, 9
        mov     dl, 15
        mov     ch, 6
        mov     cl, 50
        mov     ah, A_ERR
        call    DrawBox
        call    ShadowBox
        mov     curAttr, A_ERR
        mov     dh, 11
        mov     dl, 18
        call    SetPos
        pop     dx
        call    PutStr
        mov     dh, 12
        mov     dl, 18
        call    SetPos
        mov     dx, offset msgAnyKey
        call    PutStr
        call    WaitAnyKey
        mov     curAttr, A_WIN
        pop     dx
        pop     cx
        pop     ax
        ret
ErrBox endp

ReadKey proc
        xor     ah, ah
        int     16h
        ret
ReadKey endp

CursorOff proc
        push    ax
        push    cx
        mov     ah, 01h
        mov     cx, 2000h
        int     10h
        pop     cx
        pop     ax
        ret
CursorOff endp

CursorOn proc
        push    ax
        push    cx
        mov     ah, 01h
        mov     cx, 0607h
        int     10h
        pop     cx
        pop     ax
        ret
CursorOn endp

UpdateCursor proc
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

InputText proc
        push    ax
        push    bx
        push    dx
        xor     bx, bx
        mov     dl, cl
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
        cmp     al, 32
        jb      it_loop
        cmp     al, 126
        ja      it_loop
        cmp     bl, dl
        jae     it_loop
        mov     [di+bx+2], al
        cmp     inMask, 0
        je      it_echo
        mov     al, inMask
it_echo:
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
        call    PutCh
        dec     curCol
        call    UpdateCursor
        jmp     short it_loop
it_done:
        mov     [di+1], bl
        mov     byte ptr [di+bx+2], '$'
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

InputNum proc
        push    bx
        push    cx
        push    dx
        push    si
        xor     bx, bx
        mov     ch, 0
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
        cmp     ch, cl
        jae     in_loop
        call    PutCh
        sub     al, '0'
        xor     ah, ah
        mov     si, ax
        mov     ax, bx
        mov     dx, 10
        mul     dx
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
        div     bx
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
DrawAll proc
        call    TodaySerial
        call    DrawBack
        call    DrawMenu
        call    DrawMap
        call    DrawStats
        call    DrawMsg
        ret
DrawAll endp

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
        call    FillRect
        mov     ch, 1
        mov     ah, A_TITLE
        call    FillRect
        mov     curAttr, A_TITLE
        mov     dh, 0
        mov     dl, 2
        call    SetPos
        mov     dx, offset msgTitle
        call    PutStr
        mov     dh, 0
        mov     dl, 30
        call    SetPos
        mov     dx, offset msgTitle2
        call    PutStr
        mov     dh, 0
        mov     dl, 62
        call    SetPos
        mov     dx, offset msgToday
        call    PutStr
        mov     ax, today
        call    PutDate
        mov     dh, 24
        mov     dl, 0
        mov     ch, 1
        mov     cl, 80
        mov     ah, A_WIN
        mov     al, ' '
        call    FillRect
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

DrawMenu proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        mov     dh, 2
        mov     dl, 2
        mov     ch, 14
        mov     cl, 30
        call    WinOpen
        mov     dx, offset ttMenu
        call    WinTitle
        xor     bl, bl
dm_loop:
        mov     dh, bl
        add     dh, 4
        mov     dl, 3
        mov     ch, 1
        mov     cl, 28
        mov     ah, A_WIN
        cmp     bl, selItem
        jne     dm_attr
        mov     ah, A_SEL
dm_attr:
        mov     curAttr, ah
        mov     al, ' '
        call    FillRect
        mov     dl, 4
        call    SetPos
        mov     al, bl
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     dx, menuText[si]
        call    PutStr
        inc     bl
        cmp     bl, 10
        jb      dm_loop
        mov     curAttr, A_WIN
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
DrawMenu endp

DrawMap proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        mov     dh, 2
        mov     dl, 34
        mov     ch, 14
        mov     cl, 44
        call    WinOpen
        mov     dx, offset ttMap
        call    WinTitle
        xor     bx, bx
dmp_loop:
        call    DrawTile
        inc     bx
        cmp     bx, NUM_ROOMS
        jb      dmp_loop
        mov     dh, 14
        mov     dl, 36
        mov     ch, 1
        mov     cl, 2
        mov     ah, A_VAC
        mov     al, ' '
        call    FillRect
        mov     dl, 47
        mov     ah, A_OCC
        call    FillRect
        mov     dl, 60
        mov     ah, A_RSV
        call    FillRect
        mov     curAttr, A_WIN
        mov     dh, 14
        mov     dl, 39
        mov     si, offset msgLegVac
        mov     ah, A_WIN
        call    PutAt
        mov     dl, 50
        mov     si, offset msgLegOcc
        call    PutAt
        mov     dl, 63
        mov     si, offset msgLegRsv
        call    PutAt
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
DrawMap endp

DrawTile proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        call    RoomState
        mov     tileState, al
        mov     tileRes, si
        mov     ax, bx
        mov     cl, 5
        div     cl
        mov     dl, ah
        mov     cl, 3
        shl     dl, cl
        add     dl, 36
        mov     cl, 3
        mul     cl
        add     al, 3
        mov     dh, al
        mov     ah, A_VAC
        cmp     tileState, 0
        je      dt_col
        mov     ah, A_OCC
        cmp     tileState, 1
        je      dt_col
        mov     ah, A_RSV
dt_col: mov     curAttr, ah
        mov     ch, 2
        mov     cl, 7
        mov     al, ' '
        call    FillRect
        call    SetPos
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PutNum
        mov     al, ' '
        call    PutCh
        mov     al, roomType[bx]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        push    dx
        mov     dx, typeAbbrTbl[si]
        call    PutStr
        pop     dx
        inc     dh
        call    SetPos
        cmp     tileState, 0
        jne     dt_name
        mov     dx, offset msgFree
        call    PutStr
        jmp     short dt_end
dt_name:
        mov     bx, tileRes
        call    GetNameOffset
        lea     si, resNames[si]
        mov     cx, 7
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

DrawStats proc
        push    cx
        push    dx
        mov     dh, 16
        mov     dl, 2
        mov     ch, 7
        mov     cl, 76
        call    WinOpen
        mov     dx, offset ttStat
        call    WinTitle
        mov     dh, 17
        mov     dl, 5
        call    StatLines
        pop     dx
        pop     cx
        ret
DrawStats endp

StatLines proc
        push    ax
        push    bx
        push    cx
        push    dx
        mov     statRow, dh
        mov     statCol, dl
        mov     curAttr, A_WIN
        call    CountRooms
        mov     al, cntOcc
        mov     bl, 100
        mul     bl
        mov     bl, NUM_ROOMS
        div     bl
        mov     pctVal, al

        mov     dh, statRow
        mov     dl, statCol
        call    SetPos
        mov     dx, offset lbOcc
        call    PutStr
        mov     dh, statRow
        mov     dl, statCol
        add     dl, 19
        call    SetPos
        mov     al, cntOcc
        xor     ah, ah
        call    PutNum
        mov     dx, offset msgOf
        call    PutStr

        inc     statRow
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
        sub     al, cntOcc
        xor     ah, ah
        call    PutNum

        inc     statRow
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
        mov     al, 0B0h
        call    FillRect
        mov     cl, cntOcc
        mov     ah, 7Ah
        mov     al, 0DBh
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

        inc     statRow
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

        inc     statRow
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

AskMasked proc
        push    ax
        push    cx
        push    dx
        mov     cl, PASS_MAX+2
        call    OpenField
        mov     inMask, '*'
        mov     cl, PASS_MAX
        call    InputText
        mov     inMask, 0
        mov     curAttr, A_WIN
        pop     dx
        pop     cx
        pop     ax
        ret
AskMasked endp

Login proc
        push    ax
        push    cx
        push    dx
        push    si
        push    di
        mov     loginTry, 3
lg_again:
        call    DrawBack
        mov     dh, 7
        mov     dl, 21
        mov     ch, 9
        mov     cl, 38
        call    WinOpen
        mov     dx, offset ttLogin
        call    WinTitle
        mov     dh, 10
        mov     dl, 25
        mov     ah, A_WIN
        mov     si, offset msgAskPass
        call    PutAt
        mov     dh, 10
        mov     dl, 35
        mov     di, offset passBuf
        call    AskMasked
        jc      lg_exit
        call    CheckPass
        je      lg_ok
        mov     dx, offset msgBadPass
        call    ErrBox
        dec     loginTry
        jnz     lg_again
        mov     dx, offset msgLocked
        call    ErrBox
lg_exit:
        stc
        jmp     short lg_end
lg_ok:  clc
lg_end: pop     di
        pop     si
        pop     dx
        pop     cx
        pop     ax
        ret
Login endp

ChangePass proc
        push    ax
        push    cx
        push    dx
        push    si
        push    di
        mov     dh, 6
        mov     dl, 17
        mov     ch, 11
        mov     cl, 46
        call    WinOpen
        mov     dx, offset ttPass
        call    WinTitle
        mov     dh, 8
        mov     dl, 20
        mov     ah, A_WIN
        mov     si, offset msgAskOld
        call    PutAt
        mov     dh, 10
        mov     si, offset msgAskNew
        call    PutAt
        mov     dh, 12
        mov     si, offset msgAskNew2
        call    PutAt
        mov     dh, 8
        mov     dl, 42
        mov     di, offset passBuf
        call    AskMasked
        jc      cp_cancel
        call    CheckPass
        jne     cp_wrong
        mov     dh, 10
        mov     di, offset newPassBuf
        call    AskMasked
        jc      cp_cancel
        cmp     newPassBuf+1, 0
        je      cp_empty
        mov     dh, 12
        mov     di, offset newPassBuf2
        call    AskMasked
        jc      cp_cancel
        mov     si, offset newPassBuf
        mov     di, offset newPassBuf2
        call    BufEq
        jne     cp_mismatch
        mov     si, offset newPassBuf
        mov     di, offset passMax
        mov     cx, 18
        cld
        rep     movsb
        mov     msgPtr, offset msgPassOK
        call    AutoSave
        jmp     short cp_end
cp_wrong:
        mov     dx, offset msgBadPass
        jmp     short cp_err
cp_empty:
        mov     dx, offset msgPassEmp
        jmp     short cp_err
cp_mismatch:
        mov     dx, offset msgNoMatch2
cp_err: call    ErrBox
        jmp     short cp_end
cp_cancel:
        mov     msgPtr, offset msgAborted
cp_end: pop     di
        pop     si
        pop     dx
        pop     cx
        pop     ax
        ret
ChangePass endp
BookRoom proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     dh, 3
        mov     dl, 11
        mov     ch, 15
        mov     cl, 62
        call    WinOpen
        mov     dx, offset ttBook
        call    WinTitle
        mov     dl, 14
        mov     ah, A_WIN
        mov     dh, 5
        mov     si, offset tType1
        call    PutAt
        mov     dh, 6
        mov     si, offset tType2
        call    PutAt
        mov     dh, 7
        mov     si, offset tType3
        call    PutAt
        mov     dh, 16
        mov     ah, A_DIM
        mov     si, offset msgEscHint
        call    PutAt
        mov     ah, A_WIN

        mov     dh, 9
        mov     si, offset msgAskType
        call    PutAt
        mov     dh, 9
        mov     dl, FC
        call    SetPos
        mov     curAttr, A_WIN
        call    ReadKey
        cmp     al, 27
        je      bk_cancel
        cmp     al, '1'
        jb      bk_badtype
        cmp     al, '3'
        ja      bk_badtype
        call    PutCh
        sub     al, '0'
        mov     bkType, al

        mov     dh, 10
        mov     dl, 14
        mov     ah, A_WIN
        mov     si, offset msgAskName
        call    PutAt
        mov     dh, 10
        mov     dl, FC
        mov     cl, NAME_MAX+1
        call    OpenField
        mov     di, offset nameBuf
        mov     cl, NAME_MAX
        call    InputText
        mov     curAttr, A_WIN
        jc      bk_cancel
        or      cl, cl
        jz      bk_noname

        mov     dh, 11
        mov     dl, 14
        mov     ah, A_WIN
        mov     si, offset msgAskDate
        call    PutAt
        mov     dh, 11
        mov     dl, FC
        mov     cl, 12
        call    OpenField
        mov     di, offset dateBuf
        mov     cl, 10
        call    InputText
        mov     curAttr, A_WIN
        jc      bk_cancel
        call    ParseDate
        jc      bk_baddate
        cmp     ax, today
        jb      bk_past
        mov     qIn, ax
        mov     dh, 11
        mov     dl, FC
        mov     cl, 12
        mov     ch, 1
        mov     ah, A_WIN
        mov     al, ' '
        call    FillRect
        call    SetPos
        mov     ax, qIn
        call    PutDate

        mov     dh, 12
        mov     dl, 14
        mov     ah, A_WIN
        mov     si, offset msgAskNight
        call    PutAt
        mov     dh, 12
        mov     dl, FC
        mov     cl, 4
        call    OpenField
        mov     cl, 2
        call    InputNum
        mov     curAttr, A_WIN
        jc      bk_cancel
        cmp     ax, 1
        jb      bk_badnight
        cmp     ax, MAX_NIGHTS
        ja      bk_badnight
        mov     bkNights, al
        add     ax, qIn
        mov     qOut, ax

        mov     dh, 13
        mov     dl, 14
        mov     ah, A_WIN
        mov     si, offset msgFreeRms
        call    PutAt
        mov     dh, 13
        mov     dl, FC
        call    SetPos
        call    ListFree
        cmp     freeCnt, 0
        je      bk_full

        mov     dh, 14
        mov     dl, 14
        mov     ah, A_WIN
        mov     si, offset msgAskPick
        call    PutAt
        mov     dh, 14
        mov     dl, FC
        mov     cl, 5
        call    OpenField
        mov     cl, 3
        call    InputNum
        mov     curAttr, A_WIN
        jc      bk_cancel
        or      ax, ax
        jnz     bk_pick
        mov     bl, firstFree
        xor     bh, bh
        jmp     short bk_have
bk_pick:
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
        mov     msgPtr, offset msgBookOK
        mov     dx, offset ttConfirm
        call    ShowBill
        call    AutoSave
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
bk_baddate:
        mov     dx, offset msgBadDate
        jmp     short bk_err
bk_past:
        mov     dx, offset msgPastDate
        jmp     short bk_err
bk_badnight:
        mov     dx, offset msgBadNight
        jmp     short bk_err
bk_badroom:
        mov     dx, offset msgBadRoom
        jmp     short bk_err
bk_wrongtype:
        mov     dx, offset msgWrongTyp
        jmp     short bk_err
bk_taken:
        mov     dx, offset msgTaken
        jmp     short bk_err
bk_resfull:
        mov     dx, offset msgResFull
bk_err: call    ErrBox
        jmp     short bk_end
bk_cancel:
        mov     msgPtr, offset msgAborted
bk_end:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
BookRoom endp

AskRoom proc
        push    ax
        push    cx
        push    dx
        push    si
        mov     curAttr, A_WIN
        mov     dh, 8
        mov     dl, 16
        mov     ah, A_WIN
        mov     si, offset msgAskRoom
        call    PutAt
        mov     dh, 8
        mov     dl, 40
        mov     cl, 5
        call    OpenField
        mov     cl, 3
        call    InputNum
        mov     curAttr, A_WIN
        jc      ar_fail
        sub     ax, ROOM_BASE
        jb      ar_bad
        cmp     ax, NUM_ROOMS
        jae     ar_bad
        mov     bx, ax
        clc
        jmp     short ar_exit
ar_bad: mov     dx, offset msgBadRoom
        call    ErrBox
ar_fail:
        stc
ar_exit:
        pop     si
        pop     dx
        pop     cx
        pop     ax
        ret
AskRoom endp

ClearLines proc
        push    ax
        push    cx
        push    dx
        mov     dh, 10
        mov     dl, 14
        mov     ch, 4
        mov     cl, 52
        mov     ah, A_WIN
        mov     al, ' '
        call    FillRect
        pop     dx
        pop     cx
        pop     ax
        ret
ClearLines endp

ShowResInfo proc
        push    ax
        push    dx
        push    si
        call    ClearLines
        mov     curAttr, A_WIN
        mov     dh, 10
        mov     dl, 16
        mov     si, offset msgCancelWho
        mov     ah, A_WIN
        call    PutAt
        push    bx
        mov     bx, crIdx
        call    GetNameOffset
        lea     dx, resNames[si]
        call    PutStr
        mov     dh, 11
        mov     dl, 16
        mov     si, offset msgRoomWord
        mov     ah, A_WIN
        call    PutAt
        mov     al, resRoom[bx]
        xor     ah, ah
        add     ax, ROOM_BASE
        call    PutNum
        mov     al, ','
        call    PutCh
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
        pop     bx
        pop     si
        pop     dx
        pop     ax
        ret
ShowResInfo endp

CancelRoom proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        mov     dh, 6
        mov     dl, 12
        mov     ch, 11
        mov     cl, 56
        call    WinOpen
        mov     dx, offset ttCancel
        call    WinTitle
        call    AskRoom
        jc      cr_cancel
        mov     askRoomIdx, bl
        mov     matchCnt, 0
        mov     crIdx, 0
cr_loop:
        mov     bx, crIdx
        cmp     bx, MAX_RES
        jae     cr_done
        cmp     byte ptr resUsed[bx], 0
        je      cr_next
        mov     al, resRoom[bx]
        cmp     al, askRoomIdx
        jne     cr_next
        inc     matchCnt
        call    ShowResInfo
        mov     dh, 13
        mov     dl, 16
        mov     si, offset msgCancelAsk
        mov     ah, A_WIN
        call    PutAt
        call    ReadKey
        cmp     al, 27
        je      cr_cancel
        cmp     al, 'y'
        je      cr_do
        cmp     al, 'Y'
        je      cr_do
        mov     dh, 13
        mov     dl, 16
        mov     ch, 1
        mov     cl, 40
        mov     ah, A_WIN
        mov     al, ' '
        call    FillRect
        jmp     short cr_next
cr_do:  mov     bx, crIdx
        call    ClearRes
        mov     msgPtr, offset msgCancelOK
        call    AutoSave
        jmp     short cr_end
cr_next:
        inc     crIdx
        jmp     cr_loop
cr_done:
        cmp     matchCnt, 0
        jne     cr_cancel
        mov     dx, offset msgNoRes
        call    ErrBox
cr_cancel:
        mov     msgPtr, offset msgAborted
cr_end: pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
CancelRoom endp

RowPos proc
        mov     dh, rowNo
        call    SetPos
        ret
RowPos endp

ViewRooms proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        mov     pageNo, 0
vr_page:
        mov     dh, 3
        mov     dl, 3
        mov     ch, 18
        mov     cl, 74
        call    WinOpen
        mov     dx, offset ttRooms
        call    WinTitle
        mov     curAttr, A_WTTL
        mov     dh, 5
        mov     dl, 5
        call    SetPos
        mov     dx, offset hdrRooms
        call    PutStr
        mov     curAttr, A_WIN
        mov     dh, 6
        mov     dl, 5
        call    SetPos
        mov     cx, 70
vr_sep: mov     al, 0C4h
        call    PutCh
        loop    vr_sep
        mov     al, pageNo
        mov     bl, 10
        mul     bl
        mov     bl, al
        xor     bh, bh
        mov     rowNo, 7
        mov     cx, 10
vr_row:
        push    cx
        mov     curAttr, A_WIN
        mov     dl, 5
        call    RowPos
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PutNum
        mov     dl, 11
        call    RowPos
        mov     al, roomType[bx]
        dec     al
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        mov     dx, typeNameTbl[si]
        call    PutStr
        mov     dl, 19
        call    RowPos
        mov     ax, rateTable[si]
        call    PutNum
        call    RoomState
        mov     tileState, al
        mov     tileRes, si
        mov     dl, 25
        call    RowPos
        cmp     tileState, 0
        jne     vr_busy
        mov     curAttr, 72h
        mov     dx, offset msgVacant
        call    PutStr
        mov     curAttr, A_WIN
        mov     dl, 35
        call    RowPos
        mov     al, '-'
        call    PutCh
        jmp     short vr_next
vr_busy:
        cmp     tileState, 1
        jne     vr_rsv
        mov     curAttr, 74h
        mov     dx, offset msgOccupied
        jmp     short vr_stat
vr_rsv: mov     curAttr, 76h
        mov     dx, offset msgReserved
vr_stat:
        call    PutStr
        mov     curAttr, A_WIN
        push    bx
        mov     bx, tileRes
        mov     dl, 35
        call    RowPos
        call    GetNameOffset
        lea     dx, resNames[si]
        call    PutStr
        mov     dl, 61
        call    RowPos
        mov     si, bx
        shl     si, 1
        mov     ax, resIn[si]
        call    PutDate
        mov     dl, 72
        call    RowPos
        mov     al, resNights[bx]
        xor     ah, ah
        call    PutNum
        pop     bx
vr_next:
        inc     rowNo
        inc     bx
        pop     cx
        dec     cx
        jz      vr_foot
        jmp     vr_row
vr_foot:
        mov     curAttr, A_DIM
        mov     dh, 18
        mov     dl, 5
        call    SetPos
        mov     dx, offset msgPage
        call    PutStr
        mov     al, pageNo
        inc     al
        xor     ah, ah
        call    PutNum
        mov     al, '/'
        call    PutCh
        mov     ax, 2
        call    PutNum
        mov     dx, offset msgPageKeys
        call    PutStr
        call    ReadKey
        cmp     al, 27
        je      vr_end
        inc     pageNo
        cmp     pageNo, 2
        jb      vr_page
vr_end: mov     curAttr, A_WIN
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
        mov     dh, 3
        mov     dl, 3
        mov     ch, 19
        mov     cl, 74
        call    WinOpen
        mov     dx, offset ttSearch
        call    WinTitle
        mov     dh, 5
        mov     dl, 6
        mov     ah, A_WIN
        mov     si, offset msgAskSrch
        call    PutAt
        mov     dh, 5
        mov     dl, 29
        mov     cl, NAME_MAX+1
        call    OpenField
        mov     di, offset searchBuf
        mov     cl, NAME_MAX
        call    InputText
        mov     curAttr, A_WIN
        jc      sg_cancel
        or      cl, cl
        jz      sg_empty
        mov     matchCnt, 0
        xor     bx, bx
sg_res:
        cmp     byte ptr resUsed[bx], 0
        je      sg_next
        call    GetNameOffset
        lea     si, resNames[si]
        mov     di, offset searchBuf
        add     di, 2
        mov     cl, searchBuf[1]
        call    MatchPrefix
        jne     sg_next
        cmp     matchCnt, 12
        jae     sg_next
        mov     dh, matchCnt
        add     dh, 7
        mov     dl, 6
        call    SetPos
        mov     curAttr, A_WIN
        mov     dx, offset msgRoomWord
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
        call    PutStr
        mov     al, ' '
        call    PutCh
        mov     al, '('
        call    PutCh
        call    TypeIdx
        mov     dx, typeNameTbl[si]
        call    PutStr
        mov     al, ')'
        call    PutCh
        mov     al, ' '
        call    PutCh
        mov     si, bx
        shl     si, 1
        mov     ax, resIn[si]
        call    PutDate
        mov     al, ','
        call    PutCh
        mov     al, ' '
        call    PutCh
        mov     al, resNights[bx]
        xor     ah, ah
        call    PutNum
        mov     dx, offset msgNightWord
        call    PutStr
        inc     matchCnt
sg_next:
        inc     bx
        cmp     bx, MAX_RES
        jb      sg_res
        cmp     matchCnt, 0
        jne     sg_wait
        mov     dh, 7
        mov     dl, 6
        call    SetPos
        mov     dx, offset msgNoMatch
        call    PutStr
sg_wait:
        mov     curAttr, A_DIM
        mov     dh, 20
        mov     dl, 6
        call    SetPos
        mov     dx, offset msgAnyKey
        call    PutStr
        call    WaitAnyKey
        mov     curAttr, A_WIN
        jmp     short sg_end
sg_empty:
        mov     dx, offset msgNoSrch
        call    ErrBox
        jmp     short sg_end
sg_cancel:
        mov     msgPtr, offset msgAborted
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
        push    cx
        push    dx
        push    si
        mov     dh, 6
        mov     dl, 12
        mov     ch, 11
        mov     cl, 56
        call    WinOpen
        mov     dx, offset ttCheckout
        call    WinTitle
        call    AskRoom
        jc      co_cancel
        call    RoomState
        cmp     al, 1
        jne     co_noguest
        mov     bx, si
        call    CalcBill
        mov     dx, offset ttBill
        call    ShowBill
        mov     ax, billTotal
        add     revenueLo, ax
        adc     revenueHi, 0
        inc     checkouts
        call    ClearRes
        mov     msgPtr, offset msgCheckOK
        call    AutoSave
        jmp     short co_end
co_noguest:
        mov     dx, offset msgNoGuest
        call    ErrBox
co_cancel:
        mov     msgPtr, offset msgAborted
co_end: pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
CheckOut endp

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
        call    WaitAnyKey
        mov     curAttr, A_WIN
        pop     dx
        pop     cx
        pop     ax
        ret
Report endp

DailyReport proc
        push    ax
        push    cx
        push    dx
        push    si
        call    TodaySerial
        call    BuildReport
        call    WriteReport
        jc      dr_fail
        mov     dh, 7
        mov     dl, 14
        mov     ch, 9
        mov     cl, 52
        call    WinOpen
        mov     dx, offset ttDaily
        call    WinTitle
        mov     dh, 9
        mov     dl, 17
        mov     ah, A_WIN
        mov     si, offset msgRepSaved
        call    PutAt
        mov     dh, 10
        mov     dl, 17
        call    SetPos
        mov     si, offset rpName
dr_name:
        lodsb
        or      al, al
        jz      dr_len
        call    PutCh
        jmp     short dr_name
dr_len: mov     dh, 11
        mov     dl, 17
        call    SetPos
        mov     ax, repLen
        call    PutNum
        mov     dx, offset msgRepBytes
        call    PutStr
        mov     curAttr, A_DIM
        mov     dh, 13
        mov     dl, 17
        call    SetPos
        mov     dx, offset msgAnyKey
        call    PutStr
        call    WaitAnyKey
        mov     curAttr, A_WIN
        jmp     short dr_end
dr_fail:
        mov     dx, offset msgRepFail
        call    ErrBox
dr_end: pop     si
        pop     dx
        pop     cx
        pop     ax
        ret
DailyReport endp

ShowBill proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    dx
        call    DrawAll
        mov     dh, 4
        mov     dl, 18
        mov     ch, 16
        mov     cl, 47
        call    WinOpen
        pop     dx
        call    WinTitle
        mov     curAttr, A_WIN

        mov     dh, 6
        mov     dl, 21
        mov     ah, A_WIN
        mov     si, offset lbGuest
        call    PutAt
        mov     dl, 34
        call    SetPos
        call    GetNameOffset
        lea     dx, resNames[si]
        call    PutStr

        mov     dh, 7
        mov     dl, 21
        mov     ah, A_WIN
        mov     si, offset lbRoom
        call    PutAt
        mov     dl, 34
        call    SetPos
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

        mov     dh, 8
        mov     dl, 21
        mov     ah, A_WIN
        mov     si, offset lbStay
        call    PutAt
        mov     dl, 34
        call    SetPos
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

        mov     dh, 9
        mov     dl, 21
        mov     ah, A_WIN
        mov     si, offset lbNights
        call    PutAt
        mov     dl, 34
        call    SetPos
        mov     al, resNights[bx]
        xor     ah, ah
        call    PutNum

        mov     dh, 10
        mov     dl, 21
        mov     ah, A_WIN
        mov     si, offset lbRate
        call    PutAt
        mov     dl, 34
        call    SetPos
        mov     dx, offset msgRs
        call    PutStr
        call    TypeIdx
        mov     ax, rateTable[si]
        call    PutNum

        mov     dh, 11
        mov     dl, 21
        call    SetPos
        mov     cx, 38
sb_l1:  mov     al, 0C4h
        call    PutCh
        loop    sb_l1

        mov     dh, 12
        mov     dl, 21
        mov     ah, A_WIN
        mov     si, offset lbSub
        call    PutAt
        mov     dl, 34
        call    SetPos
        mov     dx, offset msgRs
        call    PutStr
        mov     ax, billSub
        call    PutNum

        mov     dh, 13
        mov     dl, 21
        mov     ah, A_WIN
        mov     si, offset lbDisc
        call    PutAt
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

sb_tax: mov     dh, 14
        mov     dl, 21
        mov     ah, A_WIN
        mov     si, offset lbTax
        call    PutAt
        mov     dl, 34
        call    SetPos
        mov     dx, offset msgRs
        call    PutStr
        mov     ax, billTax
        call    PutNum

        mov     dh, 15
        mov     dl, 21
        call    SetPos
        mov     cx, 38
sb_l2:  mov     al, 0C4h
        call    PutCh
        loop    sb_l2

        mov     dh, 16
        mov     dl, 20
        mov     ch, 1
        mov     cl, 40
        mov     ah, A_SEL
        mov     al, ' '
        call    FillRect
        mov     dl, 21
        mov     si, offset lbTotal
        mov     ah, A_SEL
        call    PutAt
        mov     dl, 34
        call    SetPos
        mov     dx, offset msgRs
        call    PutStr
        mov     ax, billTotal
        call    PutNum

        mov     dh, 18
        mov     dl, 21
        mov     ah, A_DIM
        mov     si, offset msgAnyKey
        call    PutAt
        call    WaitAnyKey
        mov     curAttr, A_WIN
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
ShowBill endp

CalDraw proc
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     dh, 1
        mov     dl, 0
        mov     ch, 23
        mov     cl, 80
        mov     ah, A_WIN
        mov     al, ' '
        call    FillRect
        mov     ch, 1
        mov     ah, A_WTTL
        call    FillRect
        mov     curAttr, A_WTTL
        mov     dh, 1
        mov     dl, 0
        call    SetPos
        mov     dx, offset msgCalFrom
        call    PutStr
        mov     ax, calStart
        call    PutDate
        mov     dx, offset txtTo
        call    PutStr
        mov     ax, calStart
        add     ax, CAL_DAYS-1
        call    PutDate

        call    FillCalBuf

        mov     curAttr, A_WTTL
        mov     dh, 2
        mov     dl, 2
        mov     si, offset txtRoomHdr
        mov     ah, A_WTTL
        call    PutAt
        xor     bx, bx
ch_l:   mov     ax, calStart
        add     ax, bx
        mov     si, ax
        call    SerialToDate
        mov     cInit, dl
        mov     curAttr, A_WIN
        test    bl, 1
        jz      ch_a
        mov     curAttr, A_WTTL
ch_a:   cmp     si, today
        jne     ch_b
        mov     curAttr, A_SEL
ch_b:   mov     dh, 2
        mov     dl, bl
        shl     dl, 1
        add     dl, 7
        call    SetPos
        mov     al, cInit
        call    Put2
        inc     bx
        cmp     bx, CAL_DAYS
        jb      ch_l

        xor     bx, bx
cr_room:
        mov     curAttr, A_WIN
        mov     dh, bl
        add     dh, 3
        mov     dl, 2
        call    SetPos
        mov     ax, bx
        add     ax, ROOM_BASE
        call    PutNum
        mov     al, bl
        mov     cl, CAL_DAYS
        mul     cl
        mov     si, offset calBuf
        add     si, ax
        xor     di, di
cr_cell:
        mov     al, [si]
        inc     si
        mov     cellCh, al
        mov     ah, A_VAC
        or      al, al
        jz      cr_fill
        mov     ah, A_OCC
cr_fill:
        mov     curAttr, ah
        mov     dh, bl
        add     dh, 3
        mov     ax, di
        shl     al, 1
        add     al, 7
        mov     dl, al
        mov     ch, 1
        mov     cl, 2
        mov     ah, curAttr
        mov     al, ' '
        call    FillRect
        cmp     cellCh, 1
        jbe     cr_nx
        call    SetPos
        mov     al, cellCh
        call    PutCh
cr_nx:  inc     di
        cmp     di, CAL_DAYS
        jb      cr_cell
        inc     bx
        cmp     bx, NUM_ROOMS
        jb      cr_room

        mov     dh, 23
        mov     dl, 1
        mov     ch, 1
        mov     cl, 2
        mov     ah, A_VAC
        mov     al, ' '
        call    FillRect
        mov     dl, 10
        mov     ah, A_OCC
        call    FillRect
        mov     dh, 23
        mov     dl, 4
        mov     ah, A_WIN
        mov     si, offset txtLegFree
        call    PutAt
        mov     dl, 13
        mov     si, offset txtLegBook
        call    PutAt
        mov     dl, 20
        mov     si, offset msgCalKeys
        call    PutAt
        mov     dh, 24
        mov     dl, 0
        mov     ch, 1
        mov     cl, 80
        mov     ah, A_WIN
        mov     al, ' '
        call    FillRect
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
        call    ReadKey
        cmp     al, 27
        je      cal_exit
        cmp     al, 0
        jne     cal_key
        cmp     ah, 4Bh
        je      cal_left
        cmp     ah, 4Dh
        je      cal_right
        cmp     ah, 49h
        je      cal_pgup
        cmp     ah, 51h
        je      cal_pgdn
        cmp     ah, 47h
        je      cal_home
        jmp     short cal_key
cal_left:
        mov     ax, calStart
        sub     ax, 7
        jnb     cal_set
        xor     ax, ax
        jmp     short cal_set
cal_pgup:
        mov     ax, calStart
        sub     ax, CAL_DAYS
        jnb     cal_set
        xor     ax, ax
        jmp     short cal_set
cal_right:
        mov     ax, calStart
        add     ax, 7
        jmp     short cal_chk
cal_pgdn:
        mov     ax, calStart
        add     ax, CAL_DAYS
cal_chk:
        cmp     ax, 60000
        ja      cal_key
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
