/*
* Prelab2.asm
*
* Creado: 10/02/2026
* Autor : Heber Poz
* Descripción: Contador binario de 4 bits con incrementos de 100 ms
*/

.include "M328PDEF.inc"     // Definiciones ATMega328P

.dseg
.org SRAM_START

.cseg
.org 0x0000

/**************/
// Configuración de la pila
    LDI     R16, LOW(RAMEND)
    OUT     SPL, R16
    LDI     R16, HIGH(RAMEND)
    OUT     SPH, R16

/**************/
// Configuracion MCU
SETUP:

	//OUTPUTS EN PORT B
    LDI R16, 0x0F   
    OUT DDRB, R16  

	//VARIABLES
    CLR R17         ; Contador binario (0-15)
    CLR R18         ; Contador de milisegundos (0-100)

	// INCIAR TIMER
    RCALL TIMER0_INIT

/**************/
// Loop Infinito
MAIN_LOOP:
	// ESRPERA DE 1 MS
    SBIS TIFR0, OCF0A
    RJMP MAIN_LOOP    

	//INICIO LUEGO DE 1 MS
    SBI TIFR0, OCF0A 
	   
     // CONTAR TIEMPA
    INC R18             ; Sumamos 1ms
    CPI R18, 100      
    BRNE MAIN_LOOP      

	// LUEGO DE 100 MS REINICIA CUENTA
    CLR R18         

	// CONTADOR BINARIO
    INC R17             ; Sumar 1 al contador visual
    ANDI R17, 0x0F     

	// SALIDA AL PORTB
    OUT PORTB, R17     

    RJMP MAIN_LOOP   

/**************/
// NON-Interrupt subroutines

TIMER0_INIT:
    // CONFIGURAR PARA 1 MS
    LDI R16, (1 << WGM01)
    OUT TCCR0A, R16

	// PRESCALER DE 64
    LDI R16, (1 << CS01) | (1 << CS00)
    OUT TCCR0B, R16

	// VALOR DE COMPARACIÓN
    LDI R16, 249
    OUT OCR0A, R16

    // Iniciar en 0
    LDI R16, 0x00
    OUT TCNT0, R16

    RET

/**************/
// Interrupt routines