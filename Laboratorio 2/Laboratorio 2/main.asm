/*
* Laboratorio 2.asm
*
* Creado: 11/02/2026
* Autor : Heber Poz
* Descripción: Contador de display de 7 segmentos
*/
/****************************************/
// Encabezado (Definición de Registros, Variables y Constantes)

.include "M328PDEF.inc"

.cseg
.org 0x0000
    RJMP SETUP              

.org 0x0006                
    RJMP ISR_PCINT0         ; Salta a  rutina cuando PB0 o PB1 cambien

//Tabla de 7 segmentos
Table7seg:
    .db 0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0X07, 0x7F, 0x6F, 0x77, 0x7C, 0x39, 0x5E, 0x79, 0x71

 /****************************************/
// Configuración de la pila
	LDI R16, LOW(RAMEND)
    OUT SPL, R16
    LDI R16, HIGH(RAMEND)
    OUT SPH, R16
SETUP:

    // Configuración Reloj (Prescaler)
    LDI R16, (1<<CLKPCE)
    STS CLKPR, R16
    LDI R16, 0b0000_0011    ; Divisor 8
    STS CLKPR, R16

    //CONFIGURACIÓN DE PUERTOS

	// DISPLAY
    LDI R16, 0xFF
    OUT DDRD, R16

    // ENTRADAS
    CBI DDRB, 0     ; PB0 Entrada
    SBI PORTB, 0    ; PB0 Pull-up ON
    CBI DDRB, 1     ; PB1 Entrada
    SBI PORTB, 1    ; PB1 Pull-up ON

    //Habilitar interrpciones
    LDI R16, (1 << PCIE0)	; Habilitamos PCIE0 en PCICR
    STS PCICR, R16

    
	// Habilitar pines especificos para las interrupciones en PCMSK0, PB0 y PB1
    LDI R16, (1 << PCINT0) | (1 << PCINT1)
    STS PCMSK0, R16

    //
    SEI

    LDI R19, 0x00           ; Variables iniciales
    RCALL DISPLAY

/****************************************/
// Loop Infinito
MAIN_LOOP:
  
    ;NOP
    RJMP MAIN_LOOP

/****************************************/
// NON-Interrupt subroutines

/****************************************/
// Interrupt routines


ISR_PCINT0:
    //Guardar
    PUSH R16
    IN R16, SREG
    PUSH R16

    //Antirebote
    RCALL DELAY
 
    //Verificar que botón se presiomo
    //Incrementar
    SBIS PINB, 0        ;Si PINB0 es 0 Incrementamos
    RJMP INCREMENTAR     

    //Decrementar
    SBIS PINB, 1        ;Si PINB1 es 0 Incrementamos
    RJMP DECREMENTAR    

    RJMP FIN_ISR

INCREMENTAR:
    INC R19
    ANDI R19, 0x0F          ; Limitar a 0-F
    RCALL DISPLAY
   
    RJMP CLICK ;Esperamos a que suelte para no contar múltiple

DECREMENTAR:
    DEC R19
    ANDI R19, 0x0F
    RCALL DISPLAY
    RJMP CLICK

CLICK:
    //Bloqueo simple dentro de la ISR para asegurar un solo conteo por click
    SBIS PINB, 0
    RJMP CLICK
    SBIS PINB, 1
    RJMP CLICK

FIN_ISR:
    POP R16
    OUT SREG, R16
    POP R16
    RETI                    

DISPLAY:
    LDI ZH, HIGH(Table7seg << 1)
    LDI ZL, LOW(Table7seg << 1)
    LDI R16, 0x00
    ADD ZL, R19
    ADC ZH, R16
    LPM R18, Z
    OUT PORTD, R18
    RET

DELAY:
    LDI R20, 0xFF           

LOOPDELAY: 
	DEC R20
    BRNE LOOPDELAY
    RET
/****************************************/