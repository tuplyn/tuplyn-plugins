# Tuplyn 플러그인

Tuplyn 의 MCP 서버에 Claude Code 를 연결하는 플러그인이다. 설치하면 개인 API 토큰으로 서버에 붙고, 데이터 표준(단어·용어·도메인·공통코드)과 물리 모델(ERD)을 조회하는 도구, 테이블 설계를 저장하지 않고 검사하는 도구, 설계를 DA 에게 제출하는 도구를 쓸 수 있다. 함께 들어 있는 스킬 세 개(`standard-names`·`design-check`·`submission`)는 표준 물리명 받기, 설계 검사 반복, 제출 순서를 Claude 에게 알려 준다. Tuplyn 서버 계정과 토큰이 있어야 쓸 수 있다.

## 설치

Claude Code 세션 안에서:

```text
/plugin install tuplyn --marketplace tuplyn/tuplyn-plugins
```

셸에서:

```bash
claude plugin marketplace add tuplyn/tuplyn-plugins
claude plugin install tuplyn@tuplyn
```

설치 중 MCP 주소(`https://<서버>/api/mcp`)와 개인 API 토큰을 입력한다. 셸 설치는 값을 묻지 않으므로 세션 안에서 `/plugin configure tuplyn@tuplyn` 로 입력한다. 자세한 설정·문제 해결은 저장소 첫 화면의 README 를 본다.
