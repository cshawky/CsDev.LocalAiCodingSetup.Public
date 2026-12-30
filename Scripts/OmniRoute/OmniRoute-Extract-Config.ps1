#Requires -Version 5.1

<#+
.SYNOPSIS
    Export a safe, allow-listed OmniRoute configuration inventory.

.DESCRIPTION
    Reads provider connections, explicit provider-model configuration and
    combos from the local OmniRoute management API.

    Produces:
      1. A minimal allow-listed JSON inventory.
      2. A concise Markdown inventory.

    The script does not serialize or write the raw OmniRoute responses.
    Only these fields can reach the output files:
      - ProviderType
      - ConnectionName
      - ModelName
      - ComboName
      - Non-sensitive snapshot metadata

    The management credential must be an oma_live_ scoped access token whose
    server-reported scope is exactly read.

.PARAMETER OmniRouteManagementUrl
    OmniRoute management listener.
    Default: http://127.0.0.1:20128

.PARAMETER OutputPath
    Directory for generated inventory files.

.PARAMETER ManagementToken
    Read-only oma_live_ management token. Defaults to the current-process
    OMNIROUTE_MANAGEMENT_TOKEN value, then the persistent Windows User value.

.PARAMETER Quiet
    Suppresses routine informational messages.

.NOTES
    Version: 0.11.0
    Author: CShawky / Microsoft 365 Copilot
    Last Modified: 2026-11-15

    Windows PowerShell 5.1 compatible.
    Requires CsLib.All-Modules.ps1.

    This is a documentation inventory, not an OmniRoute backup or restore file.
#>

[CmdletBinding()]
param(
    [string]$OmniRouteManagementUrl = 'http://127.0.0.1:20128',
    [string]$OutputPath = 'C:\Dev\Temp',
    [string]$ManagementToken = $env:OMNIROUTE_MANAGEMENT_TOKEN,
    [switch]$Quiet
)


#region MANAGED: Managed-Include-CsLib.All-Modules.ps1
#<codesnippet id="CsLib.All-Modules">
###############################################################################
# Standard Script Library Include Version 1.2.0
$includeDir = if ($env:CSDEV_INCLUDE) { $env:CSDEV_INCLUDE } else { Join-Path $PSScriptRoot '..\_Include' }
$includePath = Join-Path $includeDir 'CsLib.All-Modules.ps1'
if (-not (Test-Path -LiteralPath $includePath)) {
    Write-Error "CsLib.All-Modules.ps1 not found: $includePath"
    exit 1
}
# The caller's -WhatIf must not suppress log reset or alias creation while loading
$savedWhatIf = $WhatIfPreference
$WhatIfPreference = $false
. $includePath
$WhatIfPreference = $savedWhatIf
LogInfo "Loaded: $includePath" -ForegroundColor Green
LogPaths
###############################################################################
#</codesnippet>
#endregion MANAGED: Managed-Include-CsLib.All-Modules.ps1

#region Configuration

$Endpoints = [ordered]@{
    Providers      = '/api/providers'
    ProviderModels = '/api/provider-models'
    Combos         = '/api/combos'
}

$SecretPatterns = @(
    '(?i)\bBearer\s+[A-Za-z0-9._~+/-]+=*',
    '(?i)\boma_live_[A-Za-z0-9_-]+',
    '(?i)\bsk-ant-[A-Za-z0-9_-]+',
    '(?i)\bsk-[A-Za-z0-9_-]{12,}',
    '(?i)\bdapi[a-f0-9]{20,}',
    '(?i)\bgh[pousr]_[A-Za-z0-9]{20,}',
    '(?i)\bxox[baprs]-[A-Za-z0-9-]{10,}',
    '(?i)-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----'
)

#endregion


#region Functions

function Join-OmniRouteUri {
    param(
        [Parameter(Mandatory = $true)]
        [string]$BaseUrl,

        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    return $BaseUrl.TrimEnd('/') + '/' + $Path.TrimStart('/')
}


function Get-HttpStatusCode {
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ErrorRecord]$ErrorRecord
    )

    if ($null -eq $ErrorRecord.Exception.Response) {
        return $null
    }

    try {
        return [int]$ErrorRecord.Exception.Response.StatusCode
    }
    catch {
        return $null
    }
}


function Invoke-OmniRouteGet {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $Uri = Join-OmniRouteUri `
        -BaseUrl $OmniRouteManagementUrl `
        -Path $Path

    LogInfo "GET $Uri" -Quiet:$Quiet

    return Invoke-RestMethod `
        -Method Get `
        -Uri $Uri `
        -Headers @{ Authorization = "Bearer $ManagementToken" } `
        -ErrorAction Stop
}


function Assert-ReadOnlyManagementToken {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Token
    )

    LogInfo '--- Verify read-only management credential ---' -Quiet:$Quiet

    if ([string]::IsNullOrWhiteSpace($Token)) {
        throw 'CRITICAL SECURITY ERROR: OMNIROUTE_MANAGEMENT_TOKEN is not set.'
    }

    if ($Token -notmatch '^oma_live_') {
        throw (
            'CRITICAL SECURITY ERROR: Snapshot credential must be an ' +
            'OmniRoute oma_live_ scoped access token. Inference API keys ' +
            '(sk-...) are prohibited for this script.'
        )
    }

    try {
        $WhoAmI = Invoke-OmniRouteGet -Path '/api/cli/whoami'
    }
    catch {
        $StatusCode = Get-HttpStatusCode -ErrorRecord $_
        throw (
            'CRITICAL SECURITY ERROR: Unable to verify the OmniRoute token ' +
            "via /api/cli/whoami (HTTP $StatusCode). $($_.Exception.Message)"
        )
    }

    $ScopeProperty = $WhoAmI.PSObject.Properties['scope']

    if ($null -eq $ScopeProperty) {
        throw (
            'CRITICAL SECURITY ERROR: /api/cli/whoami did not return scope. ' +
            'Token privilege cannot be verified.'
        )
    }

    $Scope = [string]$ScopeProperty.Value

    if ([string]::IsNullOrWhiteSpace($Scope)) {
        throw 'CRITICAL SECURITY ERROR: OmniRoute returned an empty token scope.'
    }

    $Scope = $Scope.Trim().ToLowerInvariant()

    if ($Scope -ne 'read') {
        throw (
            "CRITICAL SECURITY ERROR: OmniRoute reports token scope '$Scope'. " +
            "This inventory utility requires exactly 'read'."
        )
    }

    LogInfo "PASS OmniRoute confirms management token scope: $Scope" `
        -ForegroundColor Green `
        -Quiet:$Quiet
}


function Invoke-RequiredCapture {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    LogInfo "--- Capture $Name ---" -Quiet:$Quiet

    try {
        $Result = Invoke-OmniRouteGet -Path $Path
    }
    catch {
        $StatusCode = Get-HttpStatusCode -ErrorRecord $_
        throw (
            "Unable to capture required section '$Name' (HTTP $StatusCode). " +
            $_.Exception.Message
        )
    }

    if ($null -eq $Result) {
        throw "OmniRoute returned no data for required section '$Name'."
    }

    LogInfo "PASS $Name" -ForegroundColor Green -Quiet:$Quiet
    return $Result
}


function ConvertTo-ProviderTypeName {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ProviderId
    )

    switch -Regex ($ProviderId) {
        '^openai-compatible'      { return 'OpenAI Compatible' }
        '^anthropic-compatible'   { return 'Anthropic Compatible' }
        '^(agy|antigravity)$'     { return 'Antigravity' }
        '^openrouter$'            { return 'OpenRouter' }
        '^opencode-zen$'          { return 'OpenCode Zen' }
        '^kilocode$'              { return 'Kilo Code' }
        '^tavily-search$'         { return 'Tavily Search' }
        '^huggingface$'           { return 'Hugging Face' }
        '^huggingchat$'           { return 'HuggingChat' }
        '^gemini-web$'            { return 'Gemini Web' }
        '^claude-web$'            { return 'Claude Web' }
        '^nvidia$'                { return 'NVIDIA' }
        '^groq$'                  { return 'Groq' }
        '^kiro$'                  { return 'Kiro' }
        '^cline$'                 { return 'Cline' }
        '^deepseek$'              { return 'DeepSeek' }
        '^moonshot$'              { return 'Moonshot' }
        '^openai$'                { return 'OpenAI' }
        '^anthropic$'             { return 'Anthropic' }
        '^google$'                { return 'Google' }
        default                   { return $ProviderId }
    }
}


function New-SafeInventory {
    <#
        Convert rich OmniRoute API responses to a strict allow-listed object.
        No arbitrary source properties are copied into the result.
    #>
    param(
        [Parameter(Mandatory = $true)]
        $ProvidersResponse,

        [Parameter(Mandatory = $true)]
        $ProviderModelsResponse,

        [Parameter(Mandatory = $true)]
        $CombosResponse
    )

    $Connections = @($ProvidersResponse.connections)

    $ProviderRows = New-Object System.Collections.ArrayList
    $ProviderMap = @{}
    $ProviderSeen = @{}

    foreach ($Connection in $Connections) {
        $ProviderId = [string]$Connection.provider
        $ConnectionName = [string]$Connection.name

        if ([string]::IsNullOrWhiteSpace($ProviderId) -or
            [string]::IsNullOrWhiteSpace($ConnectionName)) {
            continue
        }

        $ProviderType = ConvertTo-ProviderTypeName -ProviderId $ProviderId
        $RowKey = "$ProviderType`u{001f}$ConnectionName"

        if (-not $ProviderSeen.ContainsKey($RowKey)) {
            [void]$ProviderRows.Add([PSCustomObject][ordered]@{
                ProviderType  = $ProviderType
                ConnectionName = $ConnectionName
            })
            $ProviderSeen[$RowKey] = $true
        }

        if (-not $ProviderMap.ContainsKey($ProviderId)) {
            $ProviderMap[$ProviderId] = New-Object System.Collections.ArrayList
        }

        [void]$ProviderMap[$ProviderId].Add([PSCustomObject]@{
            ProviderType   = $ProviderType
            ConnectionName = $ConnectionName
        })
    }

    $ModelRows = New-Object System.Collections.ArrayList
    $ModelSeen = @{}
    $ModelsProperty = $ProviderModelsResponse.PSObject.Properties['models']

    if ($null -ne $ModelsProperty -and $null -ne $ProviderModelsResponse.models) {
        foreach ($ProviderProperty in $ProviderModelsResponse.models.PSObject.Properties) {
            $ProviderId = [string]$ProviderProperty.Name

            if (-not $ProviderMap.ContainsKey($ProviderId)) {
                continue
            }

            foreach ($Model in @($ProviderProperty.Value)) {
                $ModelName = [string]$Model.name

                if ([string]::IsNullOrWhiteSpace($ModelName)) {
                    $ModelName = [string]$Model.id
                }

                if ([string]::IsNullOrWhiteSpace($ModelName)) {
                    continue
                }

                foreach ($Connection in @($ProviderMap[$ProviderId])) {
                    $RowKey = (
                        "$($Connection.ProviderType)`u{001f}" +
                        "$($Connection.ConnectionName)`u{001f}$ModelName"
                    )

                    if (-not $ModelSeen.ContainsKey($RowKey)) {
                        [void]$ModelRows.Add([PSCustomObject][ordered]@{
                            ProviderType   = $Connection.ProviderType
                            ConnectionName = $Connection.ConnectionName
                            ModelName      = $ModelName
                        })
                        $ModelSeen[$RowKey] = $true
                    }
                }
            }
        }
    }

    $ComboRows = New-Object System.Collections.ArrayList
    $ComboSeen = @{}

    foreach ($Combo in @($CombosResponse.combos)) {
        $ComboName = [string]$Combo.name

        if ([string]::IsNullOrWhiteSpace($ComboName)) {
            continue
        }

        if (-not $ComboSeen.ContainsKey($ComboName)) {
            [void]$ComboRows.Add([PSCustomObject][ordered]@{
                ComboName = $ComboName
            })
            $ComboSeen[$ComboName] = $true
        }
    }

    $ComboModelRows = New-Object System.Collections.ArrayList
    $ComboModelSeen = @{}

    foreach ($Combo in @($CombosResponse.combos)) {
        $ComboName = [string]$Combo.name

        if ([string]::IsNullOrWhiteSpace($ComboName)) {
            continue
        }

        foreach ($ComboModel in @($Combo.models)) {
            $Kind = [string]$ComboModel.kind

            if ($Kind -eq 'combo-ref') {
                $ReferencedComboName = [string]$ComboModel.comboName

                if ([string]::IsNullOrWhiteSpace($ReferencedComboName)) {
                    continue
                }

                $RowKey = "$ComboName`u{001f}combo-ref`u{001f}$ReferencedComboName"

                if (-not $ComboModelSeen.ContainsKey($RowKey)) {
                    [void]$ComboModelRows.Add([PSCustomObject][ordered]@{
                        ComboName            = $ComboName
                        Kind                 = 'Combo Reference'
                        ProviderType         = $null
                        ModelName            = $null
                        ReferencedComboName   = $ReferencedComboName
                    })
                    $ComboModelSeen[$RowKey] = $true
                }

                continue
            }

            if ($Kind -ne 'model') {
                continue
            }

            $ProviderId = [string]$ComboModel.providerId
            $ModelName = [string]$ComboModel.model

            if ([string]::IsNullOrWhiteSpace($ProviderId) -or
                [string]::IsNullOrWhiteSpace($ModelName)) {
                continue
            }

            $ProviderType = ConvertTo-ProviderTypeName -ProviderId $ProviderId

            # The model value often includes the provider prefix. Remove only
            # one exact leading provider segment to keep the readable model
            # path without copying any other combo metadata.
            $ProviderPrefix = $ProviderId + '/'
            if ($ModelName.StartsWith($ProviderPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                $ModelName = $ModelName.Substring($ProviderPrefix.Length)
            }

            $RowKey = "$ComboName`u{001f}model`u{001f}$ProviderType`u{001f}$ModelName"

            if (-not $ComboModelSeen.ContainsKey($RowKey)) {
                [void]$ComboModelRows.Add([PSCustomObject][ordered]@{
                    ComboName           = $ComboName
                    Kind                = 'Model'
                    ProviderType        = $ProviderType
                    ModelName           = $ModelName
                    ReferencedComboName = $null
                })
                $ComboModelSeen[$RowKey] = $true
            }
        }
    }

    return [PSCustomObject][ordered]@{
        Metadata = [PSCustomObject][ordered]@{
            Document          = 'OmniRoute Safe Configuration Inventory'
            Version           = '0.11.0'
            GeneratedUtc      = (Get-Date).ToUniversalTime().ToString('o')
            ManagementScope   = 'read'
            AllowListedFields = @(
                'ProviderType',
                'ConnectionName',
                'ModelName',
                'ComboName',
                'ComboModelProviderType',
                'ComboModelName',
                'ReferencedComboName'
            )
        }
        Providers      = @($ProviderRows)
        ProviderModels = @($ModelRows)
        Combos         = @($ComboRows)
        ComboModels    = @($ComboModelRows)
    }
}


function ConvertTo-SafeInventoryMarkdown {
    param(
        [Parameter(Mandatory = $true)]
        $Inventory
    )

    $Builder = New-Object System.Text.StringBuilder

    [void]$Builder.AppendLine('# OmniRoute Configuration Inventory')
    [void]$Builder.AppendLine()
    [void]$Builder.AppendLine('| Field | Value |')
    [void]$Builder.AppendLine('|---|---|')
    [void]$Builder.AppendLine('| Source | Allow-listed OmniRoute management API inventory |')
    [void]$Builder.AppendLine("| Generated UTC | $($Inventory.Metadata.GeneratedUtc) |")
    [void]$Builder.AppendLine('| Management scope | Read-only |')
    [void]$Builder.AppendLine()

    [void]$Builder.AppendLine('## Providers')
    [void]$Builder.AppendLine()

    if (@($Inventory.Providers).Count -eq 0) {
        [void]$Builder.AppendLine('- None')
    }
    else {
        foreach ($Item in $Inventory.Providers) {
            [void]$Builder.AppendLine(
                "- **$($Item.ProviderType)** - $($Item.ConnectionName)"
            )
        }
    }

    [void]$Builder.AppendLine()
    [void]$Builder.AppendLine('## Provider Models')
    [void]$Builder.AppendLine()

    if (@($Inventory.ProviderModels).Count -eq 0) {
        [void]$Builder.AppendLine('- None')
    }
    else {
        foreach ($Item in $Inventory.ProviderModels) {
            [void]$Builder.AppendLine(
                "- **$($Item.ProviderType)** - " +
                "$($Item.ConnectionName) - $($Item.ModelName)"
            )
        }
    }

    [void]$Builder.AppendLine()
    [void]$Builder.AppendLine('## Combos')
    [void]$Builder.AppendLine()

    if (@($Inventory.Combos).Count -eq 0) {
        [void]$Builder.AppendLine('- None')
    }
    else {
        foreach ($Item in $Inventory.Combos) {
            [void]$Builder.AppendLine("- $($Item.ComboName)")
        }
    }

    [void]$Builder.AppendLine()
    [void]$Builder.AppendLine('## Combo Models')
    [void]$Builder.AppendLine()

    if (@($Inventory.ComboModels).Count -eq 0) {
        [void]$Builder.AppendLine('- None')
    }
    else {
        $CurrentComboName = $null

        foreach ($Item in $Inventory.ComboModels) {
            if ($Item.ComboName -ne $CurrentComboName) {
                if ($null -ne $CurrentComboName) {
                    [void]$Builder.AppendLine()
                }

                [void]$Builder.AppendLine("### $($Item.ComboName)")
                [void]$Builder.AppendLine()
                $CurrentComboName = $Item.ComboName
            }

            if ($Item.Kind -eq 'Combo Reference') {
                [void]$Builder.AppendLine(
                    "- Combo reference - $($Item.ReferencedComboName)"
                )
            }
            else {
                [void]$Builder.AppendLine(
                    "- **$($Item.ProviderType)** - $($Item.ModelName)"
                )
            }
        }
    }

    [void]$Builder.AppendLine()
    [void]$Builder.AppendLine('## Processing Notes')
    [void]$Builder.AppendLine()
    [void]$Builder.AppendLine('- Only allow-listed display fields are included.')
    [void]$Builder.AppendLine('- Raw provider configuration and credentials are never written.')
    [void]$Builder.AppendLine('- Combo constituents are included using allow-listed names only.')
    [void]$Builder.AppendLine('- Duplicate entries are removed.')
    [void]$Builder.AppendLine()

    return $Builder.ToString()
}


function Assert-NoSecretsInOutput {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Text
    )

    foreach ($Value in $Text) {
        foreach ($Pattern in $SecretPatterns) {
            if ($Value -match $Pattern) {
                throw (
                    'CRITICAL SECURITY ERROR: Generated inventory matched a ' +
                    'secret pattern. No output files were written.'
                )
            }
        }
    }
}

#endregion


#region Main

$ExitCode = 0

try {
    LogInfo '============================================================'
    LogInfo 'OmniRoute Safe Configuration Inventory'
    LogInfo '============================================================'
    LogInfo "Management URL : $OmniRouteManagementUrl"
    LogInfo "Output path    : $OutputPath"

    if (-not (Test-Path -LiteralPath $OutputPath -PathType Container)) {
        LogInfo "Creating output directory: $OutputPath"

        New-Item `
            -ItemType Directory `
            -Path $OutputPath `
            -Force `
            -ErrorAction Stop |
            Out-Null
    }

    Assert-ReadOnlyManagementToken -Token $ManagementToken

    $ProvidersResponse = Invoke-RequiredCapture `
        -Name 'Providers' `
        -Path $Endpoints.Providers

    $ProviderModelsResponse = Invoke-RequiredCapture `
        -Name 'ProviderModels' `
        -Path $Endpoints.ProviderModels

    $CombosResponse = Invoke-RequiredCapture `
        -Name 'Combos' `
        -Path $Endpoints.Combos

    LogInfo '--- Build allow-listed inventory ---' -Quiet:$Quiet

    $Inventory = New-SafeInventory `
        -ProvidersResponse $ProvidersResponse `
        -ProviderModelsResponse $ProviderModelsResponse `
        -CombosResponse $CombosResponse

    $Json = $Inventory | ConvertTo-Json -Depth 10
    $Markdown = ConvertTo-SafeInventoryMarkdown -Inventory $Inventory

    Assert-NoSecretsInOutput -Text @($Json, $Markdown)

    LogInfo 'PASS Allow-listed inventory passed secret scan' `
        -ForegroundColor Green `
        -Quiet:$Quiet

    $Timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'

    $JsonPath = Join-Path `
        $OutputPath `
        "OmniRoute_SafeInventory_$Timestamp.json"

    $MarkdownPath = Join-Path `
        $OutputPath `
        "OmniRoute_SafeInventory_$Timestamp.md"

    $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

    [System.IO.File]::WriteAllText($JsonPath, $Json, $Utf8NoBom)
    [System.IO.File]::WriteAllText($MarkdownPath, $Markdown, $Utf8NoBom)

    LogInfo 'PASS Safe inventory created' `
        -ForegroundColor Green `
        -Quiet:$Quiet

    LogInfo "JSON     : $JsonPath"
    LogInfo "Markdown : $MarkdownPath"
}
catch {
    $ExitCode = 1

    LogException `
        -Message 'OmniRoute safe inventory failed' `
        -ErrorRecord $_ `
        -Show
}
finally {
    # Reduce accidental credential reuse. This does not securely erase memory.
    $ManagementToken = $null

    if ($ExitCode -eq 0) {
        LogInfo 'PASS OmniRoute safe inventory completed' `
            -ForegroundColor Green `
            -Quiet:$Quiet
    }

    LogInfo "Finished with exit code: $ExitCode"
}

exit $ExitCode

#endregion
