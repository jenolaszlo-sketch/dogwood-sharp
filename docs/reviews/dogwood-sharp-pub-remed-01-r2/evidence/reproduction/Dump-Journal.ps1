param(
    [Parameter(Mandatory = $true)][string] $RepositoryRoot,
    [Parameter(Mandatory = $true)][string] $JournalPath,
    [Parameter(Mandatory = $true)][string] $OutputPath
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

. (Join-Path $RepositoryRoot 'scripts/publication/PublicationState.ps1')

$store = New-PublicationJournalStore -Path $JournalPath
$journal = Read-PublicationJournal $store

$records = @()
foreach ($record in $journal.records) {
    $records += [ordered]@{
        sequence = [int] $record.record.sequence
        event = [string] $record.record.event
        state = [string] $record.record.state
        operationOrder = [string] $record.record.operationOrder
        operationKind = [string] $record.record.operationKind
        operationFile = [string] $record.record.operationFile
        attemptId = [string] $record.record.attemptId
    }
}

$result = [ordered]@{
    journalPath = $JournalPath
    valid = [bool] $journal.valid
    error = [string] $journal.error
    recordCount = $records.Count
    records = $records
    events = @($records | ForEach-Object { $_.event })
    states = @($records | ForEach-Object { $_.state })
}
$json = ($result | ConvertTo-Json -Depth 8) + "`n"
$dir = Split-Path $OutputPath -Parent
if ($dir) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
[System.IO.File]::WriteAllText($OutputPath, $json, (New-Object System.Text.UTF8Encoding($false)))
Write-Host $json
