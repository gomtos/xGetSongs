# xGetSongs

YouTube 재생목록 ID를 입력하면 목록의 모든 영상에서 오디오를 추출해 m4a로 저장하고, 영상 주소 1개를 입력하면 그 영상의 오디오만 m4a로 저장하는 Windows 데스크톱 앱입니다. C++20과 Qt 6 Widgets로 만든 `xGetSongs.exe` 한 파일이고, Java나 따로 설치할 런타임은 필요 없습니다.

오디오는 YouTube의 AAC 원본(약 130kbps, itag 140)을 재인코딩 없이 그대로 저장합니다. 음질이 좋아지는 방식은 아니고 원본 그대로라는 뜻입니다.

파일명 형식: `{순위번호 001~999} {가수명} - {제목}.m4a`

예: `001 가수A - 제목A.m4a`

앱의 "파일명에 순번 포함" 옵션을 끄면 `{가수명} - {제목}.m4a`로 저장합니다(기본은 켜짐이고, 트랙 번호는 옵션과 상관없이 순위입니다). 순번이 없으면 한 재생목록에서 같은 가수와 제목의 영상이 같은 파일명이 될 수 있어서, "기존 파일 덮어쓰기"가 꺼져 있으면 하나만 저장하고 나머지는 건너뛰며 켜져 있으면 마지막에 끝난 것으로 덮어씁니다.

옛 판(Kotlin 서버와 Tauri 화면)은 태그 `last-kotlin-tauri`에 있습니다. 이 저장소의 `main`에는 Qt 판만 있습니다.

## 필요한 것

지원하는 Windows는 Windows 10 1903 이상입니다(exe가 시스템의 `icuuc.dll`을 씁니다). 받은 `xGetSongs.exe`를 쓰는 PC에 필요한 것:

| 도구 | 용도 | 설치 |
|---|---|---|
| yt-dlp | 영상에서 오디오 추출 | 앱의 "yt-dlp 설치" 버튼 또는 `winget install yt-dlp.yt-dlp` |
| ffmpeg | 태그와 커버 쓰기, 썸네일 변환 | `winget install Gyan.FFmpeg` |
| Node.js 22+ 또는 Deno 2.3+ | yt-dlp가 YouTube를 읽는 데 필요 | `winget install OpenJS.NodeJS` |
| Microsoft Edge WebView2 런타임 | 구글 가사 검색에만 씁니다 | Windows 11과 업데이트된 Windows 10에는 들어 있습니다 |

WebView2 런타임이 없으면 구글 가사 검색만 빠지고 나머지는 그대로 동작합니다. 앱 첫 화면 위쪽에서 yt-dlp, ffmpeg, Node.js(또는 Deno)의 설치 여부와 버전을 확인할 수 있습니다. 도구는 앱 전용 폴더 `%APPDATA%\xGetSongs\bin`에서 먼저 찾고, 없으면 `PATH`에서 찾습니다. ffmpeg 경로를 따로 지정하는 설정은 없습니다.

## 쓰는 법

`dist\xGetSongs.exe`를 실행합니다(만드는 법은 아래 "하나의 exe로 묶기"). 저장소 루트에서 `.\run.bat`을 실행하면 `dist\xGetSongs.exe`를 띄우고, 파일이 없으면 `package-exe.bat`으로 먼저 만듭니다.

1. 입력란에 재생목록 ID 또는 영상 주소를 넣고 `조회`를 누릅니다. 입력란 왼쪽의 `플레이리스트 ▾`에서 저장해 둔 목록을 고르면 입력란만 채워지고, `조회`는 직접 누릅니다.
2. 목록이 나오면 출력 폴더, 앨범명, 옵션을 확인하고 `다운로드 시작`을 누릅니다. 재생목록 안에서 `이 영상만 받기`를 누르면 그 영상 1개만 받는 모드로 바뀝니다.
3. 작업 중에는 `취소`를 누를 수 있고, 끝난 뒤에는 `실패 항목 재시도`, `다시 다운로드`, `새로 시작`을 쓸 수 있습니다.

옵션은 `기존 파일 덮어쓰기`, `파일명에 순번 포함`, `가사가 없으면 인터넷에서 검색`이고, 영상 1개일 때는 `순위 번호`도 정합니다. 앱은 출력 폴더와 이 세 옵션을 `%APPDATA%\xGetSongs\settings.json`에 저장해 두었다가 다음 실행에 되살립니다. 입력한 주소, 영상 1개의 순위 번호, 앨범명(폴더명)은 기억하지 않습니다. 출력 폴더의 기본값은 `<사용자 폴더>\Music\xGetSongs`입니다.

동시에 받는 곡 수는 고르지 않고 자동으로 정합니다. 이 컴퓨터의 프로세서(논리 코어) 수의 70%이고, 소수점은 버리며 최소 1개입니다(프로세서 12개이면 8개, 4개이면 2개).

작업이 끝나면(취소와 중단도 포함) 버튼 줄에 `완료 — 성공 8 · 건너뜀 0 · 실패 1 · 소요 3분 05초`처럼 결과와 걸린 시간을 보여 줍니다.

한 번에 보여 주는 곡은 앞 999개까지입니다. 그보다 길면 "999개를 넘어 앞 999개만 표시합니다."라고 알려 줍니다.

### 플레이리스트

`플레이리스트 ▾` 메뉴 맨 아래의 `목록 관리…`에서 자주 받는 재생목록의 이름과 ID를 관리합니다. 목록은 `%APPDATA%\xGetSongs\playlists.json`에 저장됩니다.

- `추가`, `수정`, `삭제`, `위로`, `아래로`로 직접 편집합니다.
- `초기화`는 원격 목록(`https://www.gtcsoft.kr/remote_config/cherry_music_rc.json`)을 받아 지금 목록에 없는 것만 끝에 더합니다. 이미 있는 항목은 그대로 두고(재생목록 ID가 같으면 있는 것으로 봅니다), 한국어 목록을 먼저, 영어 목록을 그 뒤에 더합니다. 받지 못하면 목록은 그대로입니다. 이 요청은 `초기화`를 누를 때만 보냅니다.

### 정보 창

도구 상태를 보여 주는 위쪽 칸의 `정보` 버튼은 앱 버전, MIT 라이선스, Qt(LGPLv3, 정적 링크) 고지, 앱에 들어 있는 라이브러리 목록을 보여 줍니다.

## 저장 위치

- 재생목록: 출력 폴더 안에 재생목록 이름의 폴더를 만들어 그 안에 저장합니다. 예: `D:\Music\내 목록\001 가수A - 제목A.m4a`. 폴더 이름의 금지 문자(`\ / : * ? " < > |`)는 전각 문자로 바꾸고 80자로 줄이며, 이름이 비면 `재생목록`을 씁니다. 같은 이름의 재생목록은 같은 폴더를 씁니다.
- 영상 1개: 폴더를 만들지 않고 출력 폴더에 바로 저장합니다.
- 폴더 이름은 `앨범명 (폴더명)` 입력란 하나로 정합니다. 조회하면 재생목록 제목이 채워지고(영상 1개는 비어 있음), 다른 이름을 쓰면 재생목록이든 영상 1개든 출력 폴더 안의 그 이름의 폴더에 저장하며 그 이름이 모든 파일의 앨범 태그가 됩니다(폴더 이름은 금지 문자 처리, 80자 제한, 빈 이름은 `재생목록`으로 위의 규칙과 같고, 태그에는 입력한 원문을 씁니다). 고치지 않거나 비우면 위의 기본 동작 그대로입니다.

목록을 조회하면 출력 폴더 입력란 아래에 `저장 위치: …`가 표시되고, 그 줄의 `탐색기에서 보기` 버튼으로 그 폴더를 탐색기에서 열 수 있습니다(폴더가 아직 없으면 가장 가까운 상위 폴더를 엽니다).

## 태그

받은 m4a마다 MP4 태그를 씁니다(재인코딩 없음, 텍스트는 UTF-8). 값은 파일명과 달리 금지 문자를 바꾸거나 길이를 줄이지 않은 원문입니다. 예외는 ffmpeg의 메타데이터 파일 형식 때문에 값 끝의 `\`를 전각 `＼`로 바꾸고 줄바꿈과 탭을 뺀 제어 문자를 지우는 것뿐입니다.

- 제목: 파싱한 제목
- 가수: 파싱한 가수
- 앨범 아티스트: 모든 곡에서 `Various Artists`
- 앨범: 앨범명 입력란을 고치지 않거나 비우면 폴더 이름과 같은 재생목록 제목입니다. 칸을 고쳐 쓰면 모든 곡에 그 이름을 씁니다. 영상 1개는 폴더가 없으니 영상 자체의 앨범(YouTube가 앨범 정보를 알고 있을 때, yt-dlp의 `album`)을 쓰고, 그것도 없으면 쓰지 않습니다.
- 트랙 번호: 순위
- 주석: 영상 URL
- 가사: 아래 "가사 검색"
- 커버: 썸네일의 가운데를 정사각형으로 잘라 넣습니다(썸네일이 없으면 커버 없이 태그만 씁니다)

태그를 쓰지 못하면 그 항목은 실패로 처리되며 `실패 항목 재시도` 버튼으로 다시 받을 수 있습니다.

### 가사 검색

가사는 세 곳을 차례로 찾습니다.

1. 영상 설명란: `[Lyrics]`나 `가사`처럼 제목만 있는 줄이 있으면 그 아래 가사를 가져옵니다. 처음 나온 가사 구역 하나만 쓰고, 가사가 3줄이 안 되면 찾지 못한 것으로 봅니다.
2. LRCLIB(lrclib.net): 공개 가사 데이터베이스입니다. 아티스트, 제목, 앨범, 길이로 찾고, 제목과 아티스트가 맞고 길이 차가 8초 이하인 결과만 씁니다(다른 버전은 제외). 서비스가 응답하지 않거나 요청이 너무 많다고 하면 5분 동안 검색을 쉽니다.
3. 구글 검색 결과의 가사 카드: 앱 안에 보이지 않게 숨겨 둔 WebView2 창(InPrivate 모드)으로 `가수 제목 lyrics`를 검색하고 카드의 줄을 문단 단위로 읽습니다. 호출 사이에 10초 이상 간격을 두고, CAPTCHA·동의창·429·시간 초과가 나오면 우회하지 않고 5분부터 시작해 최대 60분까지 늘려 가며 구글 검색을 쉽니다.

2번과 3번은 `가사가 없으면 인터넷에서 검색` 옵션이 켜져 있을 때(기본)만 합니다. 이때 아티스트, 제목(그리고 LRCLIB에는 앨범과 길이)이 lrclib.net과 구글로 보내지므로, 보내고 싶지 않으면 옵션을 끄세요(그러면 설명란에 가사가 있는 곡만 가사가 들어갑니다). 어디서도 못 찾으면 가사 태그를 쓰지 않습니다. 목록의 완료된 각 행에는 `완료 · 가사 ✓ 설명란`, `완료 · 가사 ✓ 인터넷`, `완료 · 가사 없음`, `완료 · 가사 없음 (검색 끔)` 중 하나가 표시됩니다.

구글 카드는 곡의 버전(일본어판, 라이브 등)을 알려 주지 않아 다른 버전의 가사가 섞일 수 있습니다. 구글이 카드의 마크업을 바꾸면 이 단계는 조용히 실패하고 로그에 `카드는 있으나 줄을 읽지 못함`이 남습니다. 구글 약관은 자동 질의를 사실상 금지하고 가사는 저작물이므로 개인 용도로만 쓰세요.

## 설정, 로그, 크래시 덤프

모두 `%APPDATA%\xGetSongs` 아래에 있습니다(`APPDATA` 환경 변수가 없으면 `%USERPROFILE%\.xgetsongs`).

| 파일 | 내용 |
|---|---|
| `settings.json` | 마지막에 쓴 옵션 |
| `playlists.json` | 플레이리스트 |
| `bin\` | 앱이 설치한 yt-dlp |
| `work\` | 내려받는 동안의 작업 폴더. 앱이 시작할 때 지난 실행이 남긴 내용을 지웁니다(출력 폴더가 다른 드라이브면 그 출력 폴더 안의 `job-…` 폴더) |
| `logs\xgetsongs.log` | 로그. 날짜와 5MB 단위로 `xgetsongs.<날짜>.<N>.log`로 넘기고 7일, 합계 50MB까지 보관합니다. 폴더를 만들 수 없으면 `%TEMP%\xgetsongs-logs`에 씁니다 |
| `logs\last-run.txt` | 지난 실행이 제대로 끝났는지 적은 작은 파일 |
| `logs\xgetsongs-crash.dmp` | 앱이 죽었을 때의 미니덤프. 다음에 죽을 때 덮어씁니다 |

구글 가사용 WebView2의 사용자 데이터는 `%LOCALAPPDATA%\xGetSongs\qt-webview2`에 있습니다.

- 로그는 한 줄마다 바로 기록하므로 강제 종료돼도 마지막 줄이 남습니다. 시작 정보, 작업 시작과 옵션, 항목별 완료·건너뜀·실패와 사유, 작업 요약, 취소, 종료 기록(`종료 시작: …`)을 적습니다. 토큰, 요청 헤더, 가사, 영상 제목과 파일 이름은 적지 않고, 오류 문구 속의 파일 경로와 파일 이름도 `<경로>`, `<파일명>`으로 가립니다.
- 지난 실행이 강제 종료나 죽음으로 끝났으면 다음 실행 때 로그에 경고가 남고, 화면 위쪽에 `지난 실행이 비정상적으로 끝났습니다. 로그 폴더: …` 한 줄이 보입니다(닫기 단추로 닫을 수 있습니다).
- 크래시 덤프에는 그때 메모리에 있던 것(곡 제목 등)이 들어 있을 수 있습니다. 덤프는 PC 밖으로 나가지 않으니, 필요 없으면 파일을 그냥 지우세요. 화면 스레드가 5초 넘게 멈추면 덤프 없이 로그에 `화면 스레드가 N초 동안 응답하지 않음` 줄만 남습니다.
- 문제를 알릴 때는 가장 최근의 `xgetsongs.log`를 함께 보내 주세요. 로그에는 출력 폴더와 앱 폴더의 경로가 들어 있지만 곡 제목과 파일 이름은 없습니다.
- 앱을 두 번 실행해도 두 번째는 첫 창을 앞으로 가져오고 바로 끝납니다.

## 하나의 exe로 묶기

```powershell
.\package-exe.bat
```

`cmake --preset qt-release`와 빌드를 한 뒤 `dist\xGetSongs.exe` 한 파일(약 22MB)을 만듭니다. Qt와 C 런타임이 정적으로 들어 있어 이 파일만 복사해 가면 됩니다. 만드는 PC에는 아래 "소스에서 빌드"의 준비물이 필요합니다. vcpkg는 환경 변수 `VCPKG_ROOT`에서 찾고, 없으면 `C:\dev\vcpkg`를 씁니다.

- `dist`에 Qt 판이 아닌 `xGetSongs.exe`가 있으면 덮어쓰기 전에 `dist\xGetSongs-tauri.exe`로 복사해 둡니다(그 파일이 이미 있으면 그대로 둡니다).
- `xGetSongs`가 떠 있어서 파일을 바꿀 수 없으면 아무것도 바꾸지 않고, 닫은 뒤 다시 실행하라는 말과 함께 멈춥니다.
- 서명하지 않은 파일이라 내려받은 뒤 처음 실행할 때 Windows SmartScreen이 경고할 수 있습니다.

## 소스에서 빌드

준비물:

- Visual Studio 2022의 "C++를 사용한 데스크톱 개발"(MSVC와 함께 오는 CMake, Ninja)
- vcpkg(저장소 밖). 프리셋이 위치를 환경 변수 `VCPKG_ROOT`에서 읽습니다. `qt/vcpkg.json`의 `builtin-baseline`이 vcpkg 기준선을 고정합니다.
- 의존성은 vcpkg 매니페스트(`qt/vcpkg.json`)가 설치합니다: Qt 6.11.3(`qtbase`)과 `webview2`. 트리플렛은 `x64-windows-static`입니다. 켠 `qtbase` 기능은 `gui`, `widgets`, `network`, `thread`, `concurrent`, `testlib`, `freetype`, `harfbuzz`, `png`, `doubleconversion`, `pcre2`입니다. TLS는 Windows의 Schannel을 씁니다.

프리셋은 `qt-release`(Release, 빌드 폴더 `build/qt`)와 `qt-debug`(Debug, `build/qt-debug`)입니다. 저장소 루트의 개발자용 명령 프롬프트(`vcvars64.bat`을 부른 셸)에서:

```
set VCPKG_ROOT=C:\dev\vcpkg
cmake --preset qt-release -S qt
cmake --build build/qt
```

`xGetSongs.exe`는 `build/qt/xGetSongs.exe`에 생깁니다. 그 exe만 빌드하려면 `cmake --build build/qt --target xGetSongs`입니다. **처음 빌드는 오래 걸립니다.** Qt를 소스에서 빌드하기 때문입니다(이 PC에서 의존성 바이너리 캐시가 없을 때 약 1시간 반, 캐시가 있으면 약 26분이 걸렸습니다). 다음부터는 변경한 부분만 빌드합니다. 빌드 설정은 경고를 오류로 다룹니다(`/W4 /WX`).

## 시험

```
ctest --test-dir build/qt --output-on-failure
ctest --test-dir build/qt-debug --output-on-failure     # qt-debug를 빌드한 뒤. Qt의 단언과 범위 검사가 켜져 있습니다
```

기본 `ctest`는 실제 도구도 네트워크도 건드리지 않습니다. 화면 시험은 창을 띄우지 않는 `offscreen` 플랫폼에서 돕니다. 실제 yt-dlp, ffmpeg, LRCLIB, 구글을 쓰는 통합 시험(`qt/tests/integration/`)은 환경 변수 `XGS_INTEGRATION=1`이 있을 때만 돌고, 아니면 건너뜁니다(ctest 레이블 `integration`). 실제 서비스에 요청을 보내므로 필요할 때만 돌리세요. 자세한 환경 변수는 [qt/README.md](qt/README.md)에 있습니다.

점검 스크립트(저장소 루트에서, PowerShell):

```powershell
powershell -NoProfile -File qt\tools\forbidden-calls.ps1   # 금지한 호출이 소스에 없는지 확인
powershell -NoProfile -File qt\tools\notices.ps1 -Check    # THIRD-PARTY-NOTICES.md의 라이브러리 고지가 최신인지 확인
powershell -NoProfile -File qt\tools\test-package.ps1      # package-exe.ps1의 복사·백업·잠긴 파일 처리를 임시 폴더에서 시험
```

## 폴더 구조

```
qt/core/       정적 라이브러리 xgscore: 입력 판별, 제목 파싱, 파일명, yt-dlp·ffmpeg 호출, 태그, 가사(LRCLIB, 구글 카드), 작업과 동시성, 로그 파일과 진단
qt/webview/    WebView2로 구글 가사 카드를 읽는 숨은 창
qt/ui/         화면 상태, 설정과 플레이리스트 저장, 엔진 연결(Qt Widgets 없이 시험할 수 있는 부분)
qt/app/        xGetSongs.exe: 주 창, 대화상자, 단일 인스턴스, 진단과 크래시 덤프, 아이콘과 버전 정보
qt/tests/      Qt Test 시험(통합 시험은 qt/tests/integration)
qt/tools/      점검 스크립트(forbidden-calls.ps1, notices.ps1, test-package.ps1)
docs/          설계서, 계획서, 단계별 보고서(옛 판의 것도 기록으로 남겨 둠)
```

저장소 루트에는 `package-exe.bat`과 `package-exe.ps1`(포장), `run.bat`(실행), `LICENSE`, `THIRD-PARTY-NOTICES.md`가 있습니다. Qt 판의 설계와 단계별 기록은 [docs/superpowers/specs/2026-11-15-qt-rewrite-and-playlists-design.md](docs/superpowers/specs/2026-11-15-qt-rewrite-and-playlists-design.md)와 같은 폴더의 `qt-*-report.md`에 있습니다.

## 알려진 제한

- 음질은 YouTube의 AAC 원본(약 130kbps)을 그대로 쓰며 고를 수 없습니다. m4a를 읽지 못하는 오래된 기기에서는 재생되지 않고, mp3로 받는 방법은 없습니다. YouTube가 m4a 오디오를 주지 않는 영상은 "m4a 오디오 형식이 없습니다."로 실패하고 `실패 항목 재시도`로 다시 받을 수 있습니다.
- 재생목록의 모든 곡이 "m4a 오디오 형식이 없습니다."로 실패하면 영상 문제가 아니라 yt-dlp가 낡았거나 JavaScript 런타임(Node.js, Deno)에 문제가 있는 것일 수 있습니다. 앱 위쪽의 `yt-dlp 업데이트` 버튼으로 최신 버전으로 바꾸고 Node.js 22+ 또는 Deno 2.3+가 설치돼 있는지 확인한 뒤 다시 받으세요.
- ffmpeg가 없으면 다운로드를 시작하기 전에 첫 항목이 실패하며 작업이 중단됩니다. 도구 패널의 안내를 먼저 확인하세요.
- Windows 10 1903보다 오래된 Windows에서는 실행되지 않습니다.
- 앱은 한국어 화면만 있습니다.

## 옛 판(Kotlin과 Tauri)에서 넘어온 분께

옛 판의 소스는 태그 `last-kotlin-tauri`에 있습니다(`git checkout last-kotlin-tauri`). 설정(`settings.json`)과 로그 폴더는 옛 판과 같은 위치를 씁니다.

옛 판은 Java 런타임을 `%LOCALAPPDATA%\xGetSongs\runtime`에 풀어 두었습니다. Qt 판은 그 폴더를 쓰지 않으니, 옛 판을 더 쓰지 않으면 손으로 지워도 됩니다. 탐색기에서 그 폴더를 열어 지우거나 PowerShell에서 다음을 실행하세요.

```powershell
Remove-Item -Recurse "$env:LOCALAPPDATA\xGetSongs\runtime"
```

옛 판을 다시 쓰면 다시 풀립니다.

## 주의

- 내려받은 콘텐츠의 저작권과 YouTube 서비스 약관은 사용자의 책임입니다. 본인이 사용할 목적으로만 쓰세요.
- 가사는 저작물입니다. 개인 사용 목적으로만 쓰세요.

## 라이선스

앱은 MIT 라이선스입니다([LICENSE](LICENSE)). Qt 6은 GNU LGPL v3에 따라 정적으로 링크해 씁니다. Qt 소스는 https://download.qt.io/official_releases/qt/ 에서 받을 수 있고, 이 저장소에 앱의 소스와 빌드 방법이 있어 다른 Qt로 다시 빌드할 수 있습니다. 각 라이브러리의 저작권 고지와 라이선스 전문(LGPLv3, GPLv3 포함)은 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)에 있습니다.
