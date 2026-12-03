<# Verifica sintaxe offline com o parser T-SQL da Microsoft.
   Não abre ligações, não executa SQL e não substitui prisao_tests.sql.
   Requer ScriptDom (incluído, por exemplo, nas ferramentas SQL do Visual Studio).
   Pode indicar -ScriptDomPath com o caminho da DLL instalada. #>
param([string]$ScriptDomPath)
$ErrorActionPreference = 'Stop'

if (-not $ScriptDomPath) {
    $visualStudio = Join-Path $env:ProgramFiles 'Microsoft Visual Studio'
    if (Test-Path -LiteralPath $visualStudio) {
        $ScriptDomPath = Get-ChildItem -LiteralPath $visualStudio -Recurse -File `
            -Filter 'Microsoft.SqlServer.TransactSql.ScriptDom.dll' -ErrorAction SilentlyContinue |
            Select-Object -First 1 -ExpandProperty FullName
    }
}
if (-not $ScriptDomPath -or -not (Test-Path -LiteralPath $ScriptDomPath)) {
    throw 'Indique -ScriptDomPath com o caminho de Microsoft.SqlServer.TransactSql.ScriptDom.dll.'
}
Add-Type -Path $ScriptDomPath
$parser = [Microsoft.SqlServer.TransactSql.ScriptDom.TSql160Parser]::new($true)
$script:totalErros = 0

function Testar-Sintaxe([string]$nome, [string]$sql) {
    $reader = [System.IO.StringReader]::new($sql)
    try {
        $erros = $null
        $null = $parser.Parse($reader, [ref]$erros)
        foreach ($erro in $erros) {
            Write-Output "ERRO ${nome}:$($erro.Line):$($erro.Column) $($erro.Message)"
        }
        $script:totalErros += $erros.Count
    }
    finally { $reader.Dispose() }
}

$ficheiros = @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter 'prisao_*.sql' -File)
$lotesDinamicos = 0
foreach ($ficheiro in $ficheiros) {
    $conteudo = [System.IO.File]::ReadAllText($ficheiro.FullName)
    Testar-Sintaxe $ficheiro.Name $conteudo
    # Também verificar os lotes literais usados para CREATE SCHEMA/TYPE e DROP.
    $execRegex = "(?s)\bEXEC(?:UTE)?\s*\(\s*N?'(?<sql>(?:[^']|'')*)'\s*\)"
    foreach ($lote in [regex]::Matches($conteudo, $execRegex)) {
        Testar-Sintaxe ($ficheiro.Name + ' / EXEC literal') $lote.Groups['sql'].Value.Replace("''", "'")
        $lotesDinamicos += 1
    }
}

# O parser normal vê os comandos dos testes como texto. Verificá-los também.
$testes = [System.IO.File]::ReadAllText((Join-Path $PSScriptRoot 'prisao_tests.sql'))
$prefixoRegex = "(?s)DECLARE @preparacao NVARCHAR\(MAX\) = N'(?<sql>(?:[^']|'')*)';"
$prefixoMatch = [regex]::Match($testes, $prefixoRegex)
if (-not $prefixoMatch.Success) { throw 'Não foi encontrada a preparação dos testes.' }
$prefixo = $prefixoMatch.Groups['sql'].Value.Replace("''", "'")
$casosRegex = "(?m)^\(N'(?<nome>(?:[^']|'')*)',\s*(?<erro>\d+),\s*N'(?<sql>(?:[^']|'')*)'\)"
$casos = [regex]::Matches($testes, $casosRegex)
if ($casos.Count -eq 0) { throw 'Não foram encontrados casos de teste.' }
foreach ($caso in $casos) {
    Testar-Sintaxe $caso.Groups['nome'].Value ($prefixo + $caso.Groups['sql'].Value.Replace("''", "'"))
}
if ($script:totalErros -gt 0) {
    throw "$script:totalErros erro(s) de sintaxe. Corrigir antes de executar no SQL Server."
}
Write-Output "$($ficheiros.Count) ficheiros SQL e $($casos.Count) casos de teste: sintaxe válida."
Write-Output "$lotesDinamicos lote(s) EXEC literal também verificado(s)."
Write-Output 'Os testes de integração ainda têm de ser executados no SQL Server.'
