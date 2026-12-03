# 채팅 매크로 테스트판

이 브랜치는 정식판 `main` 및 정식 자동 업데이트 경로와 분리합니다.

- 열린 창 목록에서 1·2·3클을 각각 등록합니다.
- 선택한 클라에 번호순으로 채팅을 입력하고 1클로 복귀합니다.
- 전환 테스트 모드는 키 입력 없이 창만 전환합니다.
- 팝업이 떠 있어도 별도로 감지하거나 클릭하지 않습니다.
- 테스트판은 첫 설치 후 실행할 때마다 자체 채널을 확인합니다. 새 버전의 서명과 SHA-256을 검사하고, 검증되지 않은 파일은 실행하지 않습니다.
- Windows가 대상 창 전환을 막으면 다른 창에 입력하지 않고 멈춥니다.

## 처음 실행

[`beta-channel/ChatMacro-Beta.exe`](https://github.com/HansCheek/chat-macro/blob/beta/beta-channel/ChatMacro-Beta.exe)를 처음 한 번 받아 실행합니다. 그 뒤에는 같은 파일을 실행하면 됩니다.

## 테스트판 배포

`beta` 브랜치에서 `packaging/version.json` 버전을 올립니다.
`packaging/publish-beta.ps1 -PrepareOnly`로 빌드와 서명된 배포 파일을 준비합니다.
`beta-channel/ChatMacro-Beta.exe`, `beta-channel/update.json`과 관련 코드를 같은 커밋으로 올립니다.
업데이트 서명은 정식판과 별개의 베타 키를 사용합니다. 키는 절대 저장소에 넣지 않습니다.
