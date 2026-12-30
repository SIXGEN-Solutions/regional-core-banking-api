
$PkiRoot = Join-Path $PWD.Path "certificate\regional-mtls-integration"

docker run --rm `
  -v "${PkiRoot}:/pki:ro" `
  alpine:3.23 `
  sh -c 'apk add --no-cache curl ca-certificates >/dev/null && curl -v --tlsv1.3 --tls-max 1.3 --cacert /pki/regional-test-ca.crt --cert /pki/sixpay-client.crt --key /pki/sixpay-client.key --connect-to localhost:9443:host.docker.internal:9443 --noproxy localhost https://localhost:9443/actuator/health'

Write-Host "DOCKER_EXIT_CODE=$LASTEXITCODE"
