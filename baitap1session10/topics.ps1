param([switch]$CheckOnly)

$ErrorActionPreference = 'Stop'
$kafka = Join-Path $env:LOCALAPPDATA 'MicroservicesExercises\session10-kafka\kafka_2.13-4.4.0'
$java = if ($env:JAVA_HOME) { "$env:JAVA_HOME\bin\java.exe" } else { (Get-Command java.exe).Source }
$broker = '127.0.0.1:9092'
$topics = [ordered]@{
    'medicine-stock-events'  = 3
    'medicine-price-updates' = 1
    'pharmacy-notifications' = 2
}

# TopicCommand is the Kafka CLI used by kafka-topics.bat.
$cli = @("-Dlog4j2.configurationFile=$kafka\config\tools-log4j2.yaml",
    '-cp', "$kafka\libs\*", 'org.apache.kafka.tools.TopicCommand', '--bootstrap-server', $broker)

if (!(Test-Path "$kafka\libs") -or 9092 -notin [Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port) {
    throw 'Run .\start-kafka.ps1 first.'
}

if (!$CheckOnly) {
    foreach ($name in $topics.Keys) {
        & $java @cli --create --if-not-exists --topic $name --partitions $topics[$name] --replication-factor 1
        if ($LASTEXITCODE -ne 0) { throw "Cannot create $name" }
    }
}

Write-Output "kafka-topics --bootstrap-server $broker --list"
& $java @cli --list
if ($LASTEXITCODE -ne 0) { throw 'Cannot list topics.' }

Write-Output "kafka-topics --bootstrap-server $broker --describe --exclude-internal"
$details = & $java @cli --describe --exclude-internal
if ($LASTEXITCODE -ne 0) { throw 'Cannot describe topics.' }
$details
foreach ($name in $topics.Keys) {
    $count = $topics[$name]
    if (!($details -match "Topic:\s+$name\s+.*PartitionCount:\s+$count\b")) {
        throw "Expected $count partitions for $name"
    }
}
