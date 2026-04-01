.model flat, StdCall
option casemap:none

; library
INCLUDE Irvine32.inc
INCLUDE \masm32\include\windows.inc
INCLUDE \masm32\include\user32.inc
INCLUDE \masm32\include\kernel32.inc

FPS = 60

UP_BOUND = 0h
DOWN_BOUND = 29
LEFT_BOUND = 0h
RIGHT_BOUND = 75h

MIDDLE_X = 38h
MIDDLE_Y = 15

PLAYER_SYMBOL = "X"
PLAYER_SYMBOL_COLOR = white
PLAYER_MAX_HEALTH = 1

BULLET_MAX_NUM = 50
BULLET_SYMBOL = "O"
BULLET_SYMBOL_COLOR = yellow
BULLET_SPEED = 1

MONSTER_MAX_NUM = 100
MONSTER_T0_SYMBOL = "Y"
MONSTER_T0_SYMBOL_COLOR = green
MONSTER_T1_SYMBOL = "M"
MONSTER_T1_SYMBOL_COLOR = blue
MONSTER_T2_SYMBOL = "G"
MONSTER_T2_SYMBOL_COLOR = red
MONSTER_T3_SYMBOL = "K"
MONSTER_T3_SYMBOL_COLOR = red
MONSTER_T0_HEALTH = 3
MONSTER_T1_HEALTH = 2
MONSTER_T2_HEALTH = 1
MONSTER_T3_HEALTH = 4
MONSTER_GENERATION_PERIOD = 1
MONSTER_ACTION_PERIOD = 5
MONSTER_DAMAGE = 1

CRD STRUCT
	x BYTE ?
	y BYTE ?
CRD ENDS

MONSTER STRUCT
	category BYTE ?
	health BYTE ?
	pos CRD <>
	alive BYTE 0
MONSTER ENDS

BULLET STRUCT
	dirx SBYTE ?
	diry SBYTE ?
    timer BYTE ?
	pos CRD <>
	alive BYTE 0
BULLET ENDS

MONSTER_GROUP STRUCT
	sz BYTE 0
	timer BYTE 0
	grp MONSTER MONSTER_MAX_NUM DUP(<>)
MONSTER_GROUP ENDS

BULLET_GROUP STRUCT
	sz BYTE 0
	grp BULLET BULLET_MAX_NUM DUP(<>)
BULLET_GROUP ENDS

CONSOLE_FONT_INFO STRUCT
    nFont WORD ?
    dwFontSize COORD <>
CONSOLE_FONT_INFO ENDS

Initialize PROTO
Update PROTO
HandleEvent PROTO
Draw PROTO

RandInt PROTO, mini:DWORD, maxi: DWORD
DrawObject PROTO, x: BYTE, y: BYTE, symbol: BYTE, color: DWORD
ClearPrePos PROTO, x: BYTE, y: BYTE

GenerateMonster PROTO
UpdateMonster PROTO
DrawMonster PROTO

DetectCollision PROTO

Shoot PROTO
UpdateBullet PROTO
DrawBullet PROTO

UpdatePlayer PROTO
DrawPlayer PROTO

ShowScore PROTO
DrawMap PROTO
Menu PROTO
DeadSreen PROTO

.DATA
	; map
	ground BYTE "______________________________________________________________________________________________________________________",0
	wall BYTE "|"
	yline BYTE ?

	; player
	playerPos CRD <MIDDLE_X, MIDDLE_Y>
    playerHealth BYTE PLAYER_MAX_HEALTH
	moveUp BYTE 0
	moveDown BYTE 0
	moveLeft BYTE 0
	moveRight BYTE 0
    faceUp BYTE 1
    faceDown BYTE 0
    faceLeft BYTE 0
    faceRight BYTE 0

	; bullet
	bulletGrp BULLET_GROUP <>
    shootTimer BYTE 0
    bulletDamage BYTE 1
    shootPeriod BYTE 10
    bullet_update_period BYTE 5
	
	; monster
	monsterGrp MONSTER_GROUP <>

    ; user input
    inputChar BYTE ?
    cursorPoint POINT <>

	; menu
	bars2 BYTE "*", 0
	bars2_num2 BYTE ?
	bars2_num1 BYTE ?
	speed1 DWORD 12
	speed2 DWORD 200
	g_welcome1 BYTE "WELCOME", 0ah, 0dh, 0
	g_to1 BYTE "TO", 0ah, 0dh, 0
	g_name1 BYTE "SURVIVE", 0ah, 0dh, 0ah, 0dh, 0
	g_start BYTE "PRESS W TO START", 0

	Rule BYTE "<=========== RULES ===========>", 0
	line1 BYTE "1.Control the character with W A S D, player has 3 health.", 0
	line2 BYTE "2.Enemies will spawn simultaneously from the screen border.", 0
	line3 BYTE "3.Press 'j' will shoot a bullet to the direction player faced.", 0
	line4 BYTE "4.Enemy contact with the bullet will dissapear.", 0
	line5 BYTE "5.The player loses health when contact with an enemy, you lose when health drop to 0.", 0
	line6 BYTE "6.The more enemy you slay, the more scores you get.", 0

    ; dead screen
    bars1 BYTE "*",0
    bars1_num2 BYTE ?
    bars1_num1 BYTE ?
    speed3 DWORD 12
    speed4 DWORD 200
    g_restart BYTE "PRESS W TO RESTART",0
    g_exit BYTE "PRESS X TO QUIT",0

	; game status
	gameSta BYTE 0

    ; score
    scoreShowingPrompt BYTE "Score: ", 0
    score DWORD 0
    
.CODE


main PROC

	call Randomize
	call Menu
    
    mainLoop:
		.IF gameSta == 0
			invoke GetAsyncKeyState, 57h
			test ax, 8000h
			setz inputChar
			.IF inputChar == 0
				call Initialize
			.ENDIF
		.ELSEIF gameSta == 1
			call Update
			call HandleEvent
			call Draw
			invoke Sleep, FPS
            .IF playerHealth <= 0
                mov gameSta, 2
                call DeadScreen
            .ENDIF
		.ELSEIF gameSta == 2
            invoke GetAsyncKeyState, 57h
			test ax, 8000h
			setz inputChar
			.IF inputChar == 0
				call Initialize
			.ENDIF

            invoke GetAsyncKeyState, 58h
			test ax, 8000h
			setz inputChar
			.IF inputChar == 0
				jmp exitGame
			.ENDIF
		.ENDIF

    jmp mainLoop

exitGame:
    invoke ExitProcess, 0

main ENDP

Initialize PROC
    mov gameSta, 1
    mov playerHealth, PLAYER_MAX_HEALTH
	call Clrscr

    mov ecx, BULLET_MAX_NUM
    mov esi, OFFSET bulletGrp.grp
    mov ebx, TYPE bulletGrp.grp
    mov bulletGrp.sz, 0
    initBulletGrp:
        mov BYTE PTR [esi + 5], 0
        add esi, ebx
    loop initBulletGrp

    mov ecx, MONSTER_MAX_NUM
    mov esi, OFFSET monsterGrp.grp
    mov ebx, TYPE monsterGrp.grp
    mov monsterGrp.sz, 0
    initMonsterGrp:
        mov BYTE PTR [esi + 5], 0
        add esi, ebx
    loop initMonsterGrp

	call DrawMap
	invoke DrawObject, playerPos.x, playerPos.y, PLAYER_SYMBOL, PLAYER_SYMBOL_COLOR
Initialize ENDP

Update PROC
    call DetectCollision
	call UpdatePlayer
	call UpdateBullet
	call UpdateMonster
	ret
Update ENDP

HandleEvent PROC uses eax ebx
	invoke GetAsyncKeyState, 57h
	test ax, 8000h
	setz inputChar
	.IF inputChar == 0
		mov moveUp, 1
        mov faceUp, 1
        mov faceDown, 0
        mov faceLeft, 0
        mov faceRight, 0
	.ELSE
		mov moveUp, 0
	.ENDIF

	invoke GetAsyncKeyState, 53h
	test ax, 8000h
	setz inputChar
	.IF inputChar == 0
		mov moveDown, 1
        mov faceUp, 0
        mov faceDown, 1
        mov faceLeft, 0
        mov faceRight, 0
	.ELSE
		mov moveDown, 0
	.ENDIF
	
	invoke GetAsyncKeyState, 41h
	test ax, 8000h
	setz inputChar
	.IF inputChar == 0
		mov moveLeft, 1
        mov faceUp, 0
        mov faceDown, 0
        mov faceLeft, 1
        mov faceRight, 0
	.ELSE
		mov moveLeft, 0
	.ENDIF

	invoke GetAsyncKeyState, 44h
	test ax, 8000h
	setz inputChar
	.IF inputChar == 0
		mov moveRight, 1
        mov faceUp, 0
        mov faceDown, 0
        mov faceLeft, 0
        mov faceRight, 1
	.ELSE
		mov moveRight, 0
	.ENDIF

	invoke GetAsyncKeyState, 4Ah
	test ax, 8000h
	setz inputChar
	.IF inputChar == 0
        mov bl, shootPeriod
        .IF shootTimer >= bl
            mov shootTimer, 0
		    call Shoot
        .ENDIF
	.ENDIF

    mov bl, shootPeriod
    .IF shootTimer < bl
        inc shootTimer
    .ENDIF

    ret
HandleEvent ENDP

Draw PROC uses eax ebx ecx edx esi
	call DrawPlayer
	call DrawBullet
	call DrawMonster
    call ShowScore
	ret
Draw ENDP

ShowScore PROC uses eax edx
    mov eax, green
	call SetTextColor
    mov dl, MIDDLE_X
	mov dh,	DOWN_BOUND
	call Gotoxy
    mov edx, OFFSET scoreShowingPrompt
    call WriteString
    mov eax, score
    call WriteInt
    ret
ShowScore ENDP

RandInt PROC uses ebx edx,
	mini: DWORD,
	maxi: DWORD
	; return random integer in eax
	xor edx, edx

	mov eax, maxi
	call RandomRange

	mov ebx, maxi + 1
	sub ebx, mini
	div ebx

	mov eax, edx
	add eax, mini

	ret
RandInt ENDP

DrawObject PROC uses eax edx esi,
	x: BYTE,
	y: BYTE,
	symbol: BYTE,
	color: DWORD

	mov eax, color
	call SetTextColor
	
	mov dl, x
	mov dh, y
	call Gotoxy
	mov al, symbol
	call WriteChar
	ret
DrawObject ENDP

ClearPrePos PROC uses eax edx,
	x: BYTE,
	y: BYTE

	mov dl, x
	mov dh, y
	call Gotoxy
	mov al, " "
	call WriteChar
	ret
ClearPrePos ENDP

DetectCollision PROC uses eax ebx ecx edx esi
    mov esi, OFFSET monsterGrp.grp
	movsx ecx, monsterGrp.sz
	mov ebx, TYPE monsterGrp.grp
    .IF ecx != 0
	    monsterPlayerCollision:
		    test BYTE PTR [esi + 4], 1
		    jz next

            mov al, BYTE PTR [esi + 2]
            mov ah, BYTE PTR [esi + 3]

            .IF al == playerPos.x
                .IF ah == playerPos.y
                    sub playerHealth, MONSTER_DAMAGE
                    mov BYTE PTR [esi + 4], 0
                .ENDIF
            .ENDIF


		    next:
			    add esi, ebx
	    loop monsterPlayerCollision
    .ENDIF

    mov esi, OFFSET bulletGrp.grp
    movsx ecx, bulletGrp.sz
    .IF ecx != 0
        bulletMonsterCollision:
            mov edi, OFFSET monsterGrp.grp
            mov eax, ecx

            test BYTE PTR [esi + 5], 1
            jz bulletMonsterCollisionNext

            movsx ecx, monsterGrp.sz
            innerBMC:
                test BYTE PTR [edi + 4], 1
                jz innerBMCNext

                mov bl, BYTE PTR [esi + 3] 
                mov bh, BYTE PTR [esi + 4]

                .IF bl == BYTE PTR [edi + 2]
                    .IF bh == BYTE PTR [edi + 3]
                        mov bh, BYTE PTR [edi + 1]
                        .IF bh <= bulletDamage
                            invoke ClearPrePos, BYTE PTR [esi + 3], BYTE PTR [esi + 4]
                            invoke ClearPrePos, BYTE PTR [edi + 2], BYTE PTR [esi + 3]
                            mov BYTE PTR [edi + 4], 0
                            mov BYTE PTR [esi + 5], 0
                            inc score
                        .ELSE
                            sub bh, bulletDamage
                            mov BYTE PTR [edi + 1], bh
                        .ENDIF
                    .ENDIF
                .ENDIF

                sub bl, BYTE PTR [esi]
                sub bh, BYTE PTR [esi + 1]

                .IF bl == BYTE PTR [edi + 2]
                    .IF bh == BYTE PTR [edi + 3]
                        mov bh, BYTE PTR [edi + 1]
                        .IF bh <= bulletDamage
                            invoke ClearPrePos, BYTE PTR [esi + 3], BYTE PTR [esi + 4]
                            invoke ClearPrePos, BYTE PTR [edi + 2], BYTE PTR [edi + 3]
                            mov BYTE PTR [edi + 4], 0
                            mov BYTE PTR [esi + 5], 0
                            inc score
                        .ELSE
                            sub bh, bulletDamage
                            mov BYTE PTR [edi + 1], bh
                        .ENDIF
                    .ENDIF
                .ENDIF

                innerBMCNext:
                    mov ebx, TYPE monsterGrp.grp
                    add edi, ebx
            dec ecx
            jne innerBMC
            
            bulletMonsterCollisionNext:
                mov ebx, TYPE bulletGrp.grp
                add esi, ebx
                mov ecx, eax
        dec ecx
        jne bulletMonsterCollision
    .ENDIF

    ret
DetectCollision ENDP

GenerateMonster PROC uses eax ebx ecx esi
	.IF monsterGrp.sz < MONSTER_MAX_NUM
		inc monsterGrp.sz
	.ENDIF
	
	mov esi, OFFSET monsterGrp.grp
	movsx ecx, monsterGrp.sz
	mov ebx, TYPE monsterGrp.grp
	findAvai:
		test BYTE PTR [esi + 4], 1
		jnz next

		invoke RandInt, 0, 4
		mov BYTE PTR [esi], al
		mov BYTE PTR [esi + 4], 1

		.IF eax == 0
			;mov monsterGrp.grp[monsterGrp.sz-1].health, MONSTER_T0_HEALTH
			mov BYTE PTR [esi + 1], MONSTER_T0_HEALTH

			invoke RandInt, LEFT_BOUND + 1, RIGHT_BOUND - 1
			mov BYTE PTR [esi + 2], al
			mov BYTE PTR [esi + 3], UP_BOUND + 1
		.ELSEIF eax == 1
			;mov monsterGrp.grp[monsterGrp.sz-1].health, MONSTER_T1_HEALTH
			mov BYTE PTR [esi + 1], MONSTER_T1_HEALTH
		
			mov BYTE PTR [esi + 2], LEFT_BOUND + 1
			invoke RandInt, UP_BOUND + 1, DOWN_BOUND - 1
			mov BYTE PTR [esi + 3], al
		.ELSEIF eax == 2
			;mov monsterGrp.grp[monsterGrp.sz-1].health, MONSTER_T2_HEALTH
			mov BYTE PTR [esi + 1], MONSTER_T2_HEALTH

			mov BYTE PTR [esi + 2], RIGHT_BOUND - 1
			invoke RandInt, UP_BOUND + 1, DOWN_BOUND - 1
			mov BYTE PTR [esi + 3], al
		.ELSE
			mov BYTE PTR [esi + 1], MONSTER_T3_HEALTH

			invoke RandInt, LEFT_BOUND + 1, RIGHT_BOUND - 1
			mov BYTE PTR [esi + 2], al
			mov BYTE PTR [esi + 3], DOWN_BOUND - 1
		.ENDIF

		jmp exitLoop

		next:
			add esi, ebx
	loop findAvai

	exitLoop:
		ret
GenerateMonster ENDP

UpdateMonster PROC uses ecx eax ebx esi
	inc monsterGrp.timer
	.IF	monsterGrp.timer == MONSTER_GENERATION_PERIOD
		call GenerateMonster
		mov monsterGrp.timer, 0
	.ENDIF

	mov ebx, TYPE monsterGrp.grp
	movsx ecx, monsterGrp.sz
	mov esi, OFFSET monsterGrp.grp
	.IF ecx != 0
		moveMonster:
			test BYTE PTR [esi + 4], 1
			jz next

			invoke ClearPrePos, BYTE PTR [esi + 2], BYTE PTR [esi + 3]
			mov al, BYTE PTR [esi]
			.IF al == 0
				inc BYTE PTR [esi + 3]
			.ELSEIF al == 1
				inc BYTE PTR [esi + 2]
			.ELSEIF al == 2
				dec BYTE PTR [esi + 2]
			.ELSE
				dec BYTE PTR [esi + 3]
			.ENDIF

			mov al, BYTE PTR [esi + 2]
			.IF al == LEFT_BOUND
				mov BYTE PTR [esi + 2], LEFT_BOUND + 1
				mov BYTE PTR [esi], 1
			.ENDIF
			.IF al == RIGHT_BOUND
				mov BYTE PTR [esi + 2], RIGHT_BOUND - 1
				mov BYTE PTR [esi], 2
			.ENDIF

			mov al, BYTE PTR [esi + 3]
			.IF al == UP_BOUND
				mov BYTE PTR [esi + 3], UP_BOUND + 1
				mov BYTE PTR [esi], 0
			.ENDIF
			.IF al == DOWN_BOUND
				mov BYTE PTR [esi + 3], DOWN_BOUND - 1
				mov BYTE PTR [esi], 3
			.ENDIF
			
			next:
				add esi, ebx
		loop moveMonster
	.ENDIF

	ret
UpdateMonster ENDP

DrawMonster PROC uses eax ebx ecx edx esi
	mov ebx, TYPE monsterGrp.grp
	movsx ecx, monsterGrp.sz
	mov esi, OFFSET monsterGrp.grp
	.IF ecx != 0
		drawMonster:
			test BYTE PTR [esi + 4], 1
			jz next
			mov al, BYTE PTR [esi]

            mov al, BYTE PTR [esi + 4]

            mov al, BYTE PTR [esi]

			.IF al == 0
				invoke DrawObject, BYTE PTR [esi + 2], BYTE PTR [esi + 3], MONSTER_T0_SYMBOL, MONSTER_T0_SYMBOL_COLOR
			.ELSEIF al == 1
				invoke DrawObject, BYTE PTR [esi + 2], BYTE PTR [esi + 3], MONSTER_T1_SYMBOL, MONSTER_T1_SYMBOL_COLOR
			.ELSEIF al == 2
				invoke DrawObject, BYTE PTR [esi + 2], BYTE PTR [esi + 3], MONSTER_T2_SYMBOL, MONSTER_T2_SYMBOL_COLOR
			.ELSE
				invoke DrawObject, BYTE PTR [esi + 2], BYTE PTR [esi + 3], MONSTER_T3_SYMBOL, MONSTER_T3_SYMBOL_COLOR
			.ENDIF
			
			next:
				add esi, ebx
		loop drawMonster
	.ENDIF

	ret
DrawMonster ENDP

Shoot PROC uses eax ebx ecx edx esi

	.IF bulletGrp.sz < BULLET_MAX_NUM
		inc bulletGrp.sz
	.ENDIF

	movsx ecx, bulletGrp.sz
	mov esi, OFFSET bulletGrp.grp
	mov ebx, TYPE bulletGrp.grp
	findAvai:
		test BYTE PTR [esi + 5], 1
		jnz next
		mov BYTE PTR [esi + 5], 1
		mov BYTE PTR [esi + 2], 0
        .IF faceUp == 1
            mov SBYTE PTR [esi], 0
            mov SBYTE PTR [esi + 1], -BULLET_SPEED
            mov al, playerPos.x
            mov BYTE PTR [esi + 3], al
            mov al, playerPos.y 
            dec al
            mov BYTE PTR [esi + 4], al
        .ELSEIF faceDown == 1
            mov SBYTE PTR [esi], 0
            mov SBYTE PTR [esi + 1], BULLET_SPEED
            mov al, playerPos.x
            mov BYTE PTR [esi + 3], al
            mov al, playerPos.y
            inc al
            mov BYTE PTR [esi + 4], al
        .ELSEIF faceLeft == 1
            mov SBYTE PTR [esi], -BULLET_SPEED
            mov SBYTE PTR [esi + 1], 0
            mov al, playerPos.x
            dec al
            mov BYTE PTR [esi + 3], al
            mov al, playerPos.y
            mov BYTE PTR [esi + 4], al
        .ELSE
            mov SBYTE PTR [esi], BULLET_SPEED
            mov SBYTE PTR [esi + 1], 0
            mov al, playerPos.x
            inc al
            mov BYTE PTR [esi + 3], al
            mov al, playerPos.y
            mov BYTE PTR [esi + 4], al
        .ENDIF

		jmp exitLoop
		next:
			add esi, ebx
    dec ecx
	jne findAvai

	exitLoop:
		ret
Shoot ENDP

UpdateBullet PROC uses eax ebx ecx edx esi	
	movsx ecx, bulletGrp.sz
	mov esi, OFFSET bulletGrp.grp
	mov ebx, TYPE bulletGrp.grp
	.IF ecx != 0
		moveBullet:
			test BYTE PTR [esi + 5], 1
			jz next

            mov al, BYTE PTR [esi + 2]
            .IF al < bullet_update_period
                inc BYTE PTR [esi + 2]
                jmp next
            .ENDIF

            mov BYTE PTR [esi + 2], 0

			invoke ClearPrePos, BYTE PTR [esi + 3], BYTE PTR [esi + 4]
			
			mov al, BYTE PTR [esi]
			add BYTE PTR [esi + 3], al
			mov al, BYTE PTR [esi + 1]
			add BYTE PTR [esi + 4], al

			mov al, BYTE PTR [esi + 3]
			.IF al <= LEFT_BOUND
				mov BYTE PTR [esi + 5], 0
			.ELSEIF al >= RIGHT_BOUND
				mov BYTE PTR [esi + 5], 0
			.ENDIF

			mov al, BYTE PTR [esi + 4]
			.IF al <= UP_BOUND
				mov BYTE PTR [esi + 5], 0
			.ELSEIF al >= DOWN_BOUND
				mov BYTE PTR [esi + 5], 0
			.ENDIF

			next:
				add esi, ebx
		loop moveBullet
	.ENDIF

	ret
UpdateBullet ENDP

DrawBullet PROC uses eax ebx ecx edx esi
	movsx ecx, bulletGrp.sz
	mov esi, OFFSET bulletGrp.grp
	mov ebx, TYPE bulletGrp.grp
	.IF ecx != 0
		drawBullet:
			test BYTE PTR [esi + 5], 1
			jz next

			invoke DrawObject, BYTE PTR [esi + 3], BYTE PTR [esi + 4], BULLET_SYMBOL, BULLET_SYMBOL_COLOR

			next:
				add esi, ebx
		loop drawBullet
	.ENDIF
	ret
DrawBullet ENDP

UpdatePlayer PROC uses eax edx
	.IF moveUp == 1
		invoke ClearPrePos, playerPos.x, playerPos.y
		dec playerPos.y
		.IF playerPos.y == UP_BOUND
			add playerPos.y, 1
		.ENDIF
		; invoke DrawObject, playerPos.x, playerPos.y, PLAYER_SYMBOL, PLAYER_SYMBOL_COLOR
	.ENDIF

	.IF moveDown == 1
		invoke ClearPrePos, playerPos.x, playerPos.y
		inc playerPos.y
		.IF playerPos.y == DOWN_BOUND
			sub playerPos.y, 1
		.ENDIF
		; invoke DrawObject, playerPos.x, playerPos.y, PLAYER_SYMBOL, PLAYER_SYMBOL_COLOR
	.ENDIF
	
	.IF moveLeft == 1
		invoke ClearPrePos, playerPos.x, playerPos.y
		dec playerPos.x
		.IF playerPos.x == LEFT_BOUND
			add playerPos.x, 1
		.ENDIF
		; invoke DrawObject, playerPos.x, playerPos.y, PLAYER_SYMBOL, PLAYER_SYMBOL_COLOR
	.ENDIF

	.IF moveRight == 1
		invoke ClearPrePos, playerPos.x, playerPos.y
		inc playerPos.x
		.IF playerPos.x == RIGHT_BOUND
			sub playerPos.x, 1
		.ENDIF
		; invoke DrawObject, playerPos.x, playerPos.y, PLAYER_SYMBOL, PLAYER_SYMBOL_COLOR
	.ENDIF

	ret
UpdatePlayer ENDP

DrawPlayer PROC uses eax ebx ecx edx esi
	invoke DrawObject, playerPos.x, playerPos.y, PLAYER_SYMBOL, PLAYER_SYMBOL_COLOR
	ret
DrawPlayer ENDP

DrawMap PROC uses ecx edx
	DrawBoundries:
		mov eax, red
		call SetTextColor

		mov dl, 0						;dl-x
		mov dh,	29						;dh-y
		call Gotoxy
		mov edx, OFFSET ground
		call WriteString
		mov dl, 0						;dl-x
		mov dh,	0h						;dh-y
		call Gotoxy
		mov edx, OFFSET ground
		call WriteString

		mov yline, 1
		mov ecx, 29
	
	lineFirst:
		mov dl, 0						;dl-x
		mov dh,	yline					;dh-y
		call Gotoxy
		mov al, wall
		call WriteChar
		inc yline
		loop lineFirst
		
		mov yline, 1
		mov ecx, 29
	lineSecond:
		mov dl, 75h						;dl-x
		mov dh,	yline					;dh-y
		call Gotoxy
		mov al, wall
		call WriteChar
		inc yline
		loop lineSecond

	ret
DrawMap ENDP

Menu PROC
	mov eax, red
	call SetTextColor
	call s_alphaS
    call s_alphaU
    
    call s_alphaR

    mov eax, yellow
	call SetTextColor
    call s_alphaV1
    call s_alphaI
    mov eax, green
	call SetTextColor
    call s_alphaV
    call s_alphaE
    mov eax, white
	call SetTextColor


	call SetTextColor
    mov dl,41
    mov dh,15
    call Gotoxy
    mov edx, OFFSET g_start
	call WriteString

    mov dl,38
    mov dh,17
    call Gotoxy
    mov edx, OFFSET g_welcome1
	call WriteString

    mov dl,48
    mov dh,17
    call Gotoxy
    mov edx, OFFSET g_to1
	call WriteString

    mov dl,53
    mov dh,17
    call Gotoxy
    mov edx, OFFSET g_name1
	call WriteString

    mov dl,34
    mov dh,19
    call Gotoxy
    mov edx, OFFSET Rule
	call WriteString

    mov eax,speed2      
    call Delay

    mov dl,23
    mov dh,20
    call Gotoxy
    mov edx, OFFSET line1
	call WriteString

    mov eax,speed2      
    call Delay

    mov dl,23
    mov dh,21
    call Gotoxy
    mov edx, OFFSET line2
	call WriteString

    mov eax,speed2      
    call Delay

    mov dl,23
    mov dh,22
    call Gotoxy
    mov edx, OFFSET line3
	call WriteString

    mov eax,speed2      
    call Delay

    mov dl,23
    mov dh,23
    call Gotoxy
    mov edx, OFFSET line4
	call WriteString

    mov eax,speed2      
    call Delay

    mov dl,23
    mov dh,24
    call Gotoxy
    mov edx, OFFSET line5
	call WriteString

    mov eax,speed2   
    call Delay

    mov dl,23
    mov dh,25
    call Gotoxy
    mov edx, OFFSET line6
	call WriteString

Menu ENDP

s_alphaS PROC
    mov ecx,6          
    mov dh,4           
    mov dl,12          
straightline1:  
    call Gotoxy        
    mov eax,speed1     
    call Delay
    mov edx, OFFSET bars2 
    call WriteString
    inc dl              
loop straightline1 

    mov dh,5
    mov dl,11
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    mov dh,5
    mov dl,18
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString


    mov dh,6
    mov dl,10
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString

    mov ecx,5
    mov dh,7
    mov dl,11
straightline2:
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc dl              
loop straightline2

    mov dh,8
    mov dl,17
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString

    mov dh,9
    mov dl,18
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    mov dh,9
    mov dl,10
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString

    mov ecx,6
    mov dh,10
    mov dl,11
straightline3:
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc dl              
loop straightline3
    ret
s_alphaS ENDP


s_alphaU PROC
    mov bars2_num2,4
    mov ecx,5                               
verline1:
    mov dl,22
    mov dh,bars2_num2
    call Gotoxy        
    mov eax,speed1     
    call Delay
    mov edx, OFFSET bars2 
    call WriteString 
    inc bars2_num2
loop verline1

    mov ecx,2
    mov bars2_num2,23
straightline1:
    mov dh,9
    mov dl,bars2_num2
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    add bars2_num2,6
loop straightline1

    mov ecx,5
    mov dh,10
    mov dl,24
straightline3:
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc dl              
loop straightline3
    
    mov bars2_num2,4
    mov ecx,5                               
verline2:
    mov dl,30
    mov dh,bars2_num2
    call Gotoxy        
    mov eax,speed1     
    call Delay
    mov edx, OFFSET bars2 
    call WriteString 
    inc bars2_num2
loop verline2
    ret
s_alphaU ENDP

s_alphaR PROC
    mov bars2_num2,4
    mov ecx,7                               
verline1:
    mov dl,35            
    mov dh,bars2_num2    
    call Gotoxy        
    mov eax,speed1     
    call Delay
    mov edx, OFFSET bars2 
    call WriteString 
    inc bars2_num2
loop verline1

    mov ecx,6
    mov dh,4             
    mov dl,36            
straightline1:
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc dl               
loop straightline1

    mov ecx,2
    mov bars2_num2,5
verline2:
    mov dl,42            
    mov dh,bars2_num2    
    call Gotoxy        
    mov eax,speed1     
    call Delay
    mov edx, OFFSET bars2 
    call WriteString 
    inc bars2_num2
loop verline2

    mov ecx,6
    mov dh,7             
    mov dl,36            
straightline2:
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc dl               
loop straightline2

    mov dh,8             
    mov dl,39            
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString             

    mov dh,9             
    mov dl,40            
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString   

    mov dh,10             
    mov dl,41            
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString 

    ret
s_alphaR ENDP

s_alphaV PROC
    mov ecx,3
    mov bars2_num2, 4                       
verline1:
    mov dh,bars2_num2
    mov dl,69
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num2              
loop verline1

    mov ecx,3
    mov bars2_num2, 4                       
verline2:
    mov dh,bars2_num2
    mov dl,75
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num2              
loop verline2
    
    mov ecx,4
    mov bars2_num1,69
    mov bars2_num2, 7
dia1:
    mov dl,bars2_num1
    mov dh,bars2_num2             
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num2
    inc bars2_num1               
loop dia1

 mov ecx,3
    mov bars2_num1,73
    mov bars2_num2, 9
dia2:
    mov dl,bars2_num1
    mov dh,bars2_num2             
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    dec bars2_num2
    inc bars2_num1               
loop dia2
    ret
s_alphaV ENDP

s_alphaI PROC
    
    mov ecx,7
    mov bars2_num1,58
straightline1:
    mov dl,bars2_num1 
    mov dh,4             
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num1               
loop straightline1

    mov ecx,6
    mov bars2_num2, 5                       
verline1:
    mov dh,bars2_num2
    mov dl,61
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num2              
loop verline1

    mov ecx,7
    mov bars2_num1,58
straightline2:
    mov dl,bars2_num1 
    mov dh,10             
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num1               
loop straightline2

    ret
s_alphaI ENDP

s_alphaE PROC

    mov ecx,7
    mov bars2_num2, 4                       
verline1:
    mov dh,bars2_num2
    mov dl,80
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num2              
loop verline1

    mov ecx,6
    mov bars2_num1,81
straightline1:
    mov dl,bars2_num1 
    mov dh,4             
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num1               
loop straightline1

    mov ecx,6
    mov bars2_num1,81
straightline2:
    mov dl,bars2_num1 
    mov dh,7            
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num1             
loop straightline2

    mov ecx,6
    mov bars2_num1,81
straightline3:
    mov dl,bars2_num1 
    mov dh,10            
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num1             
loop straightline3

    ret
s_alphaE ENDP

s_alphaV1 PROC
    mov ecx,3
    mov bars2_num2, 4                       
verline1:
    mov dh,bars2_num2
    mov dl,47
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num2              
loop verline1

    mov ecx,3
    mov bars2_num2, 4                       
verline2:
    mov dh,bars2_num2
    mov dl,53
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num2              
loop verline2
    
    mov ecx,4
    mov bars2_num1,47
    mov bars2_num2, 7
dia1:
    mov dl,bars2_num1
    mov dh,bars2_num2             
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    inc bars2_num2
    inc bars2_num1               
loop dia1

 mov ecx,3
    mov bars2_num1,51
    mov bars2_num2, 9
dia2:
    mov dl,bars2_num1
    mov dh,bars2_num2             
    call Gotoxy         
    mov eax,speed1      
    call Delay
    mov edx, OFFSET bars2
    call WriteString
    dec bars2_num2
    inc bars2_num1               
loop dia2
    ret
s_alphaV1 ENDP

DeadScreen PROC
	mov eax, red
	call SetTextColor
	call s_alphaD
    call s_alphaE2222
    call s_alphaA
    call s_alphaD2

    mov eax,speed4      
    call Delay

    mov dl,37
    mov dh,13
    call Gotoxy
    mov edx, OFFSET g_restart
	call WriteString

    mov eax,speed4      
    call Delay

    mov dl,38
    mov dh,15
    call Gotoxy
    mov edx, OFFSET g_exit
	call WriteString

    ret
DeadScreen ENDP

s_alphaD PROC
    mov ecx,7
    mov bars1_num2, 4                       
verline1:
    mov dh,bars1_num2
    mov dl,25
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline1

    mov ecx,4
    mov bars1_num1, 26
straightline1:
    mov dl,bars1_num1 
    mov dh,4             
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num1               
loop straightline1

    mov dl, 31
    mov dh, 5
    call Gotoxy
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString

    mov ecx,3
    mov bars1_num2, 6                       
verline2:
    mov dh,bars1_num2
    mov dl,32
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline2

    mov dl, 31
    mov dh, 9
    call Gotoxy
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString

    mov ecx,4
    mov bars1_num1, 26
straightline2:
    mov dl,bars1_num1 
    mov dh,10             
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num1               
loop straightline2

    ret
s_alphaD ENDP

s_alphaE2222 PROC
    mov ecx,7
    mov bars1_num2, 4                       
verline1:
    mov dh,bars1_num2
    mov dl,36
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline1

    mov ecx,6
    mov bars1_num1,37
straightline1:
    mov dl,bars1_num1 
    mov dh,4             
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num1               
loop straightline1

    mov ecx,6
    mov bars1_num1,37
straightline2:
    mov dl,bars1_num1 
    mov dh,7            
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num1             
loop straightline2

    mov ecx,6
    mov bars1_num1,37
straightline3:
    mov dl,bars1_num1 
    mov dh,10            
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num1             
loop straightline3

    ret
s_alphaE2222 ENDP

s_alphaA PROC
    mov ecx,2
    mov bars1_num2, 9                       
verline1:
    mov dh,bars1_num2
    mov dl,46
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline1

    mov ecx,2
    mov bars1_num2, 7 
verline2:
    mov dh,bars1_num2
    mov dl,47
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline2

mov ecx,2
    mov bars1_num2, 5 
verline3:
    mov dh,bars1_num2
    mov dl,48
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline3

    mov dl, 49
    mov dh, 4
    call Gotoxy
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    mov dl, 50
    mov dh, 4
    call Gotoxy
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString

mov ecx,2
    mov bars1_num2, 5 
verline4:
    mov dh,bars1_num2
    mov dl,51
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline4

mov ecx,2
    mov bars1_num2, 7 
verline5:
    mov dh,bars1_num2
    mov dl,52
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline5

    mov ecx,2
    mov bars1_num2, 9 
verline6:
    mov dh,bars1_num2
    mov dl,53
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline6

    mov ecx,4
    mov bars1_num1,48
straightline2:
    mov dl,bars1_num1 
    mov dh,7            
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num1             
loop straightline2
    ret
s_alphaA ENDP

s_alphaD2 PROC
    mov ecx,7
    mov bars1_num2, 4                       
verline1:
    mov dh,bars1_num2
    mov dl,58
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline1

    mov ecx,4
    mov bars1_num1, 59
straightline1:
    mov dl,bars1_num1 
    mov dh,4             
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num1               
loop straightline1

    mov dl, 64
    mov dh, 5
    call Gotoxy
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString

    mov ecx,3
    mov bars1_num2, 6                       
verline2:
    mov dh,bars1_num2
    mov dl,65
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num2              
loop verline2

    mov dl, 64
    mov dh, 9
    call Gotoxy
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString

    mov ecx,4
    mov bars1_num1, 59
straightline2:
    mov dl,bars1_num1 
    mov dh,10             
    call Gotoxy         
    mov eax,speed3      
    call Delay
    mov edx, OFFSET bars1
    call WriteString
    inc bars1_num1               
loop straightline2

    ret
s_alphaD2 ENDP

END main