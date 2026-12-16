$ErrorActionPreference = 'Stop'
Import-Module powershell-yaml
$validator = Join-Path $PSScriptRoot 'Test-ScopeData.ps1'

function New-Row {
    return @{
        category = 'Users'
        task = 'Fixture'
        cmdlet = 'Get-MgUser'
        http = 'GET /users'
        delegated_least = @('User.Read.All')
        application_least = @('User.Read.All')
        higher_privileged = @('Directory.Read.All')
        min_entra_role = 'Member'
        notes = 'Example'
        learn_url = 'https://learn.microsoft.com/graph/api/user-list'
        verified = $true
        last_checked = [datetime]::UtcNow.ToString('yyyy-MM-dd')
    }
}

function Test-Fixture {
    param([string] $Name, [hashtable] $Row, [bool] $ShouldPass, [string] $ExpectedOutput, [switch] $UseLearnFallback)
    $path = [IO.Path]::GetTempFileName()
    try {
        ConvertTo-Yaml -Data @($Row) | Set-Content -LiteralPath $path
        $passed = $true
        $output = @()
        try {
            $output = @(& $validator -Path $path -UseLearnFallback:$UseLearnFallback 3>&1 6>&1)
        } catch {
            $passed = $false
            $output += $_.Exception.Message
        }
        if ($passed -ne $ShouldPass) { throw "$Name had an unexpected result: $($output -join '; ')" }
        if ($ExpectedOutput -and ($output -join "`n") -notmatch $ExpectedOutput) {
            throw "$Name did not produce expected output '$ExpectedOutput': $($output -join '; ')"
        }
        Write-Host "PASS $Name"
    } finally {
        Remove-Item -LiteralPath $path -Force
    }
}

$row = New-Row
Test-Fixture 'valid permissions' $row $true 'Validated 1'
$row = New-Row
$row.Remove('task')
Test-Fixture 'missing required field' $row $false 'missing'
$row = New-Row
$row.learn_url = 'https://learn.microsoft.com.example.org/graph/api/user-list'
Test-Fixture 'invalid Learn host' $row $false 'invalid Microsoft Learn'
$row = New-Row
$row.additional_learn_url = 'https://learn.microsoft.com.example.org/entra/roles'
Test-Fixture 'invalid additional Learn host' $row $false 'invalid additional Microsoft Learn'
$row = New-Row
$row.delegated_least = @('NotARealPermission.NotReal')
Test-Fixture 'unknown scope' $row $false 'not returned'
$row = New-Row
$row.application_status = 'unsupported'
$row.application_least = @()
Test-Fixture 'unsupported application access' $row $true 'Validated 1'
$row = New-Row
$row.application_status = 'unknown'
$row.application_least = @()
$row.verified = $false
$row.notes = 'TODO: verify application support.'
Test-Fixture 'unknown access warns' $row $true 'not verified'
$row = New-Row
$row.delegated_least = @('User.Read.All', 'Group.Read.All')
$row.delegated_alternatives = ,@('Directory.Read.All')
Test-Fixture 'AND and OR combinations' $row $true 'Validated 1'
$row = New-Row
$row.last_checked = [datetime]::UtcNow.AddDays(-181).ToString('yyyy-MM-dd')
Test-Fixture 'stale date warns' $row $true 'over 180 days ago'

function Invoke-WebRequest {
    [CmdletBinding()]
    param([uri] $Uri, [int] $TimeoutSec)
    if ($Uri.AbsoluteUri -cne 'https://learn.microsoft.com/en-us/graph/permissions-reference?accept=text/markdown') {
        throw "Unexpected catalog URI: $Uri"
    }
    [pscustomobject]@{ Content = @'
### Fixture.Permission.Read.All

| Category | Application | Delegated |
| --- | --- | --- |
| Identifier | - | 11111111-2222-4333-8444-555555555555 |
'@ }
}

$row = New-Row
$row.delegated_least = @('Fixture.Permission.Read.All')
$row.higher_privileged = @('Fixture.Permission.Read.All')
Test-Fixture 'Learn fallback accepts exact delegated and any matches' $row $true 'exact match verified against Microsoft Learn' -UseLearnFallback
$row.application_least = @('Fixture.Permission.Read.All')
Test-Fixture 'Learn fallback rejects unsupported application access' $row $false 'Fixture\.Permission\.Read\.All.+\(Application\).+No exact match' -UseLearnFallback
$row = New-Row
$row.delegated_least = @('Fixture.Permission.Read.All', 'fixture.Permission.Read.All')
Test-Fixture 'Learn fallback rejects nonexact names' $row $false 'No exact match' -UseLearnFallback
