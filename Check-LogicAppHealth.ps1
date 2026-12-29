<#PSScriptInfo
.VERSION 1.0.3
.GUID 89cc6cbf-08c7-487c-85f1-c00db68f1209
.AUTHOR arnab-roy-chowdhury
.TAGS azure, logicapp
.LICENSEURI https://github.com/Arnab-Developer/LogicAppHealthCheck/blob/main/LICENSE
.PROJECTURI https://github.com/Arnab-Developer/LogicAppHealthCheck
.DESCRIPTION Check logic apps health on Azure
#>

using namespace System.Collections.Generic

param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string] 
    $ResourceGroupName
)

class LogicAppModel {
    [string] $RgName
    [string] $LogicAppName
    [IEnumerable[LogicAppRunHistoryModel]] $RunHistory
}

class LogicAppRunHistoryModel {
    [DateTime] $StartTime
    [DateTime] $EndTime
    [string] $Status
}

class LogicAppRepo {
    hidden [string] $RgName

    LogicAppRepo([string] $rgName) {
        $this.RgName = $rgName
    }

    [IEnumerable[LogicAppModel]] GetByResourceGroup() {
        $logicApps = @(Get-AzLogicApp -ResourceGroupName $this.RgName | Where-Object { $null -ne $_ })
        [IEnumerable[LogicAppModel]] $logicAppModels = [List[LogicAppModel]]::new()
        foreach ($logicApp in $logicApps) {
            $logicAppModel = [LogicAppModel]::new()
            $logicAppModel.RgName = $this.RgName
            $logicAppModel.LogicAppName = $logicApp.Name

            $logicAppModels.Add($logicAppModel)
        }
        return $logicAppModels
    }

    [IEnumerable[LogicAppRunHistoryModel]] GetRunHistoryByName([string] $logicAppName) {
        $workflowRuns = @(Get-AzLogicAppRunHistory -ResourceGroupName $this.RgName `
            -Name $logicAppName | Where-Object { $null -ne $_ } | Sort-Object -Property StartTime -Descending | Select-Object -First 10)
            
        [IEnumerable[LogicAppRunHistoryModel]] $logicAppRunHistoryModels `
            = [List[LogicAppRunHistoryModel]]::new() 

        foreach ($workflowRun in $workflowRuns) {
            $logicAppRunHistoryModel = [LogicAppRunHistoryModel]::new()
            $logicAppRunHistoryModel.StartTime = $workflowRun.StartTime
            if ($workflowRun.EndTime -ne $null) {
                $logicAppRunHistoryModel.EndTime = $workflowRun.EndTime
            }
            $logicAppRunHistoryModel.Status = $workflowRun.Status

            $logicAppRunHistoryModels.Add($logicAppRunHistoryModel)
        }

        return $logicAppRunHistoryModels
    }
}

function PopulateRunHistory([IEnumerable[LogicAppModel]] $logicAppModels) {
    foreach ($logicAppModel in $logicAppModels) {
        [IEnumerable[LogicAppRunHistoryModel]] $logicAppRunHistoryModels `
            = $logicAppRepo.GetRunHistoryByName($logicAppModel.LogicAppName)

        $logicAppModel.RunHistory = $logicAppRunHistoryModels
    }
}

function PrintResult([IEnumerable[LogicAppModel]] $logicAppModels) {
    foreach ($logicAppModel in $logicAppModels) {
        Write-Host -Object @("----", $logicAppModel.LogicAppName, "(start time, end time, status)") -Separator " "
        foreach ($runHistory in $logicAppModel.RunHistory) {
            Write-Host -Object @($runHistory.StartTime, $runHistory.EndTime, $runHistory.Status) -Separator "  "
	    }
        Write-Host -Object @("")
    }
}

if (-not (Get-Module -Name 'Az.LogicApp')) {
    if ((Get-Module -ListAvailable -Name 'Az.LogicApp') -or
        (-not (Get-Command -Name 'Get-AzLogicApp' -ErrorAction SilentlyContinue))) {
        Import-Module -Name 'Az.LogicApp' -ErrorAction Stop
    }
}

$logicAppRepo = [LogicAppRepo]::new($ResourceGroupName)
[IEnumerable[LogicAppModel]] $logicAppModels = $logicAppRepo.GetByResourceGroup()
PopulateRunHistory($logicAppModels)
PrintResult($logicAppModels)

<#
Output:
----  DemoLogicAppName  (start time, end time, status)
6/28/2021 10:26:49 AM   6/28/2021 10:26:49 AM   Succeeded
6/28/2021 10:16:49 AM   6/28/2021 10:16:49 AM   Succeeded
6/28/2021 10:06:48 AM   6/28/2021 10:06:49 AM   Succeeded
6/28/2021 9:56:48 AM   6/28/2021 9:56:48 AM   Succeeded
6/28/2021 9:46:48 AM   6/28/2021 9:46:55 AM   Succeeded
6/28/2021 9:36:47 AM   6/28/2021 9:36:48 AM   Succeeded
6/28/2021 9:26:47 AM   6/28/2021 9:26:47 AM   Succeeded
6/28/2021 9:16:47 AM   6/28/2021 9:16:47 AM   Succeeded
6/28/2021 9:06:46 AM   6/28/2021 9:06:47 AM   Succeeded
6/28/2021 8:56:46 AM   6/28/2021 8:56:46 AM   Succeeded
#>
