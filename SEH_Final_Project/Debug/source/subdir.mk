################################################################################
# Automatically-generated file. Do not edit!
################################################################################

# Add inputs and outputs from these tool invocations to the build variables 
C_SRCS += \
../source/SEH_Final_Project.c \
../source/semihost_hardfault.c 

S_SRCS += \
../source/led_control.s 

C_DEPS += \
./source/SEH_Final_Project.d \
./source/semihost_hardfault.d 

OBJS += \
./source/SEH_Final_Project.o \
./source/led_control.o \
./source/semihost_hardfault.o 


# Each subdirectory must supply rules for building sources it contributes
source/%.o: ../source/%.c source/subdir.mk
	@echo 'Building file: $<'
	@echo 'Invoking: MCU C Compiler'
	arm-none-eabi-gcc -DCPU_MK66FN2M0VMD18 -DCPU_MK66FN2M0VMD18_cm4 -DSDK_OS_BAREMETAL -DSDK_DEBUGCONSOLE=1 -DCR_INTEGER_PRINTF -DPRINTF_FLOAT_ENABLE=0 -DSERIAL_PORT_TYPE_UART=1 -D__MCUXPRESSO -D__USE_CMSIS -DDEBUG -D__REDLIB__ -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\board" -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\source" -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\drivers" -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\component\uart" -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\device" -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\CMSIS" -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\component\serial_manager" -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\component\lists" -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\utilities" -O0 -fno-common -g3 -gdwarf-4 -Wall -c -ffunction-sections -fdata-sections -fno-builtin -fmerge-constants -fmacro-prefix-map="$(<D)/"= -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb -D__REDLIB__ -fstack-usage -specs=redlib.specs -MMD -MP -MF"$(@:%.o=%.d)" -MT"$(@:%.o=%.o)" -MT"$(@:%.o=%.d)" -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '

source/%.o: ../source/%.s source/subdir.mk
	@echo 'Building file: $<'
	@echo 'Invoking: MCU Assembler'
	arm-none-eabi-gcc -c -x assembler-with-cpp -D__REDLIB__ -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\board" -I"C:\Users\gagan\Documents\MCUXpressoIDE_25.6.136\workspace\SEH_Final_Project\source" -g3 -gdwarf-4 -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb -D__REDLIB__ -specs=redlib.specs -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '


clean: clean-source

clean-source:
	-$(RM) ./source/SEH_Final_Project.d ./source/SEH_Final_Project.o ./source/led_control.o ./source/semihost_hardfault.d ./source/semihost_hardfault.o

.PHONY: clean-source

