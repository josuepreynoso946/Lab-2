/*
* Post Laboratorio 2.asm
*
* Creado: 15/02/2026
* Autor : Heber Poz
* Descripción: Contador display de 7 segmentos en conjunto a contador binario 
*/
/****************************************/
// Encabezado (Definición de Registros, Variables y Constantes)
.include "M328PDEF.inc"     // Include definitions specific to ATMega328P

.cseg
.org 0x0000
    RJMP SETUP              

.org 0x0006                 ; Interrupción Botones en Port B
    RJMP ISR_PCINT0

.org 0x0020                 ; Interrupción Timer0
    RJMP ISR_TIMER0

	//Tabla de 7 segmentos
Table7seg:
    .db 0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0X07, 0x7F, 0x6F, 0x77, 0x7C, 0x39, 0x5E, 0x79, 0x71


/****************************************/
// Configuración de la pila
    LDI R16, LOW(RAMEND)
    OUT SPL, R16
    LDI R16, HIGH(RAMEND)
    OUT SPH, R16
/****************************************/
// Configuracion MCU
SETUP: 
	// Configurar el reloj a 16MHz
    LDI R16, (1<<CLKPCE)	; Activar el Prescale Chage Enable
    STS CLKPR, R16			; Habilitamos el cambio
    LDI R16, 0              ; Prescaler 1 (Velocidad completa), No hubo división
    STS CLKPR, R16			; Aplicamos el cambio de velocidad

    //OUTPUTS
    LDI R16, 0xFF
    OUT DDRD, R16           ; PORTD Display
    
    LDI R16, 0x0F
    OUT DDRC, R16           ; PORTC Contador Binario
		
	
    LDI R16, 0x20           
    OUT DDRB, R16			; PB5 para led 
	
	//INPUTS
    SBI PORTB, 0            ; Pull-up PB0
    SBI PORTB, 1            ; Pull-up PB1

    //INTERRUPCIONES
    LDI R16, (1 << PCIE0)   ; Activar PCINT0 (Port B)
    STS PCICR, R16			; 
    LDI R16, (1 << PCINT0) | (1 << PCINT1) ; Definimos en donde van a estar la interrupciones
    STS PCMSK0, R16			; Le aplicamos una máscara a grupo B para limitar en donde van a estar las interrupciones
	
	//Timer a 100ms
    LDI R16, 0x00
    OUT TCCR0A, R16			; Enviar registro al control A 
    LDI R16, 0x05           ; Prescaler 1024, 0b101 lo cual dividide 16M entre 1024= 15625k
    OUT TCCR0B, R16			; Enviar el registro a registro de control B
    LDI R16, 6              ; Empezar en 6 para contar 250 pasos, 256-6 = 250
    OUT TCNT0, R16			; Enviar el registro al contador
    
    LDI R16, (1<<TOIE0)     ; Habilitar Int Timer, que habilita la interrupción por desbordamiento 
    STS TIMSK0, R16			; Lo guardamos en la máscara del timer, usamos STS debido que es en un resgistro alto

    //VARIABLES
    LDI R19, 1              ; Valor Display
    CLR R17                 ; Contador de Segundos (Binario)
    CLR R20                 ; Contador de ms (para llegar a 1s)
    
    SEI                     ; Global Interrupts
    RCALL DISPLAY           ; Mostrar el 0 inicial

/****************************************/
// Loop Infinito
MAIN_LOOP:
    NOP
    RJMP MAIN_LOOP

/****************************************/
// NON-Interrupt subroutines
ISR_TIMER0:
    PUSH R16
    IN R16, SREG
    PUSH R16

    // Recargar Timer
    LDI R16, 6
    OUT TCNT0, R16

    //Contar veces para llegar a 1 Segundo
    INC R20
    CPI R20, 61		; 16ms * 61 veces = ~1 segundo
    BRNE FIN
    CLR R20         ; Reiniciar cuenta ms al pasar 1s
    INC R17			; Incrementar Contador binario	
    CP R17, R19            ; Conparamos los registros del contador binario y del display
    BRNE ACTUALIZARLEDS    ; Si no son iguales, solo muestra leds

    CLR R17                ; Si son iguales reinicia el contador binario a 0
    
    SBIS PINB, 5            ; Chequear estado actual del pin 13, salta si el bit es 1
    RJMP PRENDER			; Salta a prender si SBIS = 0
    CBI PORTB, 5            ; Pone el bit en 0
    RJMP ACTUALIZARLEDS

PRENDER:
    SBI PORTB, 5            ; Prender
	RJMP ACTUALIZARLEDS	

ACTUALIZARLEDS:
    OUT PORTC, R17          ; Mostrar salidas en leds conectados al PORTC

FIN:
    POP R16					; Saca el ultimo valor de la pila y lo mete a R16
    OUT SREG, R16			; El R16 de la pila lo mete al Status Register
    POP R16					; Regresa el valor original de R16
    RETI

// Interrupciones de los botones en el PORTB
ISR_PCINT0:
    PUSH R16		; Guarda R16 en la pila
    IN R16, SREG	; En R16 metemos lo que hay en SREG
    PUSH R16		; Guarda las banderas en la pila

    RCALL DELAY		;Llamos a la funcion Delay

    SBIS PINB, 0            ; Incrementamos el registo 
    INC R19
   
    SBIS PINB, 1            ; Decrementamos el registo
    DEC R19

    ANDI R19, 0x0F          ; Máscata para limitar hasta el donde de los registros
    
    RCALL DISPLAY
    
    CLR R17                 ; Reiniciar el contador
    OUT PORTC, R17			; Enviamos R17 al registro R17

// Funcion de detectar si se ha soltado en el Push Bottom
ESPERARSOLTAR:
    SBIS PINB, 0 ; Salta si el bit en PINB0 es 1
    RJMP ESPERARSOLTAR
    SBIS PINB, 1 ; Salta si el bit en PINB1 es 1
    RJMP ESPERARSOLTAR

    POP R16 
    OUT SREG, R16
    POP R16
    RETI

/****************************************/
// Interrupt routines
DISPLAY:
    PUSH R16	
    PUSH ZH
    PUSH ZL			;Guardamos los valores originales en la pila
    
	LDI ZH, HIGH(Table7seg << 1)															
	LDI ZL, LOW(Table7seg << 1)		; Apuntamos el putero z

    LDI R16, 0			; Preparamos el registro agregandole 0
    ADD ZL, R19			; Le agregamos al registro bajo de Z el número guardado
    ADC ZH, R16			; Le agregamos al registro alto el acarreo
	 
    LPM R18, Z			; Al R18 del cargamos el registro Z
    OUT PORTD, R18		; en el PORTD Enviamos el resultado

    POP ZL				
    POP ZH
    POP R16				; Cargamos los valores originales
    RET

DELAY:
    LDI R23, 0xFF 
	LDI R24, 0XFF	          ; Delay corto
LOOP2: 
	DEC R24
	BRNE LOOP2
	DEC R23
    BRNE LOOP2
    RET
/****************************************/