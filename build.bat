@echo off
nasm -f bin src\mario.asm -o MARIO.COM -i src\
if errorlevel 1 goto failed

echo Compilation successful!
goto done

:failed
echo Compilation failed!

:done
