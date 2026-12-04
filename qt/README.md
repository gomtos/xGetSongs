# xGetSongs Qt 판

C++20 / Qt 6 Widgets로 다시 쓰는 xGetSongs. 이 폴더가 앱의 소스 전부다(옛 Kotlin·Rust·Tauri 판은 지웠고 태그 `last-kotlin-tauri`에 있다).

## 필요한 것

- Visual Studio 2022 (MSVC, 함께 오는 CMake와 Ninja)
- vcpkg (저장소 밖). 프리셋은 그 위치를 환경 변수 `VCPKG_ROOT`에서 읽는다. 이 PC에서는 `C:\dev\vcpkg`. 기준선 커밋 `4702e381dbbd9b54d3f7e1eb565cd8981c1814cd`(`qt/vcpkg.json`의 `builtin-baseline`)
- Qt 6.11.3 (vcpkg 포트 `qtbase`), 트리플렛 `x64-windows-static`(Qt와 CRT 정적 링크)
- 지원 Windows: Windows 10 1903 이상 (`_WIN32_WINNT=0x0A00`, exe가 시스템의 `icuuc.dll`을 쓴다)

## 공통 명령

저장소 루트에서 실행한다. vcpkg 의존성은 매니페스트 모드라 빌드 폴더의 `vcpkg_installed`(`build/qt/vcpkg_installed`)에 설치된다. 첫 명령은 그 호출에만 `VCPKG_ROOT`를 정한다(`&&` 앞에 공백을 두지 않는다. 두면 값 끝에 공백이 붙는다).

```
cmd /c "set VCPKG_ROOT=C:\dev\vcpkg&& call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" && cmake --preset qt-release -S qt && cmake --build build/qt"
ctest --test-dir build/qt --output-on-failure
```

관문 점검(아래 "관문")은 이 명령들에 스크립트 몇 개를 더한다. 실행 파일(테스트 포함)은 `build/qt/` 바로 아래에 생긴다(`CMAKE_RUNTIME_OUTPUT_DIRECTORY`).

### 디버그 빌드

프리셋 `qt-debug`는 `build/qt-debug`에 Debug(`/MTd`)로 빌드한다. Qt의 단언(`Q_ASSERT`)과 `QString`/`QList` 범위 검사가 켜져 있어서, 릴리스에서는 조용히 지나가는 범위 밖 접근이 테스트를 멈춘다. 의존성은 그 폴더의 `vcpkg_installed`에 바이너리 캐시에서 다시 설치된다. 관문에서 릴리스 테스트 다음에 돌린다.

```
cmd /c "set VCPKG_ROOT=C:\dev\vcpkg&& call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" && cmake --preset qt-debug -S qt && cmake --build build/qt-debug"
ctest --test-dir build/qt-debug --output-on-failure
```

### 실제 도구 통합 테스트

`tests/integration/`의 `tst_real_ffmpeg_tagging`(Kotlin `RealFfmpegTaggingIntegrationTest`, 8개), `tst_real_ytdlp`(Kotlin `RealYtDlpIntegrationTest`의 4개와 더한 2개), `tst_real_download`(같은 Kotlin 클래스의 나머지 1개 `downloadsAShortVideoAsM4aWithoutReencoding`와 더한 1개), `tst_real_lrclib`(Kotlin `RealLrclibIntegrationTest`, 4개와 더한 2개)는 실제 ffmpeg·ffprobe·yt-dlp를 돌리고 실제 LRCLIB에 묻는다. 환경 변수 `XGS_INTEGRATION`이 `1`일 때만 돌고, 아니면 모든 시험이 건너뜀(`SKIP`)으로 끝나서 보통 `ctest`는 도구도 네트워크도 건드리지 않는다. ctest 레이블은 `integration`이다(`ctest -L integration`으로 이것만, `-LE integration`으로 이것을 빼고).

```
$env:XGS_INTEGRATION='1'; build/qt/tst_real_ffmpeg_tagging.exe -o "$env:TEMP\xgs-ffmpeg.txt,txt"; build/qt/tst_real_ytdlp.exe -o "$env:TEMP\xgs-ytdlp.txt,txt"; build/qt/tst_real_download.exe -o "$env:TEMP\xgs-download.txt,txt"; build/qt/tst_real_lrclib.exe -o "$env:TEMP\xgs-lrclib.txt,txt"; Remove-Item Env:XGS_INTEGRATION
```

- 도구는 Kotlin 통합 테스트와 같은 곳에서 찾는다: `ToolLocator`에 `%APPDATA%\xGetSongs\bin`(`APPDATA`가 없으면 `<사용자 폴더>\.xgetsongs\bin`)을 주고, 그다음 `PATH`. 그 폴더는 읽기만 하고 거기 있는 `yt-dlp.exe`·`ffmpeg.exe`를 실행할 뿐 아무것도 쓰거나 고치지 않는다(`yt-dlp -U`도 부르지 않는다). ffprobe는 찾은 ffmpeg 옆(`ffmpeg.exe` → `ffprobe.exe`)에 있어야 한다.
- 건너뛰는 조건은 Kotlin의 `assumeTrue`와 같고 문구도 같다: ffmpeg 쪽은 `ffmpeg and ffprobe must be installed`, yt-dlp 쪽은 `yt-dlp, ffmpeg and Node 22+/Deno 2.3+ must be installed`(js 런타임은 `ToolLocator`가 찾은 deno나 node; Kotlin처럼 버전은 보지 않는다).
- ffmpeg 쪽은 네트워크를 쓰지 않는다(무음 m4a와 빨간 그림을 ffmpeg로 만들어 태그를 쓰고 ffprobe로 읽는다).
- yt-dlp 쪽은 유튜브에 실제 요청을 보낸다: 재생목록 `PL2HEDIx6Li8jGsqCiXUq9fzCqpH99qqHV`의 목록(`--flat-playlist`), 영상 `kcx0a2OAhN0`·`7mDDM0eBWR0`·`jNQXAC9IVRw`(두 번)의 정보 파일과 썸네일(`--skip-download`, 오디오 없음). 한 번 돌리면 yt-dlp를 다섯 번 띄운다. 오디오를 내려받는 `writesTheInfoFileNextToTheM4aAndTheTestVideoHasNoAlbum`(19초 영상)은 `XGS_INTEGRATION_AUDIO=1`도 있어야 돈다.
- `tst_real_download`(Q2d)는 두 시험 모두 `XGS_INTEGRATION=1`과 `XGS_INTEGRATION_AUDIO=1`이 둘 다 있어야 돌고 아니면 건너뛴다. `downloadsAShortVideoAsM4aWithoutReencoding`은 Kotlin의 같은 시험(내려받기 작업 전체로 19초 영상 `jNQXAC9IVRw`의 오디오를 받고, 실제 LRCLIB에 묻고, ffprobe로 태그·스트림·표지를 본다)의 단언을 모두 옮겼다. 더한 `cancellingARealDownloadLeavesNoToolProcessBehind`는 같은 영상을 받다가 첫 진행률 이벤트 뒤에 취소해 `JobDone(Cancelled)`, 그 작업이 띄운 프로세스(작업 시작 뒤에 생기고 명령줄에 시험의 임시 폴더 이름이 든 것)가 남지 않음, 작업 폴더가 지워짐을 본다(`tests/helpers/own_processes.h`; 다른 프로세스는 보지도 죽이지도 않는다). 서비스가 준 곡 이름·파일 이름·태그 값·가사는 찍지 않는다(크기, 태그 키, 가사 태그 수, 단계, 스트림만). 계획 검증에서는 돌리지 않았다.
- `tst_real_lrclib`는 실제 `https://lrclib.net`에 묻는다(한 번 돌리면 요청 15개 안팎, 최악은 30개 남짓). Kotlin처럼 서비스가 세 번(2초 간격) 답하지 않거나 5xx만 주면 실패가 아니라 건너뜀(`lrclib.net must answer`). 가사는 저작물이라 **가사 글자와 곡 이름 값은 찍지도 저장하지도 않는다**: 출력은 상태 코드, 키 이름과 값의 종류, 줄 수·글자 수뿐이고, 단언은 실패 메시지에도 가사가 실리지 않게 쓴다. 더한 두 시험: `theRealServiceIsReachedOverSchannelTls`(실제 TLS 연결로 상태 200~599)와 `downloadsTheRealYtDlpExecutable`(`XGS_INTEGRATION_DOWNLOAD=1`일 때만 `tools::YtDlpUrl`의 약 18MB를 받아 `MZ`로 시작하는지 본다; 디스크에 쓰지 않고 실행하지 않으며, 다른 때는 늘 건너뜀). 계획 검증에서는 `XGS_INTEGRATION_DOWNLOAD`와 `XGS_INTEGRATION_AUDIO`를 켜지 않는다.
- `tst_real_google`(Q3, 슬롯 `oneSongIsLookedUpWithOneRequest`, Kotlin 짝 없음)는 실제 구글에 한 곡(Q3 계획 결정 15의 곡)을 한 번 묻는다. `XGS_INTEGRATION=1`과 `XGS_INTEGRATION_GOOGLE=1`이 둘 다 있을 때만 돌고, 아니면 아무것도 만들기 전에 건너뛴다(숨은 창도 요청도 없음). `Found`(줄 3 이상)면 통과, 막히거나 카드가 없으면 실패가 아니라 로그 줄(결과 이름과 개수)을 알리고 건너뛴다(우회하지 않는다). 출력은 로그 줄·걸린 시간뿐이고 가사와 곡은 찍지 않는다. 사용자의 허락 없이는 돌리지 않는다.
- Q3 Task 4가 더한 시험(`last-kotlin-tauri` 태그의 `qt/tools/test-classes.json`의 `added`): `tst_google_lyrics_fetcher`에 `stoppingEndsEveryWaitingLookupPromptly`, `aStopDuringTheIntervalWaitMakesNoTrip`, `lookupsFromManyThreadsNeverOverlapAndKeepTheInterval`, `theSecondOfTwoWaitersForOneSongUsesTheRememberedAnswer`, `aWaiterForTheTurnWakesOnItsOwnStopWhileAnotherLookupHoldsIt`(`tst_google_lyrics_provider`의 8개는 모두 Kotlin 이름이다).
- yt-dlp가 쓰는 것은 모두 한 `QTemporaryDir` 안에 남는다: 그 시험 클래스 동안 `XDG_CACHE_HOME`(yt-dlp의 캐시, 기본은 `%USERPROFILE%\.cache\yt-dlp`)과 `TEMP`·`TMP`(한 파일짜리 `yt-dlp.exe`가 풀리는 곳)를 그 안으로 돌리고, 시험마다의 임시 폴더도 그 안에 만든다. 끝나면 원래 값으로 되돌린다.
- 더한 두 시험: 공백·한글·`&`가 든 출력 폴더, 그리고 `%`가 든 출력 폴더. yt-dlp는 `-o` 값을 폴더까지 템플릿으로 읽어서 `%(id)s`는 영상 ID로, `%%`는 `%`로 바꾸고(홀로 선 `%`는 남는다) 다른 폴더에 조용히 쓴다(yt-dlp 2026.08.19에서 관찰). 그래서 `ytdlp::escapeOutputTemplateDirectory`(모든 `%`를 겹친다)를 더했고, `downloadCommand`는 Kotlin 그대로 두며 호출하는 쪽(Q2d)이 겹친 폴더를 넘긴다. 시험은 겹친 폴더로 그 폴더 자체에 파일이 생기는지 본다.

### 웹뷰 시험 (`webview` 묶음)

`tests/webview/`의 세 실행 파일은 진짜 WebView2를 띄운다(Q3 Task 6). 구글에는 가지 않고, 시험 안의 고정 페이지 서버(`fixture_server.*`, `QTcpServer`, `127.0.0.1`에만 묶음; 셸의 `tools/browser-check/fixture.mjs` 자리)의 지어낸 페이지만 연다. ctest 레이블은 `webview`다(`ctest -L webview`로 이것만, `-LE webview`로 이것을 빼고). 보통 `ctest`에 들어 있다.

```
ctest --test-dir build/qt -L webview --output-on-failure
```

- 무엇을 띄우나: 화면에 보이는 것은 없다. 창은 한 번도 보이지 않는 최상위 창 안의 WebView2 컨트롤러이고, 시험마다 이 프로세스와 그 자손(WebView2 프로세스, 아래의 자식)의 보이는 최상위 창을 100ms마다 `EnumWindows`로 세어 0개인지 본다(100ms 사이에 떴다 사라진 창은 못 잡는다). 대신 `msedgewebview2.exe` 프로세스가 뜬다. 사용자 데이터 폴더는 시험마다 `QTemporaryDir`이고, 시험은 끝날 때 명령줄에 그 폴더가 든 `msedgewebview2.exe`가 다 끝났는지 기다려 본다(다른 프로세스는 보지도 끝내지도 않는다; `aBrowserProcessThatDiesIsReplaced`는 자기 창의 `BrowserProcessId`를, 그 명령줄에 자기 폴더가 있음을 같은 핸들로 확인한 뒤에만 끝낸다). 사용자가 띄운 xGetSongs(Tauri 판)·Edge와는 사용자 데이터 폴더가 달라 브라우저 프로세스를 나눠 쓰지 않는다.
- 건너뛰는 조건: WebView2 런타임이 없으면(`webview::runtimeVersion()`이 빈 값) 모든 시험이 `SKIP`(`WebView2 runtime must be installed`). 런타임이 없는 PC는 자식 프로세스로 흉내 낸다: 같은 실행 파일을 `WEBVIEW2_BROWSER_EXECUTABLE_FOLDER`=빈 폴더, `XGS_WEBVIEW_TEST_CHILD`=사용자 데이터 폴더로 다시 띄운다(`CREATE_NO_WINDOW`; Q0의 방법).
- 보내는 요청: 우리 코드가 여는 주소는 `127.0.0.1`뿐이다(`file://`·`ftp://`·`blob:`·`127.0.0.2`는 거절되는 것을 보는 데만 쓰고 열리지 않는다). WebView2가 스스로 하는 배경 통신(구성 요소 갱신, 안전 검사 등)은 우리 손 밖이다. 시험에서만 브라우저 인자 `--disable-background-networking --disable-component-update`로 줄인다(Q3 결정 14, 제품은 기본값). 그래서 "시험 중 바깥 통신 0"은 보장하지 못한다.
- `tst_hidden_web_view`(셸의 G5 점검 `browser_check.rs` 자리, Kotlin 짝 없음): 창은 첫 `load`에 만들어지고 보이지 않음, 숨은 창에서도 50ms 타이머가 500ms에 8번 이상, 다음 페이지에 같은 창, `close` 뒤 새 창에는 옛 쿠키 없음(같은 창의 다음 페이지에는 쿠키가 있음을 먼저 확인하고, 사용자 데이터 폴더의 파일에도 쿠키가 남지 않음), 다운로드 거절(거절에 닿은 횟수 1, 사용자의 `Downloads`에는 새 `xgs-check-download*`·`.crdownload`가 없음: 그 폴더는 보기만 한다; 거절을 지나간 다운로드는 사용자 데이터 폴더의 `refused-downloads`로 간다), 팝업 안 열림(WebView2가 클릭 없는 `window.open`을 먼저 막아서 `NewWindowRequested` 거절 줄 자체는 시험되지 않는다), 허용 밖 이동 거절(페이지가 `file:///`·`ftp://`·`blob:`으로 가려 해도 주소가 그대로; 앞의 둘은 브라우저도 막으므로 우리 규칙이 없으면 잡히는 것은 `blob:`이다), 허용 밖 `load`는 `url not allowed`, 멈춘 페이지의 스크립트는 4.5~8초 사이에 `script timed out`, 창을 만드는 콜백이 오지 않으면 `createLimit`(기본 30초, 시험은 1.5초와 시험용 `holdCreationsForTest`) 뒤 `webview2 unavailable (timeout)`이고 다음 `load`는 새 창, 브라우저 프로세스가 죽으면 창이 닫히고 다음 창이 됨, 없앨 때 기다리던 호출은 `closed`로 한 번, 런타임이 없으면 `load` 실패(`webview2 unavailable (0x80070002)`)·창·상자 없음.
- `tst_lyrics_card_parser`(Kotlin `LyricsCardParserTest` 11개, 같은 이름): Kotlin의 지어낸 페이지(`testPage`·`testCard`·`testParagraph`·`testLine`을 그대로 옮김)를 `setHtmlForTest`로 넣고 진짜 `lyrics_card.js`를 돌려 `parseCard`에 준다. 시험마다 스크립트의 답이 `tst_lyrics_card`가 손으로 쓴 답과 같은지도 본다. 더한 둘: `theScriptGivesWhatTheFakesAssume`(`google_fakes.h`의 `loadedCard`·`loadedWithoutCard`·`loadedBrokenCard`·`loadedSorry`가 쓰는 답과 대조 도구의 `scriptAnswer` 모형이 실제 답과 같음: 표시 문자, 탭·LF·NBSP·U+3000·U+2002·U+200B·U+00AD, 서로게이트 쌍 포함), `aLineWithScriptAndNestedMarkupGivesOnlyItsText`(줄 안의 `<script>`·`<style>`·주석은 빠지고, 겹친 태그의 글은 남고, 줄 안의 `<br>`은 답에서 줄바꿈, `parseCard`에서 공백 하나).
- `tst_lyrics_browser_chain`(서버 `BrowserChainTest`의 자리): 일꾼 스레드의 `GoogleLyricsProvider` → `BrowserChannel` → `LyricsBrowser`(GUI 스레드의 에이전트와 숨은 창) → 고정 페이지 서버의 `/search`(`FetcherOptions::searchBase`, 결정 12; `minInterval` 0, `settleTime` 300ms). 카드가 있는 곡은 지어낸 세 줄과 로그 `찾음 (줄 3, 문단 1)`, 카드 없는 곡은 가사 없음, `/sorry/`로 넘기는 페이지는 쉼을 시작하고 다음 조회는 요청이 없음, 멈춘 페이지는 `웹뷰를 쓸 수 없음 (script timed out)`·쉼 없음·다음 곡은 새 창, 조회 중 `LyricsBrowser`를 없애면 1초 안에 끝남(`closed`, 그 뒤는 `no-agent`)·이 폴더의 브라우저 프로세스가 남지 않음, 멈춤 요청 뒤 창은 `about:blank`, 쉬는 창은 쉬는 시간(시험은 3초: 에이전트는 명령이 온 때부터 재므로 1초로는 창을 만드는 첫 `load` 바로 뒤에 닫힐 수 있었다) 뒤 닫히고 다음 조회가 새 창을 만듦, 런타임이 없으면 가사 없음·쉼 없음·창 없음.

### 포장과 exe 리소스 (Q6)

- `package-exe.bat`(→ `package-exe.ps1`)이 vcvars64를 부른 cmd에서 `cmake --preset qt-release`와 `cmake --build build/qt --target xGetSongs`를 돌려 `build\qt\xGetSongs.exe`를 `dist\xGetSongs.exe`로 복사한다(`VCPKG_ROOT`가 없으면 `C:\dev\vcpkg`). `dist`의 exe가 Qt 판이 아니면(버전 정보의 설명 `xGetSongs (Qt)`로 구분) `dist\xGetSongs-tauri.exe`로 복사해 두고(이미 있으면 그대로), 바꿀 수 없으면(실행 중) 아무것도 바꾸지 않고 안내와 함께 코드 1로 멈춘다. 옛 스크립트는 `package-exe-tauri.ps1`. `-Destination`/`-Source`/`-SkipBuild`로 임시 폴더에서 복사 논리만 시험한다: `pwsh qt/tools/test-package.ps1`(`dist\`는 건드리지 않는다).
- `qt/app/app.rc.in` → `app.rc`: 아이콘(`icon.ico`는 Tauri 판의 것을 복사, 자원 이름 `IDI_ICON1`이라 Qt가 창 아이콘으로도 쓴다)과 `VERSIONINFO`(프로젝트 버전, `FileDescription` `xGetSongs (Qt)`, `ProductName` `xGetSongs`, `LegalCopyright`는 `LICENSE`의 줄). `xGetSongs` 대상에만 링크 옵션 `/DEPENDENTLOADFLAG:0x800`(DLL을 System32에서만 찾음; `dumpbin /loadconfig`의 `Dependent Load Flag`로 확인).
- `pwsh qt/tools/notices.ps1`(`-Check`는 바꾸지 않고 낡았으면 코드 1)이 `build/qt/vcpkg_installed/.../share/<포트>/copyright`에서 exe에 링크된 포트(qtbase, webview2, zlib, libpng, freetype, harfbuzz, pcre2, double-conversion, brotli, bzip2, md4c)의 전문을 `THIRD-PARTY-NOTICES.md`의 표시 주석 사이에 다시 쓰고, 정보 창의 목록 `qt/app/third_party_list.inc`도 같은 표에서 만든다. 고르는 기준(링크 줄)과 뺀 것(wil 등)은 스크립트 머리에 있다. qtbase의 `copyright`는 Qt가 품은 코드의 라이선스 모음이라 거기에 없는 고지는 빠졌을 수 있다.
- Q5 사용자 결정(2026-11-29)의 흔적: `tst_exit_record`의 Kotlin 이식 시험은 `JVM 종료 시작` 대신 `종료 시작`을 단언한다(Kotlin `ExitLoggerTest`의 같은 단언과 글자가 다른 곳; 이름은 같다). 멈춤 때 덤프를 쓰는 코드와 `xgetsongs-hang.dmp`는 없다. 이전 실행이 죽음·강제 종료로 끝났다는 판정(`RunRecord::previousRunEndedAbnormally`, `Diagnostics::previousRunEndedAbnormally`/`previousRunNotice`)은 이번 실행의 `last-run.txt`를 쓰기 전에 하고, 주 창이 뜬 뒤 `MainWindow::showNotice`가 화면의 오류 띠(`errorBanner`, 닫기 단추 있음)에 `지난 실행이 비정상적으로 끝났습니다. 로그 폴더: <폴더>` 한 줄을 보인다. 정상 종료·첫 실행·로그오프/종료 뒤에는 뜨지 않는다.

### 진단 시험 (`diag` 묶음)

`tst_file_logger`(Kotlin 짝 없음: Kotlin 판의 로그는 logback이 한다), `tst_log_directory`·`tst_startup_record`·`tst_run_record`(Kotlin `DiagnosticsTest`를 셋으로 나눈 이식), `tst_sidecar_logging`, `tst_run_marker`, `tst_exit_record`(`ExitLoggerTest`), `tst_hang_detector`, `tst_hang_watchdog`, `tst_job_log`는 임시 폴더(`QTemporaryDir`)에만 쓰고 창도 네트워크도 쓰지 않는다. 진짜 `%APPDATA%`는 건드리지 않는다. 시간이 걸린 시험은 주입한 시계로 돌려 기다리지 않는다(`tst_file_logger`의 넘기기·정리, `tst_hang_*`).

- JVM에만 있는 시험(스레드 덤프 글, 예외의 스택 글, 종료 훅 등록, 자바 시스템 속성, 응용 폴더 찾기)은 이식하지 않았다. 이름과 이유는 `last-kotlin-tauri` 태그의 `qt/tools/test-classes.json`의 `omitted`에 있고, `ThreadDumpTest`는 이식할 것이 없어 목록에 넣지 않았다(15개: Q5 작업 1 보고서). `HangWatchdogTest`의 스레드·덤프 시험은 Qt에서 모양이 달라(덤프 글 파일 대신 미니덤프 하나) 이름으로 옮기지 않고 `tst_diagnostics`가 본다(Q5 작업 2).
- `tst_file_logger`는 D2(줄 모양, 넘기기, 7일·50MB, 여러 스레드의 줄이 섞이지 않음)와 검토 초점 1(다른 프로그램이 쥔 파일, 읽기 전용 파일, 못 만드는 폴더)·5(자정과 5MB 경계에서 넘긴 파일 번호가 겹치지 않음)를 본다. 다른 프로그램이 쥐는 것은 시험이 연 Win32 핸들로 흉내 낸다.
- `tst_diagnostics`(Q5 작업 2, Kotlin 짝 없음, offscreen)는 앱에 건 진단을 본다: Qt 메시지가 경로를 가린 채 로그로, 시작·종료 기록과 `last-run.txt`, 로그오프 메시지, 못 쓰는 로그 폴더·파일에서도 뜸, 멈춘 GUI 스레드를 한 번 기록·덤프 없음(문턱을 400ms로 줄여 1.5초 멈춤), 모달 대화 상자는 멈춤이 아님, 감시를 멈추면 스레드가 끝남, 작업 폴더 정리(정션은 따라가지 않음). 죽는 것은 `crash_probe`(창 없는 콘솔 exe, `tests/support/crash_probe.cpp`)를 `QProcess`로 띄워 접근 위반과 `std::terminate`에서 `MDMP` 덤프와 로그 한 줄을 확인한다. `xGetSongs.exe`는 띄우지 않는다. `tst_engine_api`의 작업 로그 시험 넷은 `JobLogTest`의 경로 시험 자리다(`last-kotlin-tauri` 태그의 `qt/tools/test-classes.json`에서 `JobLogTest`의 실행 파일이 `tst_job_log`와 `tst_engine_api` 둘).

## 관문

Q1~Q7 단계의 관문은 아래 명령이 모두 통과하는 것이다. 먼저 우리 대상을 깨끗이 다시 빌드한다(아래 "깨끗한 빌드", 릴리스와 디버그 둘 다).

```
ctest --test-dir build/qt --output-on-failure
ctest --test-dir build/qt-debug --output-on-failure
pwsh qt/tools/forbidden-calls.ps1
pwsh qt/tools/notices.ps1 -Check
pwsh qt/tools/test-package.ps1
```

시험은 병렬(`ctest -j`)로 돌리면 `tst_remote_playlists`가 가끔 실패한 적이 있다(혼자 돌리면 통과). 관문은 한 번에 하나씩 돌린다.

- 옛 Kotlin 판과의 대조: 이 단계들은 Kotlin 판을 정답으로 두고 이식했고, 같은 이름의 시험(`test-names.ps1`, `test-classes.json`)과 JVM으로 같은 사례를 돌려 답을 줄마다 비교하는 대조 도구(`tools/differential`)로 확인했다. Kotlin 판을 지운 뒤에는 정답이 없어서 두 도구와 `qt/spike/`도 함께 지웠다. 모두 태그 `last-kotlin-tauri`에 있다. 이 문서의 앞쪽 절과 이식 코드의 주석에 남은 "Kotlin ..." 설명과 `differential` 이름(종류 `P`, `W` 등)은 동작을 정한 근거를 적은 것이고, 그 도구는 이제 없다.
- `forbidden-calls.ps1`: `qt/core`(`kt_text.*` 제외)에서 `QChar`/`QString`의 공백·글자·숫자·문장부호·대소문자·대소문자 접기·`trimmed`·`simplified`·`QRegularExpression`·`QLocale`·`localeAwareCompare` 호출(앞에 `kt::`가 붙은 것은 제외)을 찾고(Q1 목록), `qt/core` 전체(`kt_text.*`와 `qt/core/json` 포함)에서 Qt의 JSON 클래스(`QJsonDocument`·`QJsonObject`·`QJsonValue`·`QJsonArray`), `toDouble(`·`toInt(`·`toLongLong(`과 그 형제(`toUInt(`·`toLong(`·`toULong(`·`toULongLong(`·`toShort(`·`toUShort(`·`toFloat(`), `setNum(`, 실수 형식(`'e'`·`'f'`·`'g'`)을 준 `QString::number(`, 정규화 `normalized(`, 경로 정리(`cleanPath`·`absoluteFilePath`·`absolutePath`·`canonicalPath`·`canonicalFilePath`)를 찾는다(Q2a 목록; 예외는 `kt::nfkc`를 구현하는 `kt_text.cpp`의 `normalized(` 하나). 형식 인자 없이 실수를 넘긴 `QString::number(`는 정수와 구별할 수 없어 리뷰에서 본다. 그리고 `qt/`(`qt/spike` 제외)의 모든 텍스트 파일(확장자와 상관없이, NUL 바이트가 든 파일은 이진으로 보고 건너뛰며 알린다)에서 JDK 내부 클래스·메서드 이름(스크립트의 `$internals`에 있다. 이 README에는 적지 않는다. 적으면 스크립트가 걸린다)을 찾는다. 하나라도 있으면 종료 코드 1이다. 이 프로젝트는 MIT 라이선스라서 OpenJDK에서 나온 코드를 넣지 않는다.
- 깨끗한 빌드: `build/qt/vcpkg_installed`·`build/qt-debug/vcpkg_installed`(Qt)를 지우지 말고 우리 쪽만 지운다: `cmake --build build/qt --target clean`, `cmake --build build/qt-debug --target clean`, 그다음 위의 빌드 명령.

## 켠 qtbase 기능

`default-features: false`에 `gui`, `widgets`, `network`, `thread`, `concurrent`, `testlib`, `freetype`, `harfbuzz`, `png`, `doubleconversion`, `pcre2`. 기능 이름은 모두 `C:\dev\vcpkg\ports\qtbase\vcpkg.json`에 그대로 있었다. 그 밖의 의존성은 `webview2`.
`openssl`, `sql*`, `dbus`, `opengl`, `icu`는 켜지 않았다(TLS는 Schannel). 스파이크의 목록에 `concurrent`와 `testlib`를 더해 Qt를 한 번만 다시 빌드한다.

## 이번 재빌드에 걸린 시간

약 26분 (구성 1555초; 17:16~17:42). 스파이크 때(약 89분)와 달리 의존성은 바이너리 캐시에서 왔고 qtbase만 새로 빌드됐다.

## 앱 (`qt/app`)

`xGetSongs.exe`(Qt 판)는 위 "공통 명령"의 빌드에 함께 들어 있고 `build/qt/xGetSongs.exe`(디버그는 `build/qt-debug/xGetSongs.exe`)에 생긴다. 이것만 빌드하려면 `cmake --build build/qt --target xGetSongs`. Qt와 CRT가 정적으로 들어간 exe 하나다(2026-11-27 릴리스 약 22MB; 포장은 Q6).

점검할 때는 `XGS_CHECK_INSTANCE_ID`(단일 인스턴스 식별자)와 가짜 `APPDATA`·`LOCALAPPDATA`를 주고 띄운다. 그래야 사용자의 실행 중인 앱과 설정을 건드리지 않는다.

- 읽고 쓰는 것: 설정 `%APPDATA%\xGetSongs\settings.json`(Tauri 판과 같은 파일·형식, 모르는 키는 남긴다), 플레이리스트 `%APPDATA%\xGetSongs\playlists.json`, 앱이 설치한 yt-dlp `%APPDATA%\xGetSongs\bin`(Tauri 판이 받아 둔 것을 그대로 찾는다; 그다음 `PATH`), 내려받는 동안의 작업 폴더 `%APPDATA%\xGetSongs\work`(출력 폴더가 다른 드라이브면 그 출력 폴더 안의 `job-…`), 구글 가사용 WebView2 사용자 데이터 `%LOCALAPPDATA%\xGetSongs\qt-webview2`(Tauri 판과 따로). `APPDATA`가 없으면 `%USERPROFILE%\.xgetsongs`, `LOCALAPPDATA`가 없으면 그 앱 데이터 폴더. 값은 시작할 때 환경 변수에서 한 번 읽으므로 점검은 둘을 임시 폴더로 돌려 띄운다. 로그는 `%APPDATA%\xGetSongs\logs\xgetsongs.log`(만들 수 없으면 `<임시 폴더>\xgetsongs-logs`; 넘긴 파일 `xgetsongs.<날짜>.<N>.log`, 7일·50MB), 같은 폴더에 `last-run.txt`(지난 실행이 제대로 끝났는지), 죽을 때의 미니덤프 `xgetsongs-crash.dmp`(다음에 죽을 때 덮어쓰고, PC 밖으로 보내지 않는다; 로그 넘기기·정리 대상이 아니다. GUI 스레드가 5초 넘게 멈춰도 덤프는 없고 로그 줄 `화면 스레드가 N초 동안 응답하지 않음`만 남는다: 사용자 결정 2026-11-29). Qt 메시지(경로를 가린 것)와 작업 로그(`xgs.jobs`)가 이 파일로 간다(Q5, `app/diagnostics.*`, `app/crash_dump.*`). 시작할 때 지난 실행이 남긴 `work`의 내용을 지운다(링크·정션은 따라가지 않는다).
- 단일 인스턴스: `tauri-plugin-single-instance`의 Windows 이름 규칙(`com.xgetsongs.shell-sim` 뮤텍스, `-sic`/`-siw` 메시지 창, `WM_COPYDATA` 1542)을 그대로 써서 Tauri 판과 Qt 판이 서로를 알아본다. 두 번째 실행은 첫 창을 앞으로 가져오고 끝난다.
- 네트워크는 사용자가 누를 때만: 조회·내려받기(yt-dlp), yt-dlp 설치(GitHub), 가사(LRCLIB, 구글), 플레이리스트 `초기화`(www.gtcsoft.kr).
- WebView2 런타임이 없으면 구글 가사만 빠지고(Qt 메시지 한 줄) 나머지는 그대로다. 창을 닫으면 숨은 WebView2 창과 상관없이 앱이 끝나고, 엔진은 이벤트 루프가 끝난 뒤 정해진 순서로 내려간다(구글 가사 채널을 먼저 닫아 숨은 창에서 기다리던 조회가 곧 끝나고, 그다음 작업을 취소하고 기다린다: 작업 폴더 지우기를 다시 해 보느라 1.5초쯤 걸릴 수 있다).
- 시험: `tests/app/`의 `tst_main_window`, `tst_playlists_dialog`, `tst_single_instance`는 `offscreen` 플랫폼에서만 돈다(실행 파일이 직접 정한다; 정적 Qt에 그 플러그인을 링크한다). 가짜 엔진(`tests/ui/fake_app_api.h`)과 `QTemporaryDir`의 파일, 네트워크 없는 가짜 원격 목록, 지어낸 단일 인스턴스 id를 쓴다. TS·Kotlin 짝이 없어 `test-classes.json`에는 넣지 않는다.

## 구성

- `core/`: 정적 라이브러리 `xgscore`(Qt Core·Qt Network와 Win32, 네임스페이스 `xgs`)
  - `core/text/`: `xgs::kt`, Kotlin/JVM 21의 문자·문자열 의미(공백, 글자, 대소문자, trim, 대소문자 무시 비교, 코드 포인트 글자 판정, NFKC, `toDoubleOrNull`, 정규식 `\s`의 ASCII 공백). 이식 코드는 `QChar`/`QString`의 공백·대소문자 함수 대신 이것을 쓴다. Kotlin의 `ignoreCase`는 `kt::CaseMode`(`Sensitive`/`Ignore`)이고 인자 순서는 Kotlin과 같다: `(…, from = 0, mode = CaseMode::Sensitive)`
  - `core/log/`: `xgs::redaction`(`LogRedaction.kt`의 이식. 로그 파일은 `core/diag/`)
  - `core/diag/`: `xgs::diag`, 로그 파일과 진단의 로직(Q5 작업 1, Qt Core와 Win32만, 환경 변수는 읽지 않는다). `FileLogger`(`xgetsongs.log`에 `yyyy-MM-dd HH:mm:ss.SSS LEVEL [스레드] 이름 - 내용`+CRLF를 줄마다 바로 쓰고, 5MB가 차거나 날이 바뀌면 `xgetsongs.<날짜>.<N>.log`로 넘기고(있는 파일은 덮지 않는다, N은 그날의 가장 큰 번호+1), 넘긴 파일은 7일·합계 50MB까지 두고(오래된 것부터 지움), 열 수 없거나 넘길 수 없거나 지울 수 없어도 던지지 않고 로그를 이어 가거나 조용히 멈춘다; 어느 스레드에서나 쓸 수 있다), `chooseLogDirectory`·`logDirectoryCandidates`(`<앱 데이터>\logs`, 그다음 `<임시 폴더>\xgetsongs-logs`), `RunMarkerFile`·`judgePreviousRun`·`describePreviousRun`·`SystemProcesses`(`last-run.txt`), `ExitRecord`(종료 기록의 문구; Kotlin의 `JVM 종료 시작` 대신 `종료 시작`: 사용자 결정 2026-11-29), `HangDetector`와 `HangWatchdog`(감시 스레드 없는 한 번의 확인), `startupRecord`(Java·힙 줄 대신 `Qt:`·`OS:`·`프로세서 N개`), `JobLog`(작업 로그의 문구와 가리기), `RunRecord`(`Diagnostics.start`에서 JVM 부분을 뺀 것: 시작 기록, 이전 실행 판정, 이번 실행 기록, 종료 기록). 로그 한 줄을 받는 쪽은 `LogSink`(수준, 로거 이름, 글)이다
  - `core/json/`: `xgs::json`, kotlinx.serialization의 기본 `Json.parseToJsonElement`가 받아들이는 것을 똑같이 받아들이는 읽기 전용 파서(따옴표 없는 `NaN` 같은 리터럴, 중복 키는 뒤 값이 앞 자리에, 배열 항목 뒤의 `]`+값은 쉼표처럼). 동작은 대조 도구로 관찰한 Kotlin의 답으로만 정했다(`json.h` 머리 주석). 배열이 1000개를 넘게 열리면 오류다(Kotlin은 그 사이 어딘가에서 JVM 상태에 따라 스택이 넘친다). 읽기·복사·소멸·덤프 모두 재귀가 없다. `ParseOptions::typed`(클래스 모양 `ClassShape`)를 주면 `Json { ignoreUnknownKeys = true }.decodeFromString`이 `@Serializable` 클래스를 읽듯이 읽는다(종류 `P`로 관찰: 문자열 속성은 문자열이나 `null`만, 멤버 사이 쉼표가 빠져도 받고, 모르는 키의 값은 문자열과 괄호 짝만 보고 건너뛴다; `json.h`의 `ParseOptions` 주석)
  - `core/outcome.h`: `xgs::Outcome<T>`, 예외 대신 돌려주는 결과(성공 값 / 사용자에게 보일 실패 문구 / 취소)
  - `core/paths/`: `xgs::paths`, Kotlin `java.nio.file.Path`(Windows)처럼 구는 경로 문자열(`Path.of`, `resolve`, `fileName`, `nameWithoutExtension`, `resolveSibling`). 동작은 대조 도구로 관찰한 답으로만 정했다(`paths.h` 머리 주석, 종류 `W`). 이식 코드는 경로 문자열을 이것으로만 만든다
  - `core/fs/`: `xgs::fs`, Win32로 하는 파일 이동·쓰기·지우기·폴더 만들기. 248 단위 이상인 경로는 `\\?\` 꼴로 넘겨 긴 경로도 된다. 실패 문구는 Windows의 문구이고, 옮기기 실패에는 Win32 오류 코드도 붙는다. `moveFile`은 다른 프로그램이 파일을 잠깐 쥐어 생긴 실패(공유 위반·접근 거부·잠금 위반)를 짧게 쉬며 10번까지 다시 해 본다(쉬는 시간 합 1.52초; Kotlin은 다시 하지 않는다, `file_ops.h`)
  - `core/process/`: `xgs::process`, 외부 프로그램 실행. `SystemProcessRunner`는 `CreateProcessW`로 자식을 새 Job Object 안에서 낳고(멈춤과 정상 종료 뒤에 프로세스 트리 전체를 죽인다), 자식이 물려받는 핸들은 파이프 끝 셋뿐이다(`PROC_THREAD_ATTRIBUTE_HANDLE_LIST`). 셸을 거치지 않고 `.cmd`·`.bat`과 NUL(U+0000)이 든 명령은 실행하지 않는다. 멈춘 뒤 2초가 지나도 읽기가 끝나지 않으면 그 파이프의 읽기를 `CancelIoEx`로 끊는다. 대기가 실패하면(멈춤 요청 없이) 트리를 죽이고 취소가 아닌 `RunStatus::Failed`를 돌려준다. 명령줄은 `windowsCommandLine`(Microsoft 문서의 C 런타임 인자 나누기 규칙), 출력은 `LineSplitter`(`\n`·`\r`·`\r\n`, UTF-8을 Kotlin의 `bufferedReader(UTF_8)`처럼 푼다: 대조 `W ln`)가 줄로 나눈다
  - `core/ytdlp/ytdlp_resolver.*`: `YtDlpResolver`(yt-dlp로 재생목록·영상을 순위 붙은 항목으로 풀고, 영상 하나의 메타데이터를 가져온다. 대조 `P`)
  - `core/job/item_downloader.*`: `ItemDownloader`(곡 하나: 이름 정하기 `prepare`와 yt-dlp 실행·진행률 솎아내기·가사·태그 `download`; 멈춤은 예외 대신 결과 `DownloadCancelled`)
  - `core/job/download_service.h`·`job_events.*`·`default_download_service.*`: 내려받기 작업(`DownloadRequest`, `JobHandle`, `DefaultDownloadService`). 코루틴 대신 `std::jthread`: 작업마다 스레드 하나가 `<tempRoot>\job-…` 폴더를 만들고 일꾼 `min(max(동시 수, 1), 곡 수)`개를 띄우며, 일꾼은 곡을 목록 순서대로 가져간다. 이벤트는 잠금+조건 변수 큐(`nextEvent`는 막고 `tryNextEvent`는 안 막는다, `JobDone` 뒤 닫힘). 사용자의 멈춤은 `start`에 준 `std::stop_source`(또는 `cancel`), 치명적 실패는 안쪽 멈춤 소스로 다른 일꾼을 끊는다. 끝 상태는 치명적 실패 > 사용자 멈춤 > 완료. 재시도 대기(기본 2초·4초)는 멈춤에 곧 깨고, 작업 폴더 지우기는 약 1.5초 동안 다시 해 본다. 핸들을 없애면 취소하고 모든 스레드를 기다린다
  - `core/tags/m4a_tagger.*`: `M4aTagger`(ffmpeg 한 번으로 m4a의 태그와 표지를 다시 쓴다; 실패·취소면 원본 그대로, 임시 파일은 늘 지운다)
  - `core/output/`: `xgs::output`, 끝난 파일을 사용자 폴더에 넣는 `LocalFolderSink`(파일 이름 판정 `isAcceptedFileName`: 대조 `W fn`)
  - `core/tools/`: `xgs::tools`, 도구 찾기(`ToolLocator`)와 도구 상태·yt-dlp 설치·업데이트(`ToolManager`; 내려받기는 주입된 `Fetch`가 하고 이 코드는 네트워크 요청을 보내지 않는다. 대조 `W st`·`W up`)
  - `core/net/`: `xgs::net`, 막는(blocking) HTTP GET `HttpClient`와 Qt Network로 한 `QtHttpClient`(전용 스레드 하나의 `QNetworkAccessManager`, 프록시 없음, `https`→`http`만 빼고 리다이렉트를 따름, 전체·무소식 시간 제한, 본문 한도, `std::stop_token` 멈춤). 주소는 쓴 그대로 가되 QUrl이 퍼센트 인코딩된 예약되지 않은 글자(`%7E`→`~`)를 풀고 16진 숫자를 대문자로 쓰며 경로의 점 조각(`/a/../q`→`/q`)을 지운다(`http_client.h`). 호출자 헤더 밖에 `Host`·`Connection`·`Accept-Encoding: gzip, deflate`와 고정 `Accept-Language: en`(시스템 로캘 대신)을 보낸다(`qt_http_client.h`; Kotlin은 뒤의 둘을 보내지 않는다). gzip 본문은 푼 크기로 한도를 재고, Qt의 압축 해제 안전 검사(`decompressedSafetyCheckThreshold`, 기본 10 MiB)에 걸린 본문은 Qt의 문구로 `Failed`다(Qt가 그 응답을 끝내지 않아 클라이언트가 끝낸다). 리다이렉트는 50번까지 따르고 넘으면 `Failed`(JDK 문서의 기본 한도는 5), 서버가 보낸 407은 Qt가 프록시 오류로 알려 `Failed`(Kotlin은 407 응답일 것으로 봄). 이 차이들은 Q2c 보고서의 "Kotlin과 다르게 한 것" 23·24·26번. TLS는 정적 Schannel 플러그인(`Qt6::Network`를 링크하면 들어온다)
- `ui/`: 정적 라이브러리 `xgsui`(위젯 없는 화면 로직, 설정·플레이리스트 파일, 엔진 다리 `EngineApi`, 원격 플레이리스트)
- `app/`: 정적 라이브러리 `xgsapp`(창 `MainWindow`, 플레이리스트 대화상자, 정보 창, 단일 인스턴스, 진짜 부품을 모으는 `AppServices`)와 실행 파일 `xGetSongs`(위 "앱")
- `webview/`: 정적 라이브러리 `xgswebview`(네임스페이스 `xgs::webview`). WebView2와 Qt Gui는 여기에만 있다(`xgscore`는 Qt Core·Qt Network·Win32). `runtime.*`(런타임 버전, 없으면 빈 값, 상자 없음), `hidden_web_view.*`(`HiddenWebView`: 구글 가사 조회의 숨은 창, 셸 `browser_window.rs`의 규칙과 Q3 결정 10의 두 가지(권한 거절, 프로세스가 죽으면 닫고 실패); 머리 주석에 규칙과 실패 문구), `lyrics_browser.*`(`LyricsBrowser`: 창·`BrowserAgent`·채널의 에이전트 끝을 GUI 스레드에 묶는다. 만들면 채널에 붙고 없애면 뗀다). WebView2 호출은 모두 창을 만든 스레드(STA인 GUI 스레드)에서 한다
- `tests/webview/`: 위 "웹뷰 시험"의 세 실행 파일, 고정 페이지 서버 `fixture_server.*`, 함께 쓰는 `webview_test_support.h`(보이는 창 감시, 이 폴더의 브라우저 프로세스 찾기, 런타임 없는 자식)
- `tests/support/`: 시험이 함께 쓰는 가짜(`xgstestsupport`). `fake_http_server.*`는 Winsock으로 127.0.0.1에만 묶는 HTTP/1.1 서버(연결마다 스레드, `Connection: close`)
- `tests/helpers/`: `xgs-test-child`(`tst_system_process_runner`가 띄우는 자식, Qt 없이 Win32와 C++만; 시험은 컴파일 정의 `XGS_TEST_CHILD`로 찾는다. 모드는 `test_child.cpp` 머리 주석에 있다: 손자를 띄우고 곧 끝나는 `spawnexit`, 자기 PID와 stdout 핸들 값을 알리는 `sleepshow`, 도구 흉내 `fakeytdlp`·`fakeytdlpspawn`·`fakeffmpeg` 포함), `own_processes.h`(명령줄로 시험이 띄운 프로세스를 찾는다, 읽기만 함)와 `argument_lists.h`(그 시험과 `xgs-diff arglists`가 함께 쓰는 무작위 인자 목록)
- `tests/`: Qt Test. `xgs_add_test(<이름> <소스…>)`로 실행 파일 하나를 만들고 ctest에 등록한다. ctest로 돌면 Qt Test 출력이 콘솔과 함께 빌드 폴더의 `qttest/<이름>.txt`에도 남는다(실패한 실행의 출력을 나중에 읽을 수 있다)
- `tests/integration/`: 실제 도구 통합 테스트 둘과 `ffprobe.*`(Kotlin `Ffprobe.kt`), `integration_support.h`(켜는 조건, 도구 폴더, `withTimeout` 대신 쓰는 `Deadline`)

## 옛 Kotlin 판

옛 Kotlin·Rust·Tauri 판은 저장소에서 지웠고 태그 `last-kotlin-tauri`에 그대로 있다(`git show last-kotlin-tauri:<경로>`나 그 태그를 체크아웃). 이식 코드의 동작은 그 판과 대조 도구로 확인한 것이며, 아래 두 문단은 그 가운데 사용자 결정이 남은 부분이다.

**끝 시그마 계약**: `kt::lowercase`는 Kotlin과 같다. 단 대문자 시그마(`Σ`)가 `σ`가 될지 `ς`가 될지는 유니코드의 `Final_Sigma` 규칙(Unicode Standard 3.13, SpecialCasing.txt)을 근사한다. 앞뒤 글자가 Cased인지는 Qt의 대문자·소문자·제목 글자 범주로 정하고, 무시하는 문장부호(case-ignorable)는 `kt_text.cpp`에 적은 목록으로 정하므로 규칙 전체를 구현한 것은 아니다(Kotlin/JVM은 단어 경계로 정해 일부 문맥에서 다르다). Q1의 이식 코드에서 `lowercase()`의 결과는 정해진 ASCII·한글·CJK 집합(잡음 토큰, 가사 표지, 구간 접두어, 호스트 이름, 장치 이름)과 비교될 뿐이라 이 차이는 어떤 출력에도 드러나지 않는다(다음 단계의 `engine`은 사용자 글을 소문자로 바꿔 서로 비교하므로 그 전에 정해야 한다).

가사 매칭(`core/lyrics/lyrics_matcher.*`)은 사용자 결정(2026-11-15)으로 Kotlin과 일부러 다르다: 정규화가 소문자로 바꾼 뒤 `ς`(U+03C2)를 `σ`(U+03C3)로 쓰므로 두 꼴이 같은 글자다(Kotlin은 다르게 본다). 그래서 위 근사는 매칭 결과에 드러나지 않고, 이 동작은 C++ 전용 테스트 `sigmaFormsAreTheSameLetterInMatching`이 정한다.

### `core/text/kt_tables.inc`

JVM 21에 물어 만든 표다(손으로 고치지 않는다). 만들던 스크립트 `gen-tables.ps1`은 Kotlin 판의 오라클(JVM)이 있어야 돌아서 Kotlin 판과 함께 지웠고, 태그 `last-kotlin-tauri`의 `qt/tools/differential/`에 있다. 내용은 JVM 21이 구현한 유니코드 판의 문자 데이터(Unicode Character Database)이고, JVM의 공개 API에 물어 얻는다. Qt 6.11.3의 유니코드 데이터와 JVM 21.0.9가 다른 단위 **48개**(isWhitespace 0, isLetter 16, isLetterOrDigit 16, uppercaseChar 35, lowercaseChar 9)는 JVM의 답을 표로 둔다. 그 밖에 유니코드 SpecialCasing 자료(JVM의 공개 API로 얻은 것)의 특수 대문자 102개(`ß`→`SS` 등)와 특수 소문자 1개(`İ`→`i̇`), BMP 밖 대소문자 대응 520개가 들어 있다. BMP 밖에서 `Character.isLetterOrDigit(int)`가 Qt의 범주(L*, Nd)와 다른 코드 포인트 **9,642개**(42개 범위, 종류 `B`의 예외; 대부분 Qt의 유니코드 17.0에만 있는 글자)는 JVM의 답을 범위로 둔다. 일반 범주 Mn이 Qt와 다른 코드 포인트 **76개**(22개 범위; U+1171E는 JVM에서 Mn이고 Qt에서 Mc, 나머지는 Qt에만 있는 부호)도 JVM의 답을 범위로 둔다(`kNonSpacingMarkRanges`, 종류 `B`가 확인). NFKC(`Z`)의 예외는 **0개**다: `kt::nfkc`는 `QString::normalized`에 JVM 21의 유니코드 판(15.0, `QChar::Unicode_15_0`)을 주며, 그러면 15.0 뒤에 생긴 코드 포인트를 JVM이 미할당 코드 포인트를 다루듯 그대로 둔다(판을 주지 않으면 `Z` 40개, `H` 1만 건 중 1,396건이 다르다). `kt_text.cpp`는 이분 탐색하는 표마다 정렬돼 있는지 컴파일할 때 확인한다(`static_assert`). Qt가 바뀌면 `tst_kt_text`가 이 표와 Qt의 유니코드 데이터가 어긋나는지 본다(표를 다시 만들려면 위 태그의 스크립트와 JVM 21이 필요하다). 이 자료의 고지는 저장소 루트의 `THIRD-PARTY-NOTICES.md`에 있다.
