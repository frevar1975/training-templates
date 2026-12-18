[CmdletBinding()]
param(
 [Parameter(Mandatory)][string]$TenantDomain,
 [string]$DemoAlias='role-demo-example',
 [string]$UnitName='Role-Demo-Unit-Example',
 [switch]$Apply
)
& (Join-Path $PSScriptRoot 'Invoke-RoleDemo.ps1') -Stage Remediate -TenantDomain $TenantDomain -DemoAlias $DemoAlias -UnitName $UnitName -Apply:$Apply
