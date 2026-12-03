# Qt 전환 Q6(포장) 계획서

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development. "가볍게"(2026-11-25): 구현 작업 1개(리뷰 없음)와 controller 확인 1개.

**Goal:** `package-exe.bat`이 Qt 판을 `dist\xGetSongs.exe` 한 파일로 내고, 그 파일이 아이콘·버전 정보·고지를 갖추며, Q5의 사용자 결정 셋을 반영한다.

**Architecture:** 포장은 CMake 릴리스 빌드(`qt-release`)의 결과를 복사하는 것뿐이다(정적 exe, 붙여 풀기 없음). 리소스(`.rc`)와 링커 옵션은 `qt/app/CMakeLists.txt`에 둔다.

**Spec:** `docs/superpowers/specs/2026-11-15-qt-rewrite-and-playlists-design.md` §3·§4(Q6 줄)·§6, 분석 문서의 Q6 관문, `docs/superpowers/specs/2026-11-28-qt-diagnostics-report.md`의 "사용자 결정"과 "Q6으로 넘길 것".

## Global Constraints

- 다운로드 없음, 네트워크 없음. 고지 전문은 `build/qt/vcpkg_installed/x64-windows-static/share/<port>/copyright`에서만 가져온다.
- `dist\xGetSongs.exe`가 이미 있고 Qt 판이 아니면(버전 정보의 설명으로 구분) 덮어쓰기 전에 `dist\xGetSongs-tauri.exe`로 **복사**해 둔다(이미 있으면 그대로 둔다). 덮어쓸 수 없으면(실행 중) 무엇을 하라는 말과 함께 실패한다. 프로세스를 끝내지 않는다.
- 지금의 `package-exe.ps1`(Tauri 판)은 `package-exe-tauri.ps1`로 이름만 바꿔 둔다(Q7에서 지운다). 옛 코드(`shell/` 등)는 읽기만 한다. 아이콘은 `shell/src-tauri/icons/icon.ico`를 `qt/app/`로 복사한다.
- 구현자는 `xGetSongs.exe`를 띄우지 않고 `package-exe.bat`도 돌리지 않는다(controller가 돌린다). 시험은 창을 띄우지 않는다.
- 두 빌드 경고 0, 전체 `ctest`(`-E tst_real_lrclib`), `test-names.ps1`, `forbidden-calls.ps1` 통과. JDK·kotlinx 소스를 보지 않는다. Gradle을 돌리지 않는다.

## 관문

| | 기준 |
|---|---|
| P1 | `package-exe.bat` 한 번으로 `dist\xGetSongs.exe`가 나오고, 옛 exe는 `dist\xGetSongs-tauri.exe`로 남는다 |
| P2 | exe의 버전 정보(제품 이름 xGetSongs, 버전 0.1.0, 설명에 Qt 판임이 드러남)와 아이콘이 있다 |
| P3 | `dumpbin /dependents`에 Windows에 기본으로 있는 DLL만 나온다. `dbghelp.dll`은 `System32`에서만 불러온다(`/DEPENDENTLOADFLAG:0x800`) |
| P4 | `dist` exe를 다른 폴더로 복사해 가짜 `APPDATA`로 1회 띄웠다 닫는다: 창이 뜨고, 로그에 `종료 시작`, 남는 프로세스 없음. 사용자에게 먼저 알린다 |
| P5 | 두 빌드 전체 `ctest` 통과 |
| P6 | 정보 창과 `THIRD-PARTY-NOTICES.md`에 exe에 들어간 라이브러리의 고지가 빠짐없이 있다 |

## Review Focus

1. 사용자가 `dist\xGetSongs.exe`를 띄워 둔 채 포장하면 알아들을 수 있는 말로 멈추는가(옛 exe를 잃지 않는가).
2. 비정상 종료 알림이 정상 종료·첫 실행·로그오프 뒤에는 뜨지 않는가.
3. 알림이 이전 실행의 기록을 이번 실행의 기록으로 덮어쓰기 **전에** 판정한 값을 쓰는가.

---

### Task 1: 포장, 리소스, Q5 결정 반영

**Files:** Modify `package-exe.ps1`(새로 씀), `qt/app/CMakeLists.txt`, `qt/core/diag/exit_record.cpp`, `qt/app/diagnostics.{h,cpp}`, `qt/app/main.cpp`, `qt/app/main_window.{h,cpp}`, `THIRD-PARTY-NOTICES.md`, `qt/README.md`, `README.md`(아래 한 절만), 관련 시험; Create `qt/app/app.rc`(또는 `.rc.in`), `qt/app/icon.ico`, `package-exe-tauri.ps1`(이름 바꾸기), `qt/tools/notices.ps1`.

- [ ] **포장:** `package-exe.ps1`이 vcvars64를 부른 cmd에서 `cmake --preset qt-release`와 `cmake --build build/qt --target xGetSongs`를 돌리고(`VCPKG_ROOT`가 없으면 `C:\dev\vcpkg`), 위 규칙대로 `dist\xGetSongs.exe`로 복사한 뒤 크기를 찍는다. 실패하면 0이 아닌 코드로 끝난다.
- [ ] **리소스:** 아이콘(창 아이콘도 같은 것)과 `VERSIONINFO`(CMake의 프로젝트 버전에서, `FileDescription`은 `xGetSongs (Qt)`, `ProductName` `xGetSongs`, `LegalCopyright`는 `LICENSE`의 줄).
- [ ] **링커:** `xGetSongs`에 `/DEPENDENTLOADFLAG:0x800`. 시험용 exe에는 걸지 않아도 된다.
- [ ] **고지:** `qt/tools/notices.ps1`이 exe에 정적으로 들어가는 포트(qtbase와 그것이 끌어오는 것, webview2, wil 등: `vcpkg_installed/x64-windows-static/share`에서 `copyright`가 있는 것)의 이름·전문을 `THIRD-PARTY-NOTICES.md`의 한 구역(표시 주석 사이)에 다시 쓴다. Qt가 소스 안에 품은 것 가운데 vcpkg 포트로 나오지 않는 것은 qtbase의 `copyright`에 있는 만큼만 싣고, 빠진 것이 있을 수 있음을 보고서에 적는다. 정보 창이 보여 주는 고지가 이 파일에서 오지 않는다면 정보 창에도 같은 목록이 보이게 한다.
- [ ] **Q5 결정 1:** `JVM 종료 시작` → `종료 시작`(시험 기대값 포함. 이 때문에 Kotlin 시험과 글자가 달라지는 단언은 `test-classes.json`이 허용하는 방식으로 적는다).
- [ ] **Q5 결정 2:** 멈춤 때 덤프를 쓰지 않는다. `xgetsongs-hang.dmp`를 만드는 코드를 지우고, 멈춤 줄은 `화면 스레드가 N초 동안 응답하지 않음`(괄호 없이)으로 한다. 죽음 덤프는 그대로.
- [ ] **Q5 결정 3:** 이전 실행이 비정상으로 끝났다고 판정되면(Review Focus 2·3) 주 창이 뜬 뒤 화면의 기존 알림 자리에 한 줄을 보인다: `지난 실행이 비정상적으로 끝났습니다. 로그 폴더: <폴더>`. 새 창이나 상자는 띄우지 않는다. 판정은 `diag`의 기존 결과를 쓰고, 화면에 넘기는 길은 위젯 없는 계층을 거쳐 시험한다.
- [ ] **README:** 루트 `README.md`에 "Qt 판 (옮기는 중)" 절 하나: `package-exe.bat`이 이제 Qt 판을 낸다는 것, 옛 exe가 `dist\xGetSongs-tauri.exe`로 남는다는 것, 로그와 `xgetsongs-crash.dmp`의 위치와 지우는 법, 옛 판이 `%LOCALAPPDATA%\xGetSongs\runtime`에 풀어 둔 폴더를 손으로 지우는 법. 나머지 README는 Q7에서 다시 쓴다.
- [ ] 커밋 `Qt: 포장과 exe 리소스`, `Qt: Q5 사용자 결정 반영`(둘로 나눈다).

### Task 2: 관문과 보고서 (controller)

- [ ] 사용자의 xGetSongs가 떠 있지 않은지 본 뒤 `package-exe.bat` 실행(P1), 버전 정보·`dumpbin`(P2·P3), 전체 `ctest`(P5).
- [ ] 사용자에게 알린 뒤 P4.
- [ ] 보고서 `docs/superpowers/specs/2026-12-03-qt-packaging-report.md`, 커밋.
