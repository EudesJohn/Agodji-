param([string]$File='personnages')
& "$env:LOCALAPPDATA\Programs\blender-4.5.9-windows-x64\blender.exe" -b --factory-startup -t 3 --python-exit-code 1 -P "$PSScriptRoot\$File.py" -- @args
exit $LASTEXITCODE
