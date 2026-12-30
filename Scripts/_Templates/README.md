# Development Environment Script Templates

Every folder should have a README.md that describes the purpose of the folder and the scripts inside it.

## TODO

> Document the purpose of each Template.

## PowershellTemplate.ps1

Use this powershell script as the basis of all new scripts.

## Test-Template.ps1

Every powershell script should have a matching test script.

Script naming convention: ```CsLib-{Module-Name}.ps1```
Test Script name: ```Test-CsLib-{Module-Name}.ps1```

## CsLib.Settings.Create.ps1, CsLib.Settings.Default.psd1

These scripts appear to be the beginnings for managing _Config and ```_Private``` paths so
that data files (.psd1) can be used to tailor the setup behaviour without continually modifying the standard repo.

This script may not be aligned with the latest ```_Install``` scripts.
