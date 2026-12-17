# Tuplyn plugins for Claude Code

This repository is a Claude Code plugin marketplace for Tuplyn, a data-standard and data-modeling server.
The `tuplyn` plugin connects Claude Code to a Tuplyn MCP server with your personal API token and adds skills for standard physical names, design checks and design submission.
Install it with `/plugin install tuplyn --marketplace tuplyn/tuplyn-plugins` inside a Claude Code session.
You need access to a Tuplyn server; the plugin does nothing on its own. The rest of this document is in Korean.

---

## 1. 플러그인이 하는 일

`tuplyn` 플러그인은 Claude Code 를 Tuplyn 의 MCP 서버에 연결한다.

- **MCP 도구 12개**(서버가 제공)
  - 표준 조회: `compose_physical_name`(한글 논리명 → 표준 물리명), `suggest_words`, `check_physical_name`, `resolve_physical_name`, `search_standards`, `get_code_group`
  - 모델 조회: `list_models`, `get_model`, `export_ddl`
  - 설계 검사: `check_design`(저장하지 않고 표준·모델 규칙으로 검사)
  - 제출: `submit_design`(설계를 DA 에게 제출), `get_submission_status`
- **스킬 3개**(플러그인이 제공, 요청에 맞으면 Claude 가 알아서 불러 쓴다)
  - `/tuplyn:standard-names` — 테이블·컬럼의 물리명과 자료형을 정할 때, 기존 물리명이 표준인지 볼 때
  - `/tuplyn:design-check` — DDL·모델 JSON 을 쓰거나 고친 뒤 표준 위반을 검사·수정할 때
  - `/tuplyn:submission` — 설계를 DA 에게 제출하거나 제출 상태·반려 사유를 볼 때
- **프롬프트 2개**(서버가 제공): `design-table`(요구사항으로 테이블 설계), `fix-violations`(설계 위반 고치기)

스킬은 조회·검사 도구를 그 턴 동안 묻지 않고 쓰게 한다. 제출(`submit_design`)은 스킬이 사전 승인하지 않는다 — 기본 권한 설정에서는 제출할 때 승인을 묻는다(allow 규칙을 두었거나 자동 승인 권한 모드면 묻지 않는다).

## 2. 준비

1. Tuplyn 계정과 쓸 프로젝트.
2. 개인 API 토큰: Tuplyn 헤더 메뉴 **내 API 토큰** 에서 발급한다. `das_` 로 시작하고, 프로젝트 하나에 묶이며, 만료일이 있다(기본 90일, 최대 365일).
3. MCP 주소: Tuplyn 앱의 API 가이드에 있는 주소를 그대로 복사한다. 형식은 `https://<서버>/api/mcp` 다(예: `https://da.example.com/api/mcp`).

## 3. 설치

### 세션 안에서 (권장)

```text
/plugin install tuplyn --marketplace tuplyn/tuplyn-plugins
```

설치 대화상자에 MCP 주소와 토큰을 입력한다. 토큰은 화면에 남지 않는 입력란으로 받는다.

### 셸에서

한 줄로:

```bash
claude plugin install tuplyn --marketplace tuplyn/tuplyn-plugins
```

또는 두 줄로:

```bash
claude plugin marketplace add tuplyn/tuplyn-plugins
claude plugin install tuplyn@tuplyn
```

셸 설치는 주소·토큰을 묻지 않는다. 세션 안에서 `/plugin configure tuplyn@tuplyn` 로 입력하거나, 셸에서 아래처럼 넣는다. 토큰을 명령줄 인자(`--config token=…`)로 넘기면 셸 기록에 남으므로, 토큰은 숨김 입력으로 넣는다. `--values-stdin` 은 넘긴 항목만 바꾸고 나머지는 그대로 둔다.

```bash
printf '{"server_url":"%s"}' 'https://<서버>/api/mcp' | claude plugin configure tuplyn@tuplyn --values-stdin
read -rs T && printf '{"token":"%s"}' "$T" | claude plugin configure tuplyn@tuplyn --values-stdin; unset T
```

`claude plugin configure tuplyn@tuplyn` 를 값 없이 돌리면 아직 비어 있는 항목을 보여 준다.

GitHub SSH 키가 없어 마켓플레이스를 받지 못하면 HTTPS 로 받게 한다.

```bash
export CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1
```

### 토큰은 어디에 저장되나

토큰은 민감 값으로 저장돼 플러그인 파일과 `settings.json` 에 남지 않는다. macOS 에서는 키체인에 들어가는 것을 확인했다. Linux·Windows 는 Claude Code 문서상 "플랫폼 보안 저장소" 에 저장되며 아직 직접 확인하지 않았다. `claude mcp get plugin:tuplyn:tuplyn` 는 `Authorization` 헤더를 `[REDACTED]` 로 가려 보여 준다.

### 한 번에 한 프로젝트

플러그인 설정은 토큰 하나만 받고, 토큰은 프로젝트 하나에 묶인다. 다른 프로젝트로 바꾸려면 그 프로젝트의 토큰을 발급해 `/plugin configure tuplyn@tuplyn` 로 바꿔 넣는다.

## 4. 업데이트·제거

- 이 마켓플레이스는 **자동 업데이트가 기본으로 꺼져 있다.** `/plugin` 의 마켓플레이스 화면에서 `tuplyn` 의 자동 업데이트를 켜거나, 직접 업데이트한다.

  ```bash
  claude plugin update tuplyn@tuplyn
  ```

- 업데이트한 뒤에는 `/mcp` 에서 `plugin:tuplyn:tuplyn` 의 주소가 우리가 쓰는 Tuplyn 서버 주소인지 확인한다.
- 제거: `claude plugin uninstall tuplyn@tuplyn`. 저장된 토큰도 함께 지워진다.

## 5. 사용 예

1. "주문 테이블 설계해줘. 주문번호, 고객번호, 주문일시, 주문금액이 필요해."
2. Claude 가 `standard-names` 스킬로 한글 논리명마다 표준 물리명과 도메인 자료형을 받는다. 표준에 없는 단어는 후보를 보여 주거나 미등록 단어로 알린다.
3. DDL 을 쓰고 `design-check` 스킬로 `check_design` 을 error 가 0건이 될 때까지 반복한다. 남은 warning 은 이유와 함께 알려 준다.
4. "DA 에게 제출해줘" → `submission` 스킬이 제출하고(기본 권한 설정에서는 이때 승인을 묻는다), `get_submission_status` 로 상태를 본다. 반려되면 사유를 보여 주고 고쳐 다시 제출한다.

## 6. 문제 해결

| 상황 | 보이는 것 | 할 일 |
|---|---|---|
| 토큰 만료·폐기·오타 | `/mcp` 에 `failed`, `AUTH_HEADER_REJECTED … HTTP 401` | 새 토큰을 발급해 `/plugin configure tuplyn@tuplyn` 로 바꿔 넣는다 |
| 주소가 비었거나 형식이 틀림 | `URL is unset or invalid` | `/plugin configure tuplyn@tuplyn` 로 주소를 넣는다 |
| 주소 끝에 `/api/mcp` 를 빠뜨림 | `✘ Failed to connect — MCP endpoint not found at <주소>`(서버에 따라 문구가 다를 수 있다) | 주소가 `/api/mcp` 로 끝나는지 확인한다 |
| 서버 배포·복원 중 | `failed`, 503 `MAINTENANCE` | 1분쯤 뒤 `/mcp` 에서 다시 연결한다 |
| 요청 한도 초과 | `failed`, 429 `EXTERNAL_RATE_LIMITED` | 1분 뒤 다시 연결한다 |
| `claude mcp add tuplyn …`(옛 이름이면 `claude mcp add da-studio …`)로 수동 등록한 서버와 플러그인을 함께 씀 | 같은 도구가 서로 다른 접두어로 두 벌 보인다 | 수동 등록을 지운다 — `claude mcp remove tuplyn`(옛 이름으로 등록했으면 `claude mcp remove da-studio`) |
| 프로젝트 키(`X-Api-Key`)로 연결하고 싶음 | 플러그인은 지원하지 않는다 | 제출이 개인 토큰만 받으므로 플러그인은 토큰 하나만 받는다. 조회만 쓸 때는 수동 등록을 쓴다 |

## 7. 호환

| 플러그인 | 필요한 Tuplyn 서버 | 시험한 Claude Code |
|---|---|---|
| 1.0.x | v2.44.0 이상(MCP 도구 12개, 제출함) | 2.1.333 |

서버가 제출함 이전 버전이면 `submit_design` 이 없다. 이때 `submission` 스킬은 제출하지 않고 사용자에게 알린다.

## 8. 문의·기여·라이선스

- 문제나 제안은 이 저장소의 **Issues** 로 알려 주세요. 이 저장소는 다른 원천에서 만들어 내보내는 결과물이라 **외부 Pull Request 는 받지 않는다.** 고칠 점은 이슈로 남겨 주세요.
- 보안 문제는 [SECURITY.md](SECURITY.md) 를 따라 비공개로 알려 주세요.
- 라이선스: [MIT](LICENSE).
