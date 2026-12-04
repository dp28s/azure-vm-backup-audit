BeforeAll {
    $scriptPath = Join-Path $PSScriptRoot '..' 'Get-UnprotectedVMs.ps1'
    $content    = Get-Content $scriptPath -Raw
    $tokens = $null; $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile(
        $scriptPath, [ref]$tokens, [ref]$errors)
}

Describe 'Get-UnprotectedVMs.ps1' {
    It 'has no syntax errors' {
        $errors.Count | Should -Be 0
    }
    It 'accepts the expected parameters' {
        $names = $ast.ParamBlock.Parameters.Name.VariablePath.UserPath
        $names | Should -Contain 'Subscription'
        $names | Should -Contain 'CsvPath'
        $names | Should -Contain 'UseManagedIdentity'
    }
    It 'queries both VMs and backup items' {
        $content | Should -Match 'microsoft.compute/virtualmachines'
        $content | Should -Match 'RecoveryServicesResources'
    }
    It 'uses a left outer join so VMs with no backup are kept' {
        $content | Should -Match 'join kind=leftouter'
    }
    It 'pages through results using SkipToken' {
        $content | Should -Match 'SkipToken'
    }
}
