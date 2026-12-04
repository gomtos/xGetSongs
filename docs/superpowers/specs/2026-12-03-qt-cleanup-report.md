# Qt 전환 Q7(정리) 보고서

- 계획서: `docs/superpowers/plans/2026-12-03-qt-cleanup.md`
- 기간: 2026-12-03 ~ 2026-12-04
- 커밋: e3b8534(계획서), eddc79a(옛 코드 제거), 7e6a2df(무시 줄), b84c4a1(README), 이 보고서의 커밋. 7e6a2df까지와 태그 `last-kotlin-tauri`는 2026-12-03에 push했다.
- 실행 방식: "가볍게"(2026-11-25). 구현 작업 1개(제거)와 문서 작업 1개(README), 리뷰 없음, 전체 최종 리뷰 없음. 사용자가 중간에 "README 정리부터는 나중에"라고 해서 이틀로 나뉘었다.

## 판정: 통과 (C3은 `dist`에 쓰는 마지막 한 걸음을 빼고 확인)

## 관문

| | 기준 | 결과 |
|---|---|---|
| C1 | 추적 파일에 옛 코드가 없다 | 통과. `git ls-files`에서 목록의 경로 0개. 263개 파일, 51,466줄 삭제 |
| C2 | `cmake --fresh` 재구성과 빌드, 전체 `ctest` | 통과. 2026-12-03 controller 실행: 릴리스·디버그 모두 73/73. Qt는 다시 빌드되지 않았다 |
| C3 | `package-exe.bat`이 `dist\xGetSongs.exe`를 낸다 | 아래. 구성과 빌드는 통과, 복사는 임시 폴더로 확인 |
| C4 | 지운 경로를 실행에 쓰는 참조가 없다 | 통과. 남은 것은 출처를 적은 주석뿐(`sidecar-host/src/…`, `qt/tools/differential`을 가리키는 주석 10곳 안팎) |
| C5 | `README.md`가 Qt 판을 설명한다 | 통과. 아래 |

## C3 (2026-12-04)

사용자의 xGetSongs가 `dist\xGetSongs.exe`로 떠 있었다. 건드리지 않았다.

1. `.\package-exe.bat`: `cmake --preset qt-release -S qt` 통과, `ninja: no work to do`, 그 뒤 `'…\dist\xGetSongs.exe'을(를) 바꿀 수 없습니다. xGetSongs가 실행 중인 것 같습니다. … 아무것도 바꾸지 않았습니다.`로 종료 코드 1. `dist`의 두 파일은 크기와 시각이 그대로였다. Q6에서 임시 폴더의 가짜 파일로만 본 "실행 중일 때 멈춤"을 실제 상황에서 본 셈이다.
2. `package-exe.ps1 -Destination <임시 폴더> -SkipBuild`: 22,853,120바이트의 exe가 놓였다(`dist`의 것과 같은 크기).
3. `test-package.ps1` 통과.

실행 첫머리에 `'vswhere.exe' is not recognized…` 한 줄이 나온다. `vcvars64.bat` 안에서 나오는 말이고 빌드에는 영향이 없었다. 고치지 않았다.

## 지운 것과 남긴 것

- 지운 것: `shared/ engine/ server/ diagnostics/ shell/ sidecar-host/ contract/ gradle/`, Gradle 설정과 `gradlew*`, `package-exe-tauri.ps1`, `qt/spike/`, `qt/tools/differential`, `qt/tools/test-names.ps1`, `test-classes.json`.
- 옛 코드는 태그 `last-kotlin-tauri`(e3b8534)에 있다.
- 이제 없는 확인 수단: Kotlin을 정답으로 한 대조, Kotlin·TS 시험 이름 대조. `kt_tables.inc`는 남겼고 만드는 스크립트는 없다(출처는 `qt/README.md`).
- 시험 수: 삭제 전후 릴리스 빌드의 합계가 같다(2115 통과, 23 건너뜀, 구현자 집계). 고정 파일이 사라져 건너뛰게 된 시험은 없다.
- `.gitignore`에 `/shell/`, `/sidecar-host/`를 더했다(그 폴더 안의 무시 파일이 함께 지워져 빌드 산출물이 추적 대상으로 보였다).

## README (b84c4a1)

루트 `README.md`를 Qt 판 기준으로 다시 썼다. controller가 화면 문구 22개, `qt/vcpkg.json`의 기능 목록, 프리셋 이름, 멈춤 기준 5초, 완료 문구의 형식, 통합 시험 환경 변수를 소스와 대조했다.

- 지원 범위를 "Windows 10 1903 이상"으로 적었다(`qt/README.md`도 같게). 설계서는 "Windows 10 이상"이다. Q6 보고서에서 사용자가 정할 것으로 남긴 항목인데, 사실(시스템 `icuuc.dll` 의존)에 맞춰 적었다.
- 줄 단위로 다시 대조하지 않은 대목: 태그 값의 세부 규칙, 설명란 가사의 3줄 규칙, 폴더 이름 규칙. 옛 README의 글을 옮긴 것이고 코드는 그 동작을 옮긴 것이다.
- 첫 빌드 시간(약 1시간 반, 캐시가 있으면 약 26분)은 `qt/README.md`의 수치이고 앞의 것은 Q0 때 잰 것이다.

## 확인하지 못한 것

- 실제 `dist\xGetSongs.exe`를 덮어쓰는 포장(앱이 떠 있었다).
- 구현자 실행에서 한 번씩 실패했다가 다시 돌리니 통과한 시험: `tst_diagnostics::aModalDialogIsNotAHang`, `-j4`에서의 `tst_remote_playlists`. controller 실행에서는 통과. 원인은 모른다.
- README를 처음 보는 사람이 그대로 따라 빌드할 수 있는지(새 PC에서 해 본 적 없음).
- 리뷰, 전체 최종 리뷰.

## 남은 것 (사용자가 정할 것)

1. 디스크에 남은 옛 빌드 산출물을 지울지: `shell` 6.6GB, `sidecar-host` 969MB, `server` 187MB, `engine`, `shared`, `diagnostics`, `.gradle`, `.kotlin`. git이 추적하지 않는 파일이라 건드리지 않았다.
2. Q4~Q6에서 넘어온 것: 비정상 종료 알림의 빨간 띠, 화면 문구의 "서버", `정보` 버튼 자리, 실제 구글 확인 1회, `VSLANG=1033` 프리셋, S5의 사용자 확인.
3. 더 오래된 것: Q2의 시그마 σ/ς, 예전 로컬 커밋 정리, Kotlin의 버그로 보이는 동작을 그대로 옮긴 것들.

이것으로 설계서의 Q0~Q7이 끝났다.
