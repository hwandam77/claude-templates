# Architecture Decision Record (ADR) 템플릿

> 중요한 아키텍처 및 기술 결정 기록

---

## ADR 개념

**ADR (Architecture Decision Record)**은 소프트웨어 아키텍처에서 내린 중요한 결정을 문서화하는 방법입니다.

### 언제 ADR을 작성하는가?

- ✅ 기술 스택 선택 (PostgreSQL vs MongoDB)
- ✅ 아키텍처 패턴 결정 (동기 vs 비동기)
- ✅ 프레임워크/라이브러리 선택
- ✅ 시스템 통합 방식 결정
- ✅ 보안 정책 결정
- ❌ 일반적인 코드 리팩토링
- ❌ 버그 수정
- ❌ 사소한 구현 세부사항

---

## 파일명 규칙

```
Docs/decision/YYYY-MM-DD_[project]_adr-[NNN]_[short-title].md
```

**예시**:
- `2026-01-09_myproject_adr-001_database-selection.md`
- `2026-01-09_myproject_adr-002_auth-strategy.md`
- `2026-01-09_myproject_adr-003_message-queue-selection.md`

---

## ADR 템플릿

```markdown
# ADR-[NNN]: [결정 제목]

**Date**: YYYY-MM-DD
**Status**: 🟡 Proposed / 🟢 Accepted / 🔴 Deprecated / 🔵 Superseded by ADR-XXX
**Deciders**: [결정 참여자]
**Technical Story**: [관련 이슈/티켓]

---

## Context (컨텍스트)

### 배경
[이 결정이 필요한 이유와 현재 상황 설명]

### 문제 정의
[해결해야 하는 구체적인 문제]

### 제약 조건
- **기술적 제약**: [예: 기존 시스템과 호환 필요]
- **비즈니스 제약**: [예: 예산, 일정]
- **팀 제약**: [예: 팀 역량, 운영 경험]

---

## Decision Drivers (결정 요인)

우선순위가 높은 순서:

1. **[요인 1]**: [설명]
2. **[요인 2]**: [설명]
3. **[요인 3]**: [설명]
4. **[요인 4]**: [설명]

---

## Considered Options (검토된 옵션)

### Option A: [옵션 A 이름]
[옵션 A 간략 설명]

### Option B: [옵션 B 이름]
[옵션 B 간략 설명]

### Option C: [옵션 C 이름]
[옵션 C 간략 설명]

---

## Decision Outcome (결정 결과)

### 선택된 옵션
**[Option X]를 선택한다**, 왜냐하면:
- [이유 1]
- [이유 2]
- [이유 3]

### 예상 결과

**긍정적 결과**:
- [결과 1]
- [결과 2]

**부정적 결과 (Trade-offs)**:
- [결과 1]: [완화 방안]
- [결과 2]: [완화 방안]

---

## Pros and Cons of Options (옵션별 장단점)

### Option A: [옵션 A 이름]

| 장점 | 단점 |
|------|------|
| ✅ [장점 1] | ❌ [단점 1] |
| ✅ [장점 2] | ❌ [단점 2] |
| ✅ [장점 3] | ❌ [단점 3] |

**적합한 경우**: [언제 이 옵션이 적합한지]

### Option B: [옵션 B 이름]

| 장점 | 단점 |
|------|------|
| ✅ [장점 1] | ❌ [단점 1] |
| ✅ [장점 2] | ❌ [단점 2] |

**적합한 경우**: [언제 이 옵션이 적합한지]

### Option C: [옵션 C 이름]

| 장점 | 단점 |
|------|------|
| ✅ [장점 1] | ❌ [단점 1] |
| ✅ [장점 2] | ❌ [단점 2] |

**적합한 경우**: [언제 이 옵션이 적합한지]

---

## Implementation (구현)

### 영향 받는 컴포넌트
- `src/infrastructure/persistence/`
- `src/application/interfaces/`
- `config/database.py`

### 마이그레이션 계획
1. [단계 1]
2. [단계 2]
3. [단계 3]

### 롤백 계획
[결정을 되돌려야 할 경우의 계획]

---

## Validation (검증)

### 성공 기준
- [ ] [기준 1]
- [ ] [기준 2]
- [ ] [기준 3]

### 검증 방법
[어떻게 이 결정이 올바른지 검증할 것인가]

### 재검토 시점
[언제 이 결정을 재검토할 것인가 - 예: 6개월 후, 트래픽 10배 증가 시]

---

## Links (관련 링크)

- **관련 ADR**: ADR-001, ADR-002
- **관련 Phase**: Phase 3 Planning
- **외부 문서**: [링크]
- **참고 자료**: [링크]

---

**Last Updated**: YYYY-MM-DD
**Review Status**: ⬜ Pending / ✅ Reviewed
```

---

## ADR 예시: 데이터베이스 선택

```markdown
# ADR-001: 주문 시스템 데이터베이스 선택

**Date**: 2026-01-09
**Status**: 🟢 Accepted
**Deciders**: 개발팀
**Technical Story**: JIRA-123

---

## Context (컨텍스트)

### 배경
새로운 주문 시스템을 구축하며 데이터베이스를 선택해야 합니다. 주문 데이터는 트랜잭션 무결성이 중요하고, 복잡한 조인 쿼리가 필요합니다.

### 문제 정의
주문, 주문 항목, 결제 정보 등 관계형 데이터를 효율적으로 저장하고 조회할 수 있는 데이터베이스가 필요합니다.

### 제약 조건
- **기술적 제약**: 기존 사용자 시스템이 PostgreSQL 사용
- **비즈니스 제약**: 월 $500 이하 클라우드 비용
- **팀 제약**: PostgreSQL/MySQL 경험 있음, MongoDB 경험 없음

---

## Decision Drivers (결정 요인)

1. **트랜잭션 무결성**: ACID 보장 필수
2. **복잡한 쿼리 지원**: JOIN, 서브쿼리 필요
3. **팀 역량**: 운영 경험이 있는 기술 선호
4. **확장성**: 향후 수평 확장 가능성

---

## Considered Options (검토된 옵션)

### Option A: PostgreSQL
강력한 ACID 지원, 복잡한 쿼리, JSON 지원

### Option B: MySQL
널리 사용, 성숙한 에코시스템, 읽기 성능 우수

### Option C: MongoDB
문서 지향, 유연한 스키마, 수평 확장 용이

---

## Decision Outcome (결정 결과)

### 선택된 옵션
**PostgreSQL**을 선택한다, 왜냐하면:
- 기존 사용자 시스템과 동일한 DB로 운영 부담 감소
- ACID 트랜잭션 완벽 지원
- 복잡한 주문 조회 쿼리에 적합
- JSON 타입으로 유연한 확장 가능

### 예상 결과

**긍정적 결과**:
- 트랜잭션 무결성 보장
- 기존 운영 경험 활용
- 단일 DB 운영으로 비용 절감

**부정적 결과 (Trade-offs)**:
- 수평 확장 시 복잡도 증가: Citus 또는 파티셔닝으로 대응
- 쓰기 성능 한계: 캐싱 레이어(Redis)로 완화

---

## Pros and Cons of Options

### Option A: PostgreSQL

| 장점 | 단점 |
|------|------|
| ✅ 강력한 ACID 지원 | ❌ 수평 확장 복잡 |
| ✅ 복잡한 쿼리 최적화 | ❌ 쓰기 성능 제한 |
| ✅ 팀 경험 있음 | |
| ✅ 기존 시스템 호환 | |

### Option B: MySQL

| 장점 | 단점 |
|------|------|
| ✅ 읽기 성능 우수 | ❌ 기존 시스템과 불일치 |
| ✅ 성숙한 도구 지원 | ❌ 운영 비용 증가 |

### Option C: MongoDB

| 장점 | 단점 |
|------|------|
| ✅ 유연한 스키마 | ❌ 트랜잭션 제한 |
| ✅ 수평 확장 용이 | ❌ 팀 경험 부족 |
| | ❌ 복잡한 조인 어려움 |

---

## Implementation (구현)

### 영향 받는 컴포넌트
- `src/infrastructure/persistence/`
- `docker-compose.yml`
- `config/database.py`

### 마이그레이션 계획
1. 개발 환경 PostgreSQL 설정
2. ORM 모델 정의
3. 마이그레이션 스크립트 작성
4. 스테이징 환경 테스트

---

## Validation (검증)

### 성공 기준
- [x] 주문 생성/조회 응답 시간 200ms 이하
- [x] 동시 100 트랜잭션 처리 가능
- [x] 데이터 무결성 100% 유지

### 재검토 시점
- 일일 주문 10만 건 초과 시
- 응답 시간 500ms 초과 시

---

**Last Updated**: 2026-01-09
**Review Status**: ✅ Reviewed
```

---

## ADR 상태 흐름

```
Proposed (제안됨)
    │
    ├──────────────▶ Accepted (승인됨)
    │                     │
    │                     ├──▶ Deprecated (폐기됨)
    │                     │
    │                     └──▶ Superseded (대체됨)
    │                              │
    │                              └──▶ 새로운 ADR 참조
    │
    └──────────────▶ Rejected (거부됨)
```

---

## ADR 작성 팁

### DO ✅
- 결정의 "왜"를 명확히 기록
- 검토한 대안 모두 기록
- 트레이드오프 솔직히 기록
- 재검토 시점 명시
- 결정 참여자 기록

### DON'T ❌
- 구현 세부사항에 집중하지 않음
- 결정 이유 없이 결과만 기록
- 대안 검토 없이 결정
- 트레이드오프 숨기기
- 나중에 수정하려고 미루기

---

**마지막 업데이트**: 2026-01-09
