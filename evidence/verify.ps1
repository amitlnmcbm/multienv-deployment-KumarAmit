# Run from the project root after starting Compose. No ticket data is changed.
$ErrorActionPreference = 'Stop'
docker compose ps
foreach ($url in @('http://localhost:3000/', 'http://localhost:3000/dev', 'http://localhost:3000/prod', 'http://localhost:3001/', 'http://localhost:3002/')) {
    $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 15
    if ($r.StatusCode -ne 200) {throw "Failed at $url"}
    Write-Output "HTTP 200 $url"
}
foreach ($envName in @('dev','prod')) {
    $port = if ($envName -eq 'dev') {3001} else {3002}
    $label = if ($envName -eq 'dev') {'Development'} else {'Production'}
    $url = "http://localhost:$port/api/tickets"
    $result = Invoke-RestMethod -Uri $url -TimeoutSec 15
    if ($result.environment -ne $label -or $null -eq $result.tasks) {throw "Unexpected API response at $url"}
    $count = @($result.tasks).Count
    Write-Output "$url returned $label with $count tickets"
    docker compose exec -T "backend-$envName" python -c "from app import mongo; db=mongo.db; print(db.name, db.command('ping'), db.todos.count_documents({})); assert db.name=='tickets_$envName' and db.todos.count_documents({})==$count"
    if ($LASTEXITCODE -ne 0) {throw "Check $envName database, connectivity and counts"}
}
Write-Output 'HTTP, API and database checks passed. Check both dashboards in Chrome for correct rendering.'
