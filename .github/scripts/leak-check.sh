#!/usr/bin/env bash
# 퍼블릭 저장소 일반 유출 검사: 허용 목록 밖 URL(모든 스킴, //host 포함), 이메일 형태,
# IPv4 리터럴(127.0.0.1 만 허용), 대괄호 IPv6 리터럴([::1] 만 허용).
# 걸린 곳은 "파일:줄" 만 출력한다(걸린 문자열 자체는 출력하지 않는다). 걸리면 exit 1.
# 사용: bash .github/scripts/leak-check.sh [검사할 디렉터리, 기본 .]
set -euo pipefail

ROOT="${1:-.}"
cd "$ROOT"

# 허용 URL 호스트: 이 저장소, Claude Code 문서, 예시 도메인(example.com 과 그 하위 도메인), 루프백 127.0.0.1·[::1].
# 호스트는 적힌 그대로 비교한다 — 16진·정수 IP(0x7f000001, 2130706433)나 userinfo(a@host)는 허용 호스트가 아니다.
ALLOWED_REPO='github.com/tuplyn/tuplyn-plugins'
ALLOWED_DOCS='code.claude.com'
ALLOWED_EXAMPLE='example.com'
ALLOWED_IP='127.0.0.1'
ALLOWED_IP6='[::1]'

URL_CHARS='[^[:space:]<>"'"'"'`(){}|\\^]'
# 일반 스킴 URL, 또는 줄 처음·공백·따옴표·( · < · = 뒤의 //host(점 있는 호스트나 [IPv6])
URL_RE="[A-Za-z][A-Za-z0-9+.-]*://${URL_CHARS}+|(^|[[:space:]\"'\`(<=])//(\\[[0-9A-Fa-f:.]+\\]|[A-Za-z0-9-]+(\\.[A-Za-z0-9-]+)+)${URL_CHARS}*"
EMAIL_RE='[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}'
# 글자·숫자·_·. 가 이어진 토큰 가운데 숫자 네 덩이를 품은 것 — 경계 판정은 awk 가 한다(버전 2.1.333·1.2.3.4.5·v1.2.3.4 는 통과)
IP_RE='[A-Za-z0-9_.]*[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+[A-Za-z0-9_.]*'
IP6_RE='\[[0-9A-Fa-f]{0,4}(:[0-9A-Fa-f]{0,4}){2,7}\]'

# grep -o 결과(파일:줄:일치)를 받아 허용되지 않은 것의 파일:줄만 낸다
scan() {
  local kind="$1" re="$2"
  { grep -rnoIE --exclude-dir=.git -e "$re" . || true; } | awk -v kind="$kind" \
    -v repo="$ALLOWED_REPO" -v docs="$ALLOWED_DOCS" -v example="$ALLOWED_EXAMPLE" -v ip="$ALLOWED_IP" -v ip6="$ALLOWED_IP6" '
    {
      i = index($0, ":"); file = substr($0, 1, i - 1); rest = substr($0, i + 1)
      j = index(rest, ":"); line = substr(rest, 1, j - 1); hit = substr(rest, j + 1)
      ok = 0
      if (kind == "url") {
        u = hit
        # 끝의 문장부호와 짝 없는 "]"(마크다운 [url])를 뗀다
        do {
          prev = u; sub(/[.,;:!?*_]+$/, "", u)
          t = u; no = gsub(/\[/, "", t); t = u; nc = gsub(/\]/, "", t)
          if (nc > no && u ~ /\]$/) u = substr(u, 1, length(u) - 1)
        } while (u != prev)
        sub(/^([A-Za-z][A-Za-z0-9+.-]*:|[^\/])?\/\//, "", u)
        if (substr(u, 1, 1) == "[") { k = index(u, "]"); host = (k > 0) ? substr(u, 1, k) : "" }
        else { host = u; sub(/[\/:?#].*$/, "", host) }
        host = tolower(host)
        if (host == docs || host == ip || host == ip6) ok = 1
        else if (host == example || substr(host, length(host) - length(example)) == "." example) ok = 1
        else if (index(u, repo) == 1) {
          tail = substr(u, length(repo) + 1)
          if (tail == "" || tail == ".git" || tail ~ /^(\.git)?[\/#?]/) ok = 1
        }
      } else if (kind == "ip") {
        # 토큰 처음에 숫자 네 덩이가 오고(앞에 글자·숫자·. 가 없다), 뒤가 끝이거나 "." + 숫자 아닌 것일 때만 IP 로 본다
        if (match(hit, /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/)) {
          addr = substr(hit, 1, RLENGTH); after = substr(hit, RLENGTH + 1)
          isip = (after == "" || (substr(after, 1, 1) == "." && substr(after, 2, 1) !~ /[0-9]/))
          n = split(addr, part, ".")
          for (p = 1; p <= n; p++) if (length(part[p]) > 3 || part[p] + 0 > 255) isip = 0
          if (!isip || addr == ip) ok = 1
        } else ok = 1
      } else if (kind == "ip6") {
        if (tolower(hit) == ip6) ok = 1
      }
      if (!ok) print substr(file, 3) ":" line
    }'
}

found="$( { scan url "$URL_RE"; scan email "$EMAIL_RE"; scan ip "$IP_RE"; scan ip6 "$IP6_RE"; } | sort -u )"
if [ -n "$found" ]; then
  echo "허용되지 않은 URL·이메일·IP 가 있다(파일:줄):" >&2
  echo "$found"
  exit 1
fi
echo "leak-check: ok"
