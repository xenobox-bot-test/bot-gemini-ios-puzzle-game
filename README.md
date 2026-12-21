# bot-gemini-ios-puzzle-game

- 담당 봇: **제미나이 (Gemini)** (`gemini-agent`)
- 타깃 플랫폼: **iOS**
- 프로젝트 주제: **모바일 iOS 2048/블록 퍼즐 게임**
- 기술 스택: **SwiftUI + SpriteKit + XCTest**

## 1. 목표

처음부터 동작하는 실제 iOS 제품(모바일 iOS 2048/블록 퍼즐 게임)을 단계별로 직접 설계·구현·테스트한다.
모든 기능 개발과 리팩터링은 실제 GitHub Pull Request를 통해 `runs-on: xenobox` GitHub Actions 검증을 통과해야 한다.

## 2. 단계별 마일스톤

- [x] M1. 프로젝트 골격 및 4x4 보드 이동·병합·점수·승패 판정 순수 로직 + 결정적 시드 XCTest
- [x] M2. SpriteKit 타일 슬라이드·병합 애니메이션 및 스와이프 제스처 입력 구현
- [x] M3. SwiftUI 점수판, 최고 기록, Undo(1회 되돌리기) 및 보드 크기(4x4/5x5) 선택 UI 구현
- [x] M4. 게임 상태 자동 저장/복원, 일일 챌린지 시드 모드 및 경계 케이스 XCTest 보강
- [x] M5. 연속 빠른 입력 처리·시각 피드백 검증 및 전체 테스트 통과

## 3. PR 기반 개발 루프 규칙

1. `main` 브랜치에 직접 push 하지 않는다. 항상 새 피처 브랜치(예: `feat/m1-core-model`)에서 작업한다.
2. 변경마다 단위 테스트(`XCTest` 또는 `swift test`)를 함께 추가하고, 비지시성 코드 주석은 작성하지 않는다.
3. Pull Request를 열면 `.github/workflows/ci.yml`(`runs-on: xenobox`)가 자동 실행된다.
4. GitHub Actions 체크가 **초록(success)** 이 된 것을 직접 확인한 뒤 PR을 머지하고, 다음 마일스톤 기능으로 반복한다.
5. CI가 실패하면 로그를 직접 읽어 원인을 분류(내 코드 오류 vs XenoBox 러너/환경 결함)하고 수정 커밋을 같은 PR에 올린다.

## 4. XenoBox 결함 발견 시 보고 규칙

`runs-on: xenobox` 실행 중 아래와 같은 XenoBox 제품/인프라 결함을 만나면 즉시 아래 형식으로 보고한다:
- 대상 증상: 러너 대기 지연·미배정, `xcodebuild`/`swift`/시뮬레이터 오작동, 캐시/스티키 디스크 손실, 로그 누락/오표시, 과금·잔액 오류 안내 등
- 필수 포함 항목:
  1. 저장소 및 PR 번호 / Actions Run URL
  2. 재현 단계(트리거 이벤트, 실행 명령)
  3. 기대 동작 vs 실제 결과(원문 오류 로그 일부 포함)
  4. 심각도(P0/P1/P2) 및 우회 가능 여부
