<#
.SYNOPSIS
    Lists Azure VMs that are not protected by Azure Backup.
        Version 1.1

.DESCRIPTION
    Uses Azure Resource Graph to compare all virtual machines against the
    backup items held in Recovery Services vaults. A VM is reported when:
      - it has no backup item at all, or
      - its backup item exists but protection is stopped / not active.

.PARAMETER Subscription
    Optional list of subscription IDs to check.

.PARAMETER CsvPath
    Optional path to export the results as CSV.

.PARAMETER UseManagedIdentity
    Sign in with the Automation account's managed identity (for runbooks).
#>

param(
    [string[]]$Subscription,
    [string]$CsvPath,
    [switch]$UseManagedIdentity
)

if ($UseManagedIdentity) {
    Connect-AzAccount -Identity | Out-Null
}
elseif (-not (Get-AzContext)) {
    Connect-AzAccount | Out-Null
}

$query = @"
Resources
| where type =~ 'microsoft.compute/virtualmachines'
| extend vmId = tolower(id)
| project vmId, name, resourceGroup, location, subscriptionId,
          powerState = tostring(properties.extended.instanceView.powerState.code)
| join kind=leftouter (
    RecoveryServicesResources
    | where type =~ 'microsoft.recoveryservices/vaults/backupfabrics/protectioncontainers/protecteditems'
    | where tostring(properties.backupManagementType) =~ 'AzureIaasVM'
    | extend vmId = tolower(coalesce(
                tostring(properties.dataSourceInfo.resourceID),
                tostring(properties.sourceResourceId)))
    | extend vaultName = split(id, '/')[8]
    | project vmId,
              protectionState = tostring(properties.protectionState),
              vaultName = tostring(vaultName)
) on vmId
| where isempty(vmId1) or protectionState !in~ ('Protected', 'IRPending')
| extend status = iff(isempty(vmId1), 'No backup configured',
                      strcat('Backup not active (', protectionState, ')'))
| project name, resourceGroup, location, subscriptionId, powerState, status, vaultName
| order by subscriptionId asc, resourceGroup asc, name asc
"@

$results   = @()
$skipToken = $null
do {
    $params = @{ Query = $query; First = 1000 }
    if ($Subscription) { $params.Subscription = $Subscription }
    if ($skipToken)    { $params.SkipToken    = $skipToken }
    $page      = Search-AzGraph @params
    $results  += $page.Data
    $skipToken = $page.SkipToken
} while ($skipToken)

if ($results.Count -eq 0) {
    Write-Output "All VMs are protected by Azure Backup."
    return
}

Write-Output "$($results.Count) VM(s) without active backup protection:"
$results | Format-Table name, resourceGroup, location, powerState, status -AutoSize | Out-String | Write-Output

if ($CsvPath) {
    $results | Export-Csv -Path $CsvPath -NoTypeInformation
    Write-Output "Exported to $CsvPath"
}
