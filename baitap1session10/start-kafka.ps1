param([switch]$Stop)

$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:LOCALAPPDATA 'MicroservicesExercises\session10-kafka'
$release = 'kafka_2.13-4.4.0'
$java = if ($env:JAVA_HOME) { "$env:JAVA_HOME\bin\java.exe" } else { (Get-Command java.exe).Source }
$pidFile = Join-Path $dir 'broker.pid'
$tag = '-Dpharmacy.kafka.lab=session10'

if (Test-Path -LiteralPath $pidFile) {
    $brokerId = [int](Get-Content -LiteralPath $pidFile -Raw)
    $broker = Get-CimInstance Win32_Process -Filter "ProcessId=$brokerId"
    if ($broker -and $broker.Name -eq 'java.exe' -and $broker.CommandLine.Contains($tag)) {
        if ($Stop) {
            Stop-Process -Id $brokerId
            Write-Output 'Kafka stopped.'
        } else {
            Write-Output "Kafka is already running on 127.0.0.1:9092 (PID $brokerId)."
        }
        return
    }
}
if ($Stop) { return }

$ports = [Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port
if (9092 -in $ports -or 9093 -in $ports) { throw 'Port 9092 or 9093 is busy.' }
[void][IO.Directory]::CreateDirectory($dir)
Copy-Item -LiteralPath "$PSScriptRoot\server.properties" -Destination $dir -Force
Push-Location -LiteralPath $dir
try {
    if (!(Test-Path "$release\libs\kafka-clients-4.4.0.jar")) {
        $url = "https://downloads.apache.org/kafka/4.4.0/$release.tgz"
        $sha = 'F5CEBA8A265AB6BB2D68362B1F6859A95E15D60EF92BA83B43FDF065B557DC18E98D6383C15B9977320E25B3A2C8B6F11DECB17B0FA6C0F163423793A0EB95CB'
        curl.exe -fL --retry 2 -o "$release.tgz" $url
        if ($LASTEXITCODE -ne 0) { throw 'Kafka download failed.' }
        if ((Get-FileHash "$release.tgz" -Algorithm SHA512).Hash -ne $sha) { throw 'Bad SHA-512.' }
        tar.exe -xzf "$release.tgz"
        if ($LASTEXITCODE -ne 0) { throw 'Kafka extraction failed.' }
    }

    # Format only the first time. Keep the same cluster and topics on restart.
    if (!(Test-Path 'data\meta.properties')) {
        $storage = @("-Dlog4j2.configurationFile=$release/config/tools-log4j2.yaml", '-cp', "$release/libs/*", 'kafka.tools.StorageTool')
        $uuid = & $java @storage random-uuid
        if ($LASTEXITCODE -ne 0) { throw 'Could not generate cluster ID.' }
        & $java @storage format --standalone -t $uuid -c server.properties
        if ($LASTEXITCODE -ne 0) { throw 'Kafka storage format failed.' }
    }

    $options = @($tag, '-Xms128m', '-Xmx512m', '-Dkafka.logs.dir=logs',
        "-Dlog4j2.configurationFile=$release/config/log4j2.yaml",
        '-cp', "$release/libs/*", 'kafka.Kafka', 'server.properties')
    $run = Start-Process -FilePath $java -ArgumentList $options -WorkingDirectory $dir -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput "$dir\broker.out" -RedirectStandardError "$dir\broker.err"
    Set-Content -LiteralPath $pidFile -Value $run.Id -Encoding ascii
    for ($i = 0; $i -lt 60; $i++) {
        if ($run.HasExited) { break }
        if (9092 -in [Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port) {
            Write-Output "Kafka ready on 127.0.0.1:9092 (PID $($run.Id))."
            return
        }
        Start-Sleep -Seconds 1
    }
    throw "Check $dir\broker.err and $dir\broker.out"
} finally {
    Pop-Location
}
