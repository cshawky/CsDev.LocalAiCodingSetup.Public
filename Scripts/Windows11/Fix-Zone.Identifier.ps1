<#
.SYNOPSIS
    Removes Mark of the Web (Zone.Identifier stream) from files recursively under the current folder.

.DESCRIPTION
    Scans every file under the current folder, including hidden and system files.
    Files that carry a Zone.Identifier stream are unblocked with Unblock-File.
    Each action is written to a dated log file in the current folder.
    Standalone: no external library required.

.EXAMPLE
    .\Fix-Zone.Identifier.ps1

.NOTES
    Version:        1.0.0
    Author:         CShawky
    Created:        2026-12-03
    Last Modified:  2026-12-03
    Changes:        1.0.0 Initial version
#>

$log = foreach ($f in Get-ChildItem -LiteralPath . -File -Recurse -Force) {
    $hasZone = try {
        Get-Item -LiteralPath $f.FullName -Stream * -ErrorAction Stop |
            Where-Object Stream -eq 'Zone.Identifier'
    } catch { $null }

    if ($hasZone) {
        try {
            Unblock-File -LiteralPath $f.FullName -ErrorAction Stop
            "REMOVED Zone Identifier for  $($f.FullName)"
        }
        catch {
            "FAILED TO REMOVE Zone Identifier for  $($f.FullName) : $($_.Exception.Message)"
        }
    }
}
$log | Tee-Object -FilePath ".\zone-Identifier-$env:COMPUTERNAME-$(Get-Date -Format yyyy-MM-dd).log"

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
