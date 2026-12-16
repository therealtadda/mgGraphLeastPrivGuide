[CmdletBinding()]
param(
    [string] $Path = (Join-Path $PSScriptRoot '..\_data\scopes.yml'),
    [switch] $Online,
    [switch] $UseLearnFallback
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if ($Online -and $UseLearnFallback) {
    throw '-Online and -UseLearnFallback cannot be used together.'
}

foreach ($module in @('powershell-yaml', 'Microsoft.Graph.Authentication')) {
    if (-not (Get-Module -ListAvailable -Name $module)) {
        throw "Required module '$module' is not installed. See README.md."
    }
    Import-Module $module -ErrorAction Stop
}

$rows = ConvertFrom-Yaml -Yaml (Get-Content -LiteralPath $Path -Raw)
if ($rows -isnot [System.Collections.IList] -or $rows.Count -eq 0) {
    throw 'Scope data must be an array containing at least one row.'
}

if ($Online) {
    if (-not (Get-MgContext)) {
        throw 'Online validation requires an active Microsoft Graph connection. See README.md.'
    }
    Find-MgGraphPermission -All -Online -ErrorAction Stop | Out-Null
}

$errors = [System.Collections.Generic.List[string]]::new()
$lookupCache = [hashtable]::new([StringComparer]::Ordinal)
$learnCatalog = $null
$required = @(
    'category', 'task', 'cmdlet', 'http', 'delegated_least', 'application_least',
    'higher_privileged', 'min_entra_role', 'notes', 'learn_url', 'verified', 'last_checked'
)

function Get-LearnPermissionCatalog {
    $uri = 'https://learn.microsoft.com/en-us/graph/permissions-reference?accept=text/markdown'
    $markdown = (Invoke-WebRequest -Uri $uri -TimeoutSec 30 -ErrorAction Stop).Content
    $catalog = [hashtable]::new([StringComparer]::Ordinal)
    $pattern = '(?m)^### (?<name>[\w.-]+)\s*\r?\n\| Category \| Application \| Delegated \|\r?\n\| --- \| --- \| --- \|\r?\n\| Identifier \| (?<app>[^|]+) \| (?<delegated>[^|]+) \|'
    foreach ($match in [regex]::Matches($markdown, $pattern)) {
        $id = [guid]::Empty
        $catalog[$match.Groups['name'].Value] = @{
            Application = [guid]::TryParseExact($match.Groups['app'].Value, 'D', [ref] $id)
            Delegated = [guid]::TryParseExact($match.Groups['delegated'].Value, 'D', [ref] $id)
        }
    }
    if ($catalog.Count -eq 0) {
        throw "Could not read the scope and access-type tables from $uri."
    }
    return $catalog
}

function Test-PermissionName {
    param([string] $Name, [string] $PermissionType, [string] $Context)
    if ([string]::IsNullOrWhiteSpace($Name)) {
        $errors.Add("$Context has an empty permission name.")
        return
    }
    $key = "$PermissionType|$Name"
    if (-not $lookupCache.ContainsKey($key)) {
        try {
            $matches = @(Find-MgGraphPermission -SearchString $Name -ExactMatch -PermissionType $PermissionType -ErrorAction Stop)
            $lookupCache[$key] = @($matches | Where-Object { $_.Name -ceq $Name }).Count -gt 0
        } catch {
            if ($_.Exception.Message -match 'No results were found') {
                $lookupCache[$key] = $false
            } else {
                throw "Permission lookup failed for '$Name' ($PermissionType): $($_.Exception.Message)"
            }
        }
        if (-not $lookupCache[$key] -and $UseLearnFallback) {
            if ($null -eq $script:learnCatalog) {
                $script:learnCatalog = Get-LearnPermissionCatalog
            }
            $entry = $script:learnCatalog[$Name]
            if ($entry -and ($entry[$PermissionType] -or
                ($PermissionType -eq 'Any' -and ($entry.Application -or $entry.Delegated)))) {
                Write-Warning "Permission '$Name' ($PermissionType) was absent from the offline SDK catalog; exact match verified against Microsoft Learn."
                $lookupCache[$key] = $true
            }
        }
    }
    if (-not $lookupCache[$key]) {
        $message = "${Context}: permission '$Name' ($PermissionType) was not returned by Find-MgGraphPermission -ExactMatch."
        if ($UseLearnFallback) { $message += ' No exact match for this access type in Microsoft Learn either.' }
        $errors.Add($message)
    }
}

for ($index = 0; $index -lt $rows.Count; $index++) {
    $row = $rows[$index]
    $context = "Row $($index + 1)"
    if ($row -isnot [System.Collections.IDictionary]) {
        $errors.Add("$context must be a mapping.")
        continue
    }
    if ($row.Contains('task') -and $row.task -is [string]) { $context += " ($($row.task))" }
    $missing = @($required | Where-Object { -not $row.Contains($_) })
    if ($missing.Count) {
        $errors.Add("$context is missing: $($missing -join ', ').")
        continue
    }
    foreach ($field in @('category', 'task', 'cmdlet', 'http', 'min_entra_role', 'notes', 'learn_url', 'last_checked')) {
        if ($row[$field] -isnot [string] -or [string]::IsNullOrWhiteSpace($row[$field])) {
            $errors.Add("$context requires a nonempty string for '$field'.")
        }
    }
    $url = $null
    if ($row.learn_url -isnot [string] -or
        -not [Uri]::TryCreate($row.learn_url, [UriKind]::Absolute, [ref] $url) -or
        $url.Scheme -cne 'https' -or $url.Host -cne 'learn.microsoft.com' -or
        $url.UserInfo -or -not $url.IsDefaultPort) {
        $errors.Add("$context has an invalid Microsoft Learn HTTPS URL.")
    }
    if ($row.Contains('additional_learn_url')) {
        $additionalUrl = $null
        if ($row.additional_learn_url -isnot [string] -or
            [string]::IsNullOrWhiteSpace($row.additional_learn_url) -or
            -not [Uri]::TryCreate($row.additional_learn_url, [UriKind]::Absolute, [ref] $additionalUrl) -or
            $additionalUrl.Scheme -cne 'https' -or $additionalUrl.Host -cne 'learn.microsoft.com' -or
            $additionalUrl.UserInfo -or -not $additionalUrl.IsDefaultPort) {
            $errors.Add("$context has an invalid additional Microsoft Learn HTTPS URL.")
        }
    }
    if ($row.verified -isnot [bool]) {
        $errors.Add("$context verified must be a boolean.")
    } elseif (-not $row.verified) {
        Write-Warning "$context is not verified."
        if ($row.notes -notmatch '\bTODO\b') { $errors.Add("$context needs a TODO in notes.") }
    }
    $checked = [datetime]::MinValue
    if ($row.last_checked -isnot [string] -or -not [datetime]::TryParseExact(
        $row.last_checked, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::None, [ref] $checked)) {
        $errors.Add("$context last_checked must be a valid YYYY-MM-DD date.")
    } elseif ($checked.Date -gt [datetime]::UtcNow.Date) {
        $errors.Add("$context last_checked cannot be in the future.")
    } elseif ($checked.Date -lt [datetime]::UtcNow.Date.AddDays(-180)) {
        Write-Warning "$context was last checked over 180 days ago."
    }

    foreach ($mode in @('delegated', 'application')) {
        $field = "${mode}_least"
        $statusField = "${mode}_status"
        $alternativesField = "${mode}_alternatives"
        $status = if ($row.Contains($statusField)) { $row[$statusField] } else { 'supported' }
        if ($status -cnotin @('supported', 'unknown', 'unsupported')) {
            $errors.Add("$context has an invalid $statusField.")
            continue
        }
        if ($row[$field] -isnot [System.Collections.IList]) {
            $errors.Add("$context $field must be an array.")
            continue
        }
        if ($status -eq 'supported' -and $row[$field].Count -eq 0) {
            $errors.Add("$context $field cannot be empty when supported.")
        }
        if ($status -ne 'supported' -and $row[$field].Count -ne 0) {
            $errors.Add("$context $field must be empty when $status.")
        }
        if ($status -eq 'unknown' -and $row.verified -ne $false) {
            $errors.Add("$context cannot be verified while $mode access is unknown.")
        }
        $type = if ($mode -eq 'delegated') { 'Delegated' } else { 'Application' }
        foreach ($permission in $row[$field]) {
            if ($permission -isnot [string]) { $errors.Add("$context $field contains a non-string."); continue }
            Test-PermissionName $permission $type $context
        }
        if ($row.Contains($alternativesField)) {
            if ($status -ne 'supported' -or $row[$alternativesField] -isnot [System.Collections.IList]) {
                $errors.Add("$context $alternativesField requires supported access and an array.")
                continue
            }
            foreach ($set in $row[$alternativesField]) {
                if ($set -isnot [System.Collections.IList] -or $set.Count -eq 0) {
                    $errors.Add("$context $alternativesField must contain nonempty arrays.")
                    continue
                }
                foreach ($permission in $set) {
                    if ($permission -isnot [string]) { $errors.Add("$context $alternativesField contains a non-string."); continue }
                    Test-PermissionName $permission $type $context
                }
            }
        }
    }
    if ($row.higher_privileged -isnot [System.Collections.IList]) {
        $errors.Add("$context higher_privileged must be an array.")
    } else {
        foreach ($permission in $row.higher_privileged) {
            if ($permission -isnot [string]) { $errors.Add("$context higher_privileged contains a non-string."); continue }
            Test-PermissionName $permission 'Any' $context
        }
    }
}

if ($errors.Count) {
    throw "Scope data validation failed with $($errors.Count) error(s):`n$($errors -join "`n")"
}
Write-Host "Validated $($rows.Count) task rows."
