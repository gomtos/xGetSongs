# Qt 전환 Q7(정리) 계획서

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development. "가볍게"(2026-11-25): 구현 작업 1개(리뷰 없음)와 controller 확인 1개.

**Goal:** 옛 코드(Kotlin, Rust, Tauri 화면)와 그 빌드 설정을 저장소에서 지우고, Qt 판만으로 빌드·시험·포장이 되며, README가 Qt 판을 설명한다.

**사용자 승인(2026-12-03):** Qt 판 exe를 써 봤고 지워도 된다. `dist\xGetSongs-tauri.exe`는 그대로 둔다.

**Spec:** `docs/superpowers/specs/2026-11-15-qt-rewrite-and-playlists-design.md` §3(저장소 배치: `qt/`는 옮기지 않는다), §4(Q7 줄), §8.

## Global Constraints

- 지우기 전의 커밋에 태그 `last-kotlin-tauri`가 있다(controller가 붙였다). 지운 것은 거기서 되살린다.
- 지우는 것은 **git이 추적하는 파일만**, `git rm`으로. 추적하지 않는 폴더(`build/`, `.gradle/`, `node_modules/`, `target/`, `dist/`, `log/`, `.superpowers/` 등)는 건드리지 않는다. `C:\dev\vcpkg`와 `build/qt*/vcpkg_installed`도 건드리지 않는다.
- `docs/`는 그대로 둔다(옛 계획서·보고서는 기록이다). `LICENSE`, `THIRD-PARTY-NOTICES.md`도 그대로.
- `qt/`는 옮기지 않는다. Qt 코드의 동작을 바꾸지 않는다(시험이 옛 폴더의 파일을 읽고 있었다면 그 파일을 `qt/tests/` 아래로 **옮겨 온다**).
- 네트워크 없음, 다운로드 없음, 앱을 띄우지 않음, `package-exe.bat`을 돌리지 않음, Gradle·Cargo·npm을 돌리지 않음. 시험은 창을 띄우지 않는다.
- 두 빌드 경고 0, 전체 `ctest`(`-E tst_real_lrclib`) 통과, `forbidden-calls.ps1` 통과.

## 관문

| | 기준 |
|---|---|
| C1 | 추적 파일에 옛 코드가 없다: `shared/ engine/ server/ diagnostics/ shell/ sidecar-host/ contract/ gradle/`, `*.gradle.kts`, `gradle.properties`, `gradlew*`, `package-exe-tauri.ps1`, `qt/spike/` |
| C2 | `cmake --fresh --preset qt-release`·`qt-debug`와 빌드가 경고 0으로 되고 전체 `ctest`가 통과한다(옛 폴더 없이) |
| C3 | `package-exe.bat`이 여전히 `dist\xGetSongs.exe`를 낸다(controller) |
| C4 | `qt/`와 최상위 스크립트에 지운 경로를 **실행에 쓰는** 참조가 없다(주석의 "Kotlin 판에서 옮김" 같은 출처 설명은 남겨도 된다) |
| C5 | `README.md`가 Qt 판을 설명한다 |

## Review Focus

1. 시험이 읽던 고정 파일(HTML, JSON 등)이 옛 폴더에 있었는데 지워져서, 시험이 "파일 없음 → 건너뜀"으로 조용히 통과하지 않는가(지우기 전후의 시험 수와 건너뛴 수가 같아야 한다).
2. `.gitignore`·`.gitattributes`에서 아직 필요한 줄을 지우지 않았는가(`/dist/`, `build/`, `/.superpowers/`).
3. README의 명령이 실제로 있는 파일과 프리셋 이름인가.

---

### Task 1: 지우기, Qt 쪽 정리, README

- [ ] **먼저 세기:** 두 빌드에서 `ctest -N`의 시험 수와, `build/qt/qttest/*.txt`의 passed/skipped 합계를 적어 둔다(Review Focus 1의 기준).
- [ ] **기대는 자리 찾기:** `qt/`(CMake, 소스, 시험, 도구)와 최상위 스크립트에서 옛 폴더를 읽는 곳을 모두 찾는다. 시험 자료는 `qt/tests/` 아래로 옮기고 경로를 고친다.
- [ ] **도구:** `qt/tools/differential`(Kotlin을 정답으로 부르는 대조 도구)과 `qt/tools/test-names.ps1`·`test-classes.json`(Kotlin·TS 시험 이름과 대조)은 정답이 사라지므로 지운다. C++ 시험이 그 안의 코드(`gen`, `codec`)를 쓰고 있으면 쓰는 것만 `qt/tests/support`로 옮긴다. `kt_tables.inc` 같은 생성된 표는 남기고, 만드는 스크립트(`gen-tables.ps1`)가 Kotlin 없이 돌 수 없으면 지우되 표의 출처를 `qt/README.md`에 한 줄 적는다. `forbidden-calls.ps1`, `notices.ps1`, `test-package.ps1`은 남긴다.
- [ ] **지우기:** C1의 목록을 `git rm -r`. `run.bat`은 `dist\xGetSongs.exe`를 띄우고 없으면 `package-exe.bat`을 먼저 부르는 것으로 둔다(이미 그렇다면 그대로). `.gitignore`·`.gitattributes`에서 옛 도구 전용 줄만 정리한다.
- [ ] **`qt/README.md`:** 지운 도구와 대조 절을 고친다(무엇이 있었고 어느 태그에 있는지 한 문단). 옮기는 중이라는 말을 지운다.
- [ ] **루트 `README.md`를 다시 쓴다(한국어):** 무엇을 하는 앱인지, 쓰는 PC에 필요한 것(yt-dlp, ffmpeg, Node.js 또는 Deno, WebView2 런타임, Windows 10 1903 이상), 쓰는 법과 기능(지금 README의 사용자 쪽 내용을 Qt 판에 맞게: 플레이리스트와 `초기화`, 정보 창 포함), 설정·로그·`xgetsongs-crash.dmp`의 위치, 소스에서 빌드(Visual Studio 2022 C++ 도구, CMake, Ninja, vcpkg와 `VCPKG_ROOT`, Qt 6.11.3 정적 빌드와 `vcpkg.json`의 기능 목록, 프리셋 `qt-release`/`qt-debug`, 첫 빌드가 오래 걸린다는 것), 시험 돌리는 법, `package-exe.bat`, 폴더 구조, 알려진 제한, 옛 판(Kotlin+Tauri)은 태그 `last-kotlin-tauri`에 있다는 것과 옛 판이 `%LOCALAPPDATA%\xGetSongs\runtime`에 풀어 둔 폴더를 손으로 지우는 법, 라이선스(MIT, Qt는 LGPLv3, 고지 파일). 지금 README에서 Qt 판에도 맞는 설명은 살리고, Java·Gradle·Rust·사이드카 얘기는 뺀다. 사실은 코드와 `qt/README.md`에서 확인하고, 확인하지 못한 것은 쓰지 않는다.
- [ ] `cmake --fresh`로 두 프리셋을 다시 구성하고 빌드·전체 `ctest`. 시험 수와 passed/skipped 합계를 처음 센 것과 비교한다(지운 도구의 시험만큼만 줄어야 한다).
- [ ] 커밋 둘: `정리: 옛 Kotlin·Rust·Tauri 코드 제거`, `문서: README를 Qt 판 기준으로`.

### Task 2: 관문과 보고서 (controller)

- [ ] C1·C4를 직접 확인, 두 빌드 `ctest`, `package-exe.bat`(사용자 앱이 떠 있지 않을 때).
- [ ] 보고서 `docs/superpowers/specs/2026-12-03-qt-cleanup-report.md`, 커밋.
