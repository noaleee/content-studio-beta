<#
  베타 서명 인증서를 '이 컴퓨터(또는 이 Windows 계정)가 믿도록' 켜고 끄는 스크립트.
  기본 범위는 CurrentUser(이 Windows 계정 하나만, 관리자 권한 불필요). 다른 사용자·시스템 전체에는 영향이 없다.

  사용:
    .\trust-cert.ps1 -Action status  -CerPath .\beta.cer -Thumbprint <지문>
    .\trust-cert.ps1 -Action install -CerPath .\beta.cer -Thumbprint <지문>     # 설치(Windows 가 확인 창을 띄운다 — '예')
    .\trust-cert.ps1 -Action remove  -Thumbprint <지문>                          # 제거(원래 상태로 복구)

  안전장치:
    - install 은 파일의 지문이 -Thumbprint 와 같을 때만 진행한다(다른 파일을 잘못 설치하는 일 방지).
    - 인증서 용도가 '코드 서명' 뿐이고 CA 가 아닌지 확인한 뒤에만 설치한다.
    - remove 는 지문이 정확히 일치하는 인증서 하나만 지운다.
#>
param(
  [Parameter(Mandatory)][ValidateSet('status', 'install', 'remove')][string]$Action,
  [string]$CerPath,
  [Parameter(Mandatory)][string]$Thumbprint,
  [ValidateSet('CurrentUser', 'LocalMachine')][string]$Scope = 'CurrentUser'
)
$ErrorActionPreference = 'Stop'
$thumb = ($Thumbprint -replace '\s', '').ToUpper()
$store = New-Object System.Security.Cryptography.X509Certificates.X509Store('Root', $Scope)

function Find-InStore {
  $store.Open('ReadOnly')
  try { return @($store.Certificates | Where-Object { $_.Thumbprint -eq $thumb }) } finally { $store.Close() }
}

switch ($Action) {
  'status' {
    $f = Find-InStore
    if ($f.Count -gt 0) { "설치돼 있어요 ($Scope\Root): $($f[0].Subject) · 유효기간 $($f[0].NotAfter.ToString('yyyy-MM-dd'))" } else { "설치돼 있지 않아요 ($Scope\Root)" }
  }
  'install' {
    if (-not $CerPath -or -not (Test-Path -LiteralPath $CerPath)) { throw '인증서 파일(-CerPath)을 찾을 수 없어요.' }
    $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2((Resolve-Path -LiteralPath $CerPath).Path)
    if ($cert.Thumbprint -ne $thumb) { throw "지문이 달라요. 파일 $($cert.Thumbprint) / 기대 $thumb — 설치하지 않아요." }
    $eku = $cert.Extensions | Where-Object { $_ -is [System.Security.Cryptography.X509Certificates.X509EnhancedKeyUsageExtension] }
    $bc = $cert.Extensions | Where-Object { $_ -is [System.Security.Cryptography.X509Certificates.X509BasicConstraintsExtension] }
    $ekuOk = $eku -and @($eku.EnhancedKeyUsages).Count -eq 1 -and $eku.EnhancedKeyUsages[0].Value -eq '1.3.6.1.5.5.7.3.3'
    if (-not $ekuOk) { throw '인증서 용도가 코드 서명 하나가 아니에요 — 설치하지 않아요.' }
    if ($bc -and $bc.CertificateAuthority) { throw 'CA 인증서예요 — 설치하지 않아요.' }
    if ($cert.NotAfter -lt (Get-Date)) { throw '유효기간이 지났어요 — 설치하지 않아요.' }
    if ((Find-InStore).Count -gt 0) { '이미 설치돼 있어요. 변경 없음.'; return }
    $store.Open('ReadWrite'); try { $store.Add($cert) } finally { $store.Close() }
    if ((Find-InStore).Count -eq 0) { throw '설치 확인에 실패했어요.' }
    "설치했어요 ($Scope\Root): $($cert.Subject)"
    '되돌리려면: .\trust-cert.ps1 -Action remove -Thumbprint ' + $thumb
  }
  'remove' {
    $f = Find-InStore
    if ($f.Count -eq 0) { '설치돼 있지 않아요. 변경 없음.'; return }
    $store.Open('ReadWrite'); try { $store.Remove($f[0]) } finally { $store.Close() }
    if ((Find-InStore).Count -gt 0) { throw '제거 확인에 실패했어요.' }
    "제거했어요 ($Scope\Root): $thumb"
  }
}
