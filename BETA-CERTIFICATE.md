# 베타 인증서 설치·제거 방법

Content Studio 베타 설치 파일은 **베타 전용 자체 서명 인증서**로 서명돼 있어요. 상용 인증서(공인 인증기관 발급)가 아니라서 Windows는 기본으로 이 서명자를 믿지 않아요. 앱의 자동 업데이트는 새 설치 파일의 서명이 “유효”하고 서명자가 정해진 이름과 같을 때만 설치하기 때문에, **자동 업데이트를 쓰려면 이 인증서를 내 계정에 신뢰 등록해야 해요.** 등록하지 않으면 설치 파일은 수동으로 실행할 수 있지만 자동 업데이트는 안전을 위해 “서명을 확인하지 못했어요”로 멈춰요.

## 인증서 정보 (설치 전에 꼭 대조해 주세요)

| 항목 | 값 |
|---|---|
| 서명자 | `CN=Content Studio Beta, O=Content Studio Beta Signing` |
| SHA-1 지문 | `A33D1F7E8F18E0703C7359CC1B52BC4ED6B2211F` |
| SHA-256 지문 | `08F8A870597087693184F1286EAB7BC55929491A06132860932A6A900CAB6004` |
| 유효기간 | 2027-12-17까지 |
| 용도 | 코드 서명 전용(인증서를 새로 발급하는 권한 없음) |

지문이 다르면 설치하지 마세요. 이 저장소가 아닌 곳에서 받은 인증서는 믿지 마세요.

## 신뢰 범위

- 이 인증서는 **내 Windows 계정(현재 사용자)** 의 “신뢰할 수 있는 루트 인증 기관”에만 등록해요. PC의 다른 계정과 시스템 전체에는 영향이 없어요.
- 인증서의 용도가 코드 서명 하나로 제한돼 있고 다른 인증서를 발급할 수 없어요(`CA: false`). 설치 스크립트도 이 조건과 지문이 맞을 때만 등록해요.
- 개인키는 배포자 쪽에만 있고 이 저장소나 설치 파일에는 없어요. 공개 인증서(`content-studio-beta.cer`)만 올라가 있어요.

## 설치 (현재 사용자)

1. 이 저장소에서 `content-studio-beta.cer` 와 `trust-cert.ps1` 을 같은 폴더에 내려받아요.
2. PowerShell을 열고(관리자 권한 불필요) 그 폴더에서 실행해요.

```powershell
powershell -ExecutionPolicy Bypass -File .\trust-cert.ps1 -Action install -CerPath .\content-studio-beta.cer -Thumbprint A33D1F7E8F18E0703C7359CC1B52BC4ED6B2211F -Scope CurrentUser
```

3. Windows가 “루트 인증서를 설치하려고 합니다” 보안 경고를 보여 주면 서명자와 지문을 확인하고 **예**를 눌러요.
4. 확인: 

```powershell
powershell -ExecutionPolicy Bypass -File .\trust-cert.ps1 -Action status -Thumbprint A33D1F7E8F18E0703C7359CC1B52BC4ED6B2211F -Scope CurrentUser
```

## 제거 (원래대로 되돌리기)

```powershell
powershell -ExecutionPolicy Bypass -File .\trust-cert.ps1 -Action remove -Thumbprint A33D1F7E8F18E0703C7359CC1B52BC4ED6B2211F -Scope CurrentUser
```

지문이 정확히 같은 인증서 하나만 지워요. 지운 뒤에는 앱의 자동 업데이트가 서명 확인 단계에서 멈춰요(앱 자체와 내 데이터에는 영향 없어요). 직접 지우려면 `certmgr.msc` → 신뢰할 수 있는 루트 인증 기관 → 인증서 → “Content Studio Beta”를 삭제해도 돼요.

## 알아 둘 점

- 설치 파일을 처음 실행하면 Windows SmartScreen이 “PC를 보호했습니다”를 보여 줄 수 있어요. 자체 서명이라 평판이 없기 때문이에요. 파일 출처가 이 저장소이고 `SHA256SUMS.txt` 와 해시가 같은지 확인한 뒤 **추가 정보 → 실행**을 눌러요. 인증서를 등록해도 이 SmartScreen 경고는 남을 수 있어요.
- 인증서는 2027-12-17에 만료돼요. 그 전에 새 인증서로 바꾸고 이 저장소에 안내를 올릴게요. 바꿀 때 한 번은 수동 설치가 필요해요.
- 자체 서명은 정식 인증서보다 신뢰 수준이 낮아요. 이 방식은 소수 베타 테스터용이고, 정식 배포 전에 공인 인증서로 바꿀 예정이에요.
