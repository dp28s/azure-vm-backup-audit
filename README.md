# Azure VM Backup Audit

A PowerShell script that lists Azure virtual machines **without active backup protection**, across every subscription you can access.

It uses Azure Resource Graph to join VMs with Azure Backup protected items. A VM is reported when it has **no backup configured**, or its backup is **not active**.

## Run

    ./Get-UnprotectedVMs.ps1
    ./Get-UnprotectedVMs.ps1 -CsvPath ./report.csv

In Azure Automation, run with `-UseManagedIdentity`.

## CI/CD

GitHub Actions runs PSScriptAnalyzer and Pester tests on every push, then deploys the script to an Azure Automation runbook from `main`.
