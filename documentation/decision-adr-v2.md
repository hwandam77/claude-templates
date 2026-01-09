# Architecture Decision Record (ADR) 템플릿 v2.0

> **MADR 4.0.0 기반** - Confidence Level, 1개월 리뷰 프로세스 포함

---

## MADR 4.0.0 주요 변경사항

MADR (Markdown Any Decision Records) 4.0.0은 2024년 9월에 릴리스되었으며, 다음 개선사항이 포함됩니다:

| 버전 | 주요 특징 |
|------|----------|
| **3.x** | 기본 컨텍스트, 옵션, 결정 구조 |
| **4.0.0** | Confidence Level, 더 명확한 상태 전환, 리뷰 프로세스 |

---

## 파일명 규칙

```
Docs/decision/YYYY-MM-DD_[project]_adr-[NNN]_[short-title].md
```

**예시**:
- `2026-01-09_myproject_adr-001_database-selection.md`
- `2026-01-09_myproject_adr-002_auth-strategy.md`

---

## MADR 4.0.0 템플릿

```markdown
# ADR-[NNN]: [결정 제목]

## Metadata

| 항목 | 값 |
|------|-----|
| **Date** | YYYY-MM-DD |
| **Status** | 🟡 Proposed / 🟢 Accepted / 🔴 Deprecated / 🔵 Superseded by ADR-XXX |
| **Confidence Level** | 🟢 High (>80%) / 🟡 Medium (50-80%) / 🔴 Low (<50%) |
| **Deciders** | [결정 참여자] |
| **Technical Story** | [관련 이슈/티켓] |
| **Review Date** | YYYY-MM-DD (결정 후 1개월) |

---

## Context and Problem Statement

### 배경
[이 결정이 필요한 이유와 현재 상황]

### 문제 정의
[해결해야 하는 구체적인 문제를 1-2문장으로]

> **핵심 질문**: [예: "어떤 데이터베이스를 사용해야 하는가?"]

---

## Decision Drivers

**우선순위 순**:

1. 🔴 **[Critical]** [요인 1]: [설명]
2. 🟡 **[Important]** [요인 2]: [설명]
3. 🟢 **[Nice-to-have]** [요인 3]: [설명]

---

## Considered Options

1. **[Option A]**: [한 줄 설명]
2. **[Option B]**: [한 줄 설명]
3. **[Option C]**: [한 줄 설명]

---

## Decision Outcome

### Chosen Option

> **"[Option X]"를 선택한다.**

**이유**:
- [Decision Driver 1]을 가장 잘 만족
- [Decision Driver 2]에 대한 적절한 트레이드오프
- [추가 이유]

### Confidence Assessment

| 측면 | 신뢰도 | 근거 |
|------|--------|------|
| **기술적 적합성** | 🟢 High | [근거: 벤치마크, PoC 결과 등] |
| **팀 역량** | 🟡 Medium | [근거: 학습 곡선, 경험 등] |
| **장기 유지보수** | 🟡 Medium | [근거: 커뮤니티, 문서화 등] |
| **종합** | 🟡 Medium (65%) | [종합 평가] |

### Consequences

**긍정적 결과** ✅:
- [결과 1]
- [결과 2]

**부정적 결과 (Trade-offs)** ⚠️:
- [결과 1] → **완화 방안**: [방안]
- [결과 2] → **완화 방안**: [방안]

**중립적/불확실한 결과** ❓:
- [결과 1] - 모니터링 필요

---

## Confirmation

### 검증 계획

| 검증 항목 | 방법 | 기준 | 담당자 |
|----------|------|------|--------|
| [항목 1] | [방법] | [통과 기준] | [담당] |
| [항목 2] | [방법] | [통과 기준] | [담당] |

### 1개월 리뷰 체크리스트

📅 **리뷰 예정일**: YYYY-MM-DD

- [ ] 성능 지표가 예상과 일치하는가?
- [ ] 예상치 못한 문제가 발생했는가?
- [ ] 팀이 새로운 기술에 적응했는가?
- [ ] Confidence Level을 재평가해야 하는가?
- [ ] ADR 상태 변경이 필요한가? (Accepted → Deprecated)

---

## Pros and Cons of the Options

### [Option A]

**설명**: [상세 설명]

| 평가 기준 | 점수 | 비고 |
|----------|------|------|
| [Driver 1] | ⭐⭐⭐ | [설명] |
| [Driver 2] | ⭐⭐ | [설명] |
| [Driver 3] | ⭐ | [설명] |

**장점**:
- ✅ [장점 1]
- ✅ [장점 2]

**단점**:
- ❌ [단점 1]
- ❌ [단점 2]

### [Option B]

**설명**: [상세 설명]

| 평가 기준 | 점수 | 비고 |
|----------|------|------|
| [Driver 1] | ⭐⭐ | [설명] |
| [Driver 2] | ⭐⭐⭐ | [설명] |
| [Driver 3] | ⭐⭐ | [설명] |

**장점**:
- ✅ [장점 1]
- ✅ [장점 2]

**단점**:
- ❌ [단점 1]
- ❌ [단점 2]

---

## More Information

### 영향 받는 컴포넌트

```
src/
├── infrastructure/  # 영향받음
│   └── persistence/
└── application/     # 영향받음
    └── interfaces/
```

### 참고 자료

- [외부 문서 링크]
- [벤치마크 결과]
- [관련 ADR]: ADR-001, ADR-002

### 변경 이력

| 날짜 | 변경 내용 | 작성자 |
|------|----------|--------|
| YYYY-MM-DD | 초안 작성 | [작성자] |
| YYYY-MM-DD | 1개월 리뷰 완료 | [리뷰어] |

---

**문서 상태**: 📝 Draft / ✅ Final / 🔄 Under Review
```

---

## MADR 4.0.0 예시: 인증 전략 선택

```markdown
# ADR-002: 사용자 인증 전략 선택

## Metadata

| 항목 | 값 |
|------|-----|
| **Date** | 2026-01-09 |
| **Status** | 🟢 Accepted |
| **Confidence Level** | 🟡 Medium (70%) |
| **Deciders** | 백엔드팀, 보안팀 |
| **Technical Story** | JIRA-456 |
| **Review Date** | 2026-02-09 |

---

## Context and Problem Statement

### 배경
새로운 B2B SaaS 플랫폼에 인증 시스템을 구현해야 합니다. 기업 고객들은 SSO(Single Sign-On)를 요구하며, 일부는 자체 IdP(Identity Provider)를 사용합니다.

### 문제 정의
다양한 인증 방식을 지원하면서도 보안과 개발 효율성을 균형있게 만족하는 인증 전략이 필요합니다.

> **핵심 질문**: "어떤 인증 프로토콜과 구현 방식을 채택해야 하는가?"

---

## Decision Drivers

**우선순위 순**:

1. 🔴 **[Critical]** 보안성: 산업 표준 준수 (SOC2, GDPR)
2. 🔴 **[Critical]** SSO 지원: 기업 IdP 연동 필수
3. 🟡 **[Important]** 개발 복잡도: 3개월 내 MVP 출시
4. 🟢 **[Nice-to-have]** 확장성: 향후 MFA, Passkey 지원

---

## Considered Options

1. **Session-based Auth**: 전통적인 서버 세션 방식
2. **JWT + OAuth 2.0**: 토큰 기반 + 표준 프로토콜
3. **Auth0/Clerk**: 관리형 인증 서비스

---

## Decision Outcome

### Chosen Option

> **"JWT + OAuth 2.0 + OIDC"를 선택한다.**

**이유**:
- SSO (SAML, OIDC) 지원이 표준에 포함
- Stateless 토큰으로 마이크로서비스 확장 용이
- 업계 표준으로 감사 요구사항 충족
- 라이브러리 성숙도 높음 (python-jose, authlib)

### Confidence Assessment

| 측면 | 신뢰도 | 근거 |
|------|--------|------|
| **기술적 적합성** | 🟢 High | PoC에서 SAML/OIDC 연동 성공 |
| **팀 역량** | 🟡 Medium | JWT 경험 있으나 SAML은 신규 |
| **장기 유지보수** | 🟢 High | 산업 표준, 풍부한 문서화 |
| **종합** | 🟡 Medium (70%) | SAML 구현 복잡도가 불확실 요소 |

### Consequences

**긍정적 결과** ✅:
- 기업 SSO 요구사항 충족
- SOC2 감사 요구사항 준수
- 마이크로서비스 전환 시 재작업 불필요

**부정적 결과 (Trade-offs)** ⚠️:
- 토큰 탈취 시 세션 무효화 어려움 → **완화 방안**: 짧은 만료시간 (15분) + Refresh Token Rotation
- SAML 구현 복잡도 → **완화 방안**: authlib 라이브러리 활용, 외부 컨설팅 검토

**중립적/불확실한 결과** ❓:
- Passkey 지원 용이성 - 향후 검증 필요

---

## Confirmation

### 검증 계획

| 검증 항목 | 방법 | 기준 | 담당자 |
|----------|------|------|--------|
| OIDC 연동 | Okta 테스트 환경 | 로그인 성공 | 백엔드팀 |
| SAML 연동 | Azure AD PoC | SSO 동작 확인 | 백엔드팀 |
| 보안 감사 | 외부 펜테스트 | 치명적 취약점 0건 | 보안팀 |
| 성능 | 부하 테스트 | 1000 RPS | DevOps |

### 1개월 리뷰 체크리스트

📅 **리뷰 예정일**: 2026-02-09

- [ ] 토큰 발급/검증 성능이 목표(200ms)를 충족하는가?
- [ ] SAML 연동 중 예상치 못한 IdP 호환성 문제가 있었는가?
- [ ] Refresh Token Rotation이 사용자 경험에 영향을 주는가?
- [ ] Confidence Level을 High로 상향할 수 있는가?
- [ ] 추가 보안 강화가 필요한가? (MFA 우선순위 조정)

---

## Pros and Cons of the Options

### Session-based Auth

**설명**: 서버에서 세션 저장, 쿠키로 세션 ID 전달

| 평가 기준 | 점수 | 비고 |
|----------|------|------|
| 보안성 | ⭐⭐ | 세션 탈취 위험, CSRF 고려 필요 |
| SSO 지원 | ⭐ | 커스텀 구현 필요 |
| 개발 복잡도 | ⭐⭐⭐ | 단순한 구현 |

**장점**:
- ✅ 구현 단순
- ✅ 세션 즉시 무효화 가능

**단점**:
- ❌ SSO 표준 미지원
- ❌ 마이크로서비스 확장 어려움
- ❌ 상태 관리 복잡도 (Redis 등 필요)

### JWT + OAuth 2.0 + OIDC

**설명**: 토큰 기반 인증 + 표준 SSO 프로토콜

| 평가 기준 | 점수 | 비고 |
|----------|------|------|
| 보안성 | ⭐⭐⭐ | 산업 표준, 검증된 프로토콜 |
| SSO 지원 | ⭐⭐⭐ | SAML, OIDC 네이티브 지원 |
| 개발 복잡도 | ⭐⭐ | 중간 복잡도 |

**장점**:
- ✅ 기업 SSO 지원 (SAML, OIDC)
- ✅ Stateless로 확장 용이
- ✅ 풍부한 라이브러리 생태계

**단점**:
- ❌ 토큰 즉시 무효화 어려움
- ❌ SAML 구현 복잡도

### Auth0/Clerk

**설명**: 관리형 인증 서비스 (SaaS)

| 평가 기준 | 점수 | 비고 |
|----------|------|------|
| 보안성 | ⭐⭐⭐ | 전문 보안팀 관리 |
| SSO 지원 | ⭐⭐⭐ | 즉시 사용 가능 |
| 개발 복잡도 | ⭐⭐⭐ | 최소 개발 노력 |

**장점**:
- ✅ 빠른 구현
- ✅ 전문 보안 관리
- ✅ 모든 인증 기능 즉시 사용

**단점**:
- ❌ 월 비용 ($1,000+/월 예상)
- ❌ 벤더 종속성
- ❌ 데이터 주권 이슈 (일부 고객 요구)

---

## More Information

### 영향 받는 컴포넌트

```
src/
├── infrastructure/
│   ├── auth/
│   │   ├── jwt_service.py      # 신규
│   │   ├── oauth_client.py     # 신규
│   │   └── saml_handler.py     # 신규
│   └── web/
│       └── middleware/
│           └── auth_middleware.py  # 신규
└── application/
    └── use_cases/
        └── authenticate_user.py    # 신규
```

### 참고 자료

- [OAuth 2.0 RFC 6749](https://tools.ietf.org/html/rfc6749)
- [OpenID Connect](https://openid.net/connect/)
- [authlib 문서](https://docs.authlib.org/)

### 변경 이력

| 날짜 | 변경 내용 | 작성자 |
|------|----------|--------|
| 2026-01-09 | 초안 작성 | 백엔드팀 |
| 2026-01-10 | 보안팀 리뷰 반영 | 보안팀 |

---

**문서 상태**: ✅ Final
```

---

## Confidence Level 가이드

### 신뢰도 수준 정의

| 수준 | 범위 | 정의 | 행동 |
|------|------|------|------|
| 🟢 **High** | >80% | 충분한 PoC, 팀 경험, 검증된 기술 | 바로 구현 가능 |
| 🟡 **Medium** | 50-80% | 일부 불확실성, 학습 필요 | 1개월 리뷰 필수 |
| 🔴 **Low** | <50% | 실험적, 검증 부족 | 짧은 PoC 후 재검토 |

### 신뢰도 평가 기준

```yaml
confidence_factors:
  technical_fit:
    weight: 30%
    questions:
      - "PoC를 수행했는가?"
      - "벤치마크 결과가 있는가?"
      - "프로덕션 사례가 있는가?"

  team_capability:
    weight: 25%
    questions:
      - "팀이 이 기술 경험이 있는가?"
      - "학습 리소스가 충분한가?"
      - "외부 지원을 받을 수 있는가?"

  maintainability:
    weight: 25%
    questions:
      - "활발한 커뮤니티가 있는가?"
      - "문서화가 잘 되어 있는가?"
      - "장기 지원이 보장되는가?"

  risk_mitigation:
    weight: 20%
    questions:
      - "롤백 계획이 있는가?"
      - "대안 옵션이 있는가?"
      - "부정적 결과를 완화할 수 있는가?"
```

---

## 1개월 리뷰 프로세스

### 리뷰 목적

1. **현실 검증**: 결정이 예상대로 작동하는지 확인
2. **Confidence 재평가**: 실제 경험 기반 신뢰도 업데이트
3. **조기 경보**: 문제 발견 시 빠른 대응
4. **학습 기록**: 팀 지식으로 축적

### 리뷰 워크플로우

```
결정 승인 (Accepted)
     │
     ▼
구현 시작 → [1개월 경과]
     │
     ▼
📅 1개월 리뷰 미팅
     │
     ├─▶ 문제 없음 → Confidence 상향 (Medium → High)
     │
     ├─▶ 경미한 문제 → 완화 방안 추가, 2개월차 리뷰 예약
     │
     └─▶ 심각한 문제 → ADR Deprecated, 새 ADR 작성
```

### 리뷰 문서 템플릿

```markdown
## 1개월 리뷰 결과

**ADR**: ADR-002 사용자 인증 전략 선택
**리뷰 날짜**: 2026-02-09
**참석자**: [참석자 목록]

### 성과 대비 실제 결과

| 예상 | 실제 | 차이 |
|------|------|------|
| 토큰 검증 200ms | 150ms | ✅ 초과 달성 |
| SAML 연동 2주 | 4주 | ⚠️ 지연 발생 |

### 발생한 이슈

1. **이슈**: Okta SAML 메타데이터 갱신 이슈
   - **영향**: 일부 사용자 로그인 실패
   - **해결**: 메타데이터 캐시 TTL 조정
   - **상태**: 해결됨

### Confidence 재평가

| 측면 | 이전 | 현재 | 근거 |
|------|------|------|------|
| 기술적 적합성 | 🟢 High | 🟢 High | 유지 |
| 팀 역량 | 🟡 Medium | 🟢 High | SAML 경험 축적 |
| 종합 | 🟡 70% | 🟢 85% | 상향 |

### 결정

- [x] ADR 상태 유지 (Accepted)
- [ ] ADR 수정 필요
- [ ] ADR 폐기, 새 ADR 작성

**다음 리뷰**: 3개월 후 (2026-04-09) - 정기 아키텍처 리뷰
```

---

## ADR 도구 추천

### adr-tools (CLI)

```bash
# 설치 (macOS)
brew install adr-tools

# 새 ADR 생성
adr new "데이터베이스 선택"

# ADR 목록 조회
adr list

# ADR 대체 (Supersede)
adr new -s 3 "새로운 데이터베이스 전략"
```

### Log4brains (웹 UI)

```bash
# 설치
npm install -g @log4brains/cli

# 초기화
log4brains init

# 새 ADR
log4brains adr new

# 웹 UI 실행
log4brains preview
```

---

## MADR 버전 비교

| 기능 | MADR 3.x | MADR 4.0.0 |
|------|----------|------------|
| 기본 구조 | ✅ | ✅ |
| Decision Drivers | ✅ | ✅ (우선순위 명시) |
| Confidence Level | ❌ | ✅ |
| Confirmation 섹션 | ❌ | ✅ |
| 리뷰 프로세스 | ❌ | ✅ |
| 상태 전환 명확화 | 일부 | ✅ |

---

**마지막 업데이트**: 2026-01-09
**MADR 버전**: 4.0.0
