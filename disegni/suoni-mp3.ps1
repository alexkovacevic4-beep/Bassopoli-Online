# Comprime gioco/audio/musica.wav in musica.mp3 con il codificatore di Windows, poi toglie il .wav.
# Si lancia con Windows PowerShell:  powershell -ExecutionPolicy Bypass -File disegni\suoni-mp3.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Transcoding.MediaTranscoder, Windows.Media.Transcoding, ContentType = WindowsRuntime]
$null = [Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media.MediaProperties, ContentType = WindowsRuntime]
$modi = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
function Attendi($op, $tipo) { $m = $modi | Where-Object { $_.IsGenericMethod -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1; $t = $m.MakeGenericMethod($tipo).Invoke($null, @($op)); $t.Wait(); $t.Result }
$cartella = (Resolve-Path "$PSScriptRoot\..\gioco\audio").Path
$da = Attendi ([Windows.Storage.StorageFile]::GetFileFromPathAsync("$cartella\musica.wav")) ([Windows.Storage.StorageFile])
$dir = Attendi ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync($cartella)) ([Windows.Storage.StorageFolder])
$a = Attendi ($dir.CreateFileAsync('musica.mp3', [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
$profilo = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp3([Windows.Media.MediaProperties.AudioEncodingQuality]::Medium)
$pronto = Attendi ([Windows.Media.Transcoding.MediaTranscoder]::new().PrepareFileTranscodeAsync($da, $a, $profilo)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
if (-not $pronto.CanTranscode) { throw "Non si riesce a comprimere: $($pronto.FailureReason)" }
$m = $modi | Where-Object { $_.IsGenericMethod -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1' } | Select-Object -First 1
$m.MakeGenericMethod([double]).Invoke($null, @($pronto.TranscodeAsync())).Wait()
Remove-Item "$cartella\musica.wav"
Get-Item "$cartella\musica.mp3" | Select-Object Name, Length
