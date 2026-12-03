# Qt 전환 Q6(포장) 보고서

- 계획서: `docs/superpowers/plans/2026-12-03-qt-packaging.md`
- 기간: 2026-12-03
- 커밋: e3f2330(계획서), 564fe96(포장과 리소스), 1aa8722(Q5 사용자 결정), 이 보고서의 커밋. 1aa8722까지는 사용자의 지시로 확인이 끝나기 전에 push했다.
- 실행 방식: "가볍게"(2026-11-25). 구현 작업 1개, 리뷰 없음, 전체 최종 리뷰 없음.

## 판정: 통과 (창의 모양과 아이콘은 사람이 본 적 없음)

## 관문

| | 기준 | 결과 |
|---|---|---|
| P1 | `package-exe.bat` 한 번으로 `dist\xGetSongs.exe`, 옛 exe는 `dist\xGetSongs-tauri.exe` | 통과. Qt 판 22,853,120바이트(21.8MB), 옛 판 90,383,790바이트가 그대로 남음 |
| P2 | 버전 정보와 아이콘 | 버전 정보 통과(`xGetSongs (Qt)`, 0.1.0). 아이콘은 리소스에 들어갔다는 구현자 보고뿐, 눈으로 보지 않음 |
| P3 | 기본 DLL만, `dbghelp.dll`은 System32에서 | 통과. `dumpbin /dependents` 38개 모두 Windows의 것, `0800 Dependent Load Flag` |
| P4 | 복사한 exe를 가짜 `APPDATA`로 띄웠다 닫기 | 통과. 아래 |
| P5 | 두 빌드 전체 `ctest` | 통과. 2026-12-03 controller 실행: 릴리스·디버그 모두 73/73, `test-names.ps1`·`forbidden-calls.ps1`·`notices.ps1 -Check`(11개 라이브러리)·`test-package.ps1` 통과 |
| P6 | 고지 | 통과(스크립트 기준). 아래 "확인하지 못한 것" 참조 |

## exe를 띄워 본 것 (2026-12-03, 사용자에게 알린 뒤 2회)

`dist\xGetSongs.exe`를 임시 폴더로 복사해 가짜 `APPDATA`·`LOCALAPPDATA`와 점검용 식별자로 띄웠다. 사용자의 xGetSongs는 떠 있지 않았다.

1. 1.8초에 창. 3초 뒤 그 프로세스를 번호로 강제 종료. `last-run.txt`는 `state=running`으로 남음.
2. 1.2초에 창. 로그에 `이전 실행(PID …)이 정상 종료 기록 없이 끝났음` WARN. 화면의 글자 요소에 `지난 실행이 비정상적으로 끝났습니다. 로그 폴더: …`가 있고 화면 밖이 아님(UI 자동화로 읽음). 닫기 요청 뒤 0.18초에 종료 코드 0, 로그에 `종료 시작: 사용자가 창을 닫음`, `last-run.txt`는 `state=exited`, `reason=user`. 남은 프로세스 없음. 덤프 파일 없음.

## 만든 것

- `package-exe.ps1`(새로 씀): vcvars64 → `cmake --preset qt-release` → 빌드 → `dist`로 복사. 있던 exe가 Qt 판이 아니면 `xGetSongs-tauri.exe`로 복사해 두고, 덮어쓸 수 없으면 말과 함께 실패. 옛 스크립트는 `package-exe-tauri.ps1`.
- `qt/app/app.rc`·`icon.ico`, `/DEPENDENTLOADFLAG:0x800`.
- `qt/tools/notices.ps1`: vcpkg의 `copyright` 파일에서 `THIRD-PARTY-NOTICES.md`의 한 구역을 다시 씀(11개 라이브러리, 파일 약 355KB). `qt/tools/test-package.ps1`: 포장 스크립트의 복사·백업·잠긴 파일 시험(임시 폴더).
- Q5 결정: `종료 시작`, 멈춤 덤프 제거(멈춤 줄은 `화면 스레드가 N초 동안 응답하지 않음`), 비정상 종료 뒤 다음 실행의 알림 한 줄.
- 루트 `README.md`에 "Qt 판 (옮기는 중)" 절.

## 확인하지 못한 것

- 창의 모양, 아이콘, 알림 줄의 생김새(빨간 오류 띠를 쓴다). 화면을 눈으로 본 적이 없다.
- 사용자가 `dist\xGetSongs.exe`를 띄워 둔 채 포장할 때의 멈춤(임시 폴더의 가짜 파일로만 시험).
- 실제로 죽었을 때(강제 종료가 아닌 크래시)의 알림과 덤프. 강제 종료만 해 봤다.
- 고지의 완전함: Qt가 소스 안에 품은 라이브러리 가운데 qtbase의 `copyright` 파일에 없는 것이 있을 수 있다.
- 구현자의 릴리스 `ctest`에서 `tst_lyrics_browser_chain::anIdleWindowIsClosedAndTheNextLookupMakesANewOne`이 한 번 실패했다가 다시 돌리니 통과했다(WebView2 시간, 이번에 고치지 않은 코드). controller 실행에서는 통과. 원인은 모른다.
- 변이 확인, 리뷰, 전체 최종 리뷰.
- S5(Q4)의 사용자 확인: 한글 입력, 실제 조회·다운로드, `초기화`.

## 실행 중 내린 판단

| 판단 | 틀렸을 때의 비용 |
|---|---|
| 알림은 기존 오류 띠에 보인다(닫기 단추 있음, 다음 오류가 덮어씀) | 오류처럼 보인다. 자리와 색은 바꾸기 쉽다 |
| `icuuc.dll`(Windows 10 1903 이상에 든 ICU)에 기대는 것을 그대로 둠 | 1903보다 오래된 Windows 10에서는 뜨지 않는다. Q4부터 있던 의존이다 |
| `종료 시작`으로 바뀐 단언은 `qt/README.md`에 적음(`test-classes.json`에는 그런 칸이 없다) | 없음 |
| qtbase의 `copyright` 전문(261KB)을 그대로 실음 | 파일이 크다 |

## 사용자가 정할 것

1. 비정상 종료 알림을 빨간 오류 띠로 보이는 것을 그대로 둘지.
2. 지원 범위를 "Windows 10 1903 이상"으로 적을지(설계서는 "Windows 10 이상").
3. Q4·Q5에서 남은 것: 화면 문구의 "서버", `정보` 버튼 자리, 실제 구글 확인 1회, `VSLANG=1033` 프리셋.

## Q7 전에

설계서대로 Q7(옛 코드 정리)은 사용자가 `dist\xGetSongs.exe`(Qt 판)를 직접 써 보고 지워도 된다고 말한 뒤에 시작한다. 옛 판은 `dist\xGetSongs-tauri.exe`로 돌아갈 수 있다.
