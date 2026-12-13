# Regenerates one policies file per AGP namespace from policy.template.yaml.txt. Run from this directory:
#   pwsh ./generate.ps1
$ns = 'agp-system','agp-data','agp-identity','agp-edge','agp-apps','agp-docs'
$tpl = [IO.File]::ReadAllText("$PSScriptRoot/policy.template.yaml.txt")
foreach ($n in $ns) { [IO.File]::WriteAllText("$PSScriptRoot/$n.yaml", ($tpl.Replace('@NS@', $n) -replace "`r`n", "`n")) }
