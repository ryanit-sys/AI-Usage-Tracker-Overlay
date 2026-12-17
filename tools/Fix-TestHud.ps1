# PowerShell 7 with Mono.Cecil 0.11.6 (lib/netstandard2.0).
param([Parameter(Mandatory)][string]$InputExe,
      [Parameter(Mandatory)][string]$OutputExe,
      [Parameter(Mandatory)][string]$CecilDll)
$ErrorActionPreference='Stop'
if((Get-FileHash $InputExe).Hash -ne '262BEDB53161DF8DD68598F1922FC1B5062811242488AE1EA745E0D346ED29FC'){throw 'Expected the original v0.3.14 test UI'}
if(Test-Path $OutputExe){throw 'Use a new output path'}
Add-Type -Path $CecilDll
$a=[Mono.Cecil.AssemblyDefinition]::ReadAssembly((Resolve-Path $InputExe).Path)
$h=$a.MainModule.GetType('HUD')
# Replace Split(char, options) with Split(";".ToCharArray()) for .NET Framework.
$m=$a.MainModule
$cli=$h.Methods | Where-Object Name -eq Cli
$call=$cli.Body.Instructions | Where-Object {$_.Operand -and $_.Operand.ToString() -eq 'System.String[] System.String::Split(System.Char,System.StringSplitOptions)'}
if(!$call -or $call.Previous.Previous.Operand -ne 59 -or $call.Previous.OpCode.Name -ne 'ldc.i4.0'){throw 'Unexpected input'}
$str=$m.TypeSystem.String
$chars=[Mono.Cecil.ArrayType]::new($m.TypeSystem.Char)
$convert=[Mono.Cecil.MethodReference]::new('ToCharArray',$chars,$str)
$convert.HasThis=$true
$split=[Mono.Cecil.MethodReference]::new('Split',$call.Operand.ReturnType,$str)
$split.HasThis=$true
$split.Parameters.Add([Mono.Cecil.ParameterDefinition]::new($chars))
$call.Previous.Previous.OpCode=[Mono.Cecil.Cil.OpCodes]::Ldstr
$call.Previous.Previous.Operand=';'
$call.Previous.OpCode=[Mono.Cecil.Cil.OpCodes]::Callvirt
$call.Previous.Operand=$convert
$call.Operand=$split
$a.Write($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputExe))
$a.Dispose()
