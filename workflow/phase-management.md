# Phase 관리 가이드

> Phase 정의, 라이프사이클, 완료 기준(DoD)

---

## Phase 개념 정의

### Phase vs Task 구분

| 구분 | Phase | Task |
|------|-------|------|
| **규모** | Epic 수준 | User Story 수준 |
| **기간** | 1주 ~ 4주 | 1시간 ~ 2일 |
| **문서** | Planning + Completion 필수 | Todo List만 필수 |
| **예시** | "사용자 인증 시스템" | "JWT 토큰 발급 구현" |
| **구성** | 여러 Task로 구성 | 단일 작업 단위 |

### Phase 예시
```
Phase 3: 주문 시스템 구현 (2주)
├── Task 3.1: Order 도메인 모델 설계 (4시간)
├── Task 3.2: CreateOrderUseCase 구현 (1일)
├── Task 3.3: OrderRepository 구현 (4시간)
├── Task 3.4: 주문 API 엔드포인트 (4시간)
├── Task 3.5: 단위 테스트 작성 (1일)
└── Task 3.6: 통합 테스트 및 문서화 (4시간)
```

---

## Phase 라이프사이클

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   Planning  │────▶│  Execution  │────▶│ Completion  │
│   (시작)    │     │   (진행)     │     │   (완료)    │
└─────────────┘     └─────────────┘     └─────────────┘
      │                   │                   │
      ▼                   ▼                   ▼
  Planning 문서        Todo 추적          Completion 문서
  KB 검색             체크포인트           KB 업로드
  Todo 초기화         Troubleshooting     회고
```

---

## Phase 시작 체크리스트

### 🚀 시작 전 준비

- [ ] **이전 Phase 검토**
  - 이전 Phase Completion 문서 확인
  - 미완료 항목 파악
  - 연관 의존성 확인

- [ ] **KB 검색**
  - 관련 패턴 및 설계 의도 파악
  - 유사 구현 사례 검색
  - 기술 스택 문서 확인

- [ ] **Planning 문서 작성**
  - 목표 및 범위 정의
  - Task Breakdown
  - 리스크 평가

- [ ] **Todo List 초기화**
  - Planning 기반 Task 등록
  - 우선순위 및 의존성 표시

### Planning 문서 템플릿

**파일**: `Docs/planning/YYYY-MM-DD_TASKS_[project]_phase-[N].md`

```markdown
# Phase [N]: [Phase 제목] - Planning Document

**Date**: YYYY-MM-DD
**Status**: Planning 📋
**Estimated Duration**: X일/주

---

## 1. Overview (개요)

### 1.1 Background
[이 Phase가 필요한 배경 설명]

### 1.2 현재 상태 분석
- 완료된 Phase: Phase 1, 2
- 현재 시스템 상태: [설명]

### 1.3 Objectives (목표)
- 주 목표: [핵심 목표]
- 부 목표: [추가 목표]

### 1.4 Scope

**In-Scope (포함)**:
- 기능 A
- 기능 B

**Out-of-Scope (제외)**:
- 기능 C (다음 Phase에서)
- 기능 D (범위 외)

---

## 2. Architecture (아키텍처)

### 2.1 시스템 구조
```
[ASCII 다이어그램]
```

### 2.2 데이터 흐름
```
[시퀀스 다이어그램]
```

### 2.3 기술 스택
| 계층 | 기술 |
|------|------|
| Domain | [기술] |
| Application | [기술] |
| Infrastructure | [기술] |

---

## 3. Implementation Plan (구현 계획)

### 3.1 Task Breakdown

| Task | Description | Priority | Dependencies | Estimate |
|------|-------------|----------|--------------|----------|
| 3.1 | Domain 모델 설계 | P0 | - | 4h |
| 3.2 | UseCase 구현 | P0 | 3.1 | 1d |
| 3.3 | Repository 구현 | P1 | 3.2 | 4h |
| 3.4 | API 엔드포인트 | P1 | 3.3 | 4h |
| 3.5 | 테스트 작성 | P1 | 3.4 | 1d |
| 3.6 | 문서화 | P2 | 3.5 | 4h |

### 3.2 Task Details

#### Task 3.1: Domain 모델 설계
- Entity: Order, OrderItem
- Value Object: Money, OrderStatus
- 비즈니스 규칙 정의

#### Task 3.2: UseCase 구현
- CreateOrderUseCase
- ConfirmOrderUseCase
- CancelOrderUseCase

[나머지 Task 상세...]

---

## 4. Risk Assessment (리스크 평가)

| 리스크 | 영향도 | 발생 확률 | 대응 방안 |
|--------|--------|----------|-----------|
| 외부 API 지연 | 높음 | 중간 | 타임아웃 및 재시도 로직 |
| DB 스키마 변경 | 중간 | 낮음 | Migration 스크립트 준비 |

---

## 5. Success Criteria (성공 기준)

### 기능적 기준
- [ ] 주문 생성 API 정상 동작
- [ ] 주문 조회 API 정상 동작
- [ ] 주문 취소 API 정상 동작

### 품질 기준
- [ ] 단위 테스트 커버리지 80% 이상
- [ ] API 응답 시간 200ms 이하
- [ ] Clean Architecture 준수

---

## 6. References

- Phase 1 Completion: `Docs/completion/...`
- Phase 2 Completion: `Docs/completion/...`
- 아키텍처 문서: `Docs/architecture/...`
```

---

## Phase 진행 중 체크리스트

### 🔄 진행 중 관리

- [ ] **Todo 실시간 업데이트**
  - 작업 시작 시 `in_progress`로 변경
  - 완료 시 **즉시** `completed`로 변경
  - 한 번에 1개 Task만 `in_progress`

- [ ] **체크포인트** (30분마다 또는 중요 시점)
  - 현재 진행 상황 저장
  - 세션 메모리 업데이트
  - 임시 커밋 (WIP)

- [ ] **문제 발생 시**
  - Troubleshooting 문서 작성
  - 근본 원인 분석
  - 해결 방안 기록

### 체크포인트 저장 예시
```python
# 세션 메모리에 진행 상황 저장
mcp__lazy-mcp-proxy__execute_tool(
    tool_path="hybrid-gemini-mcp.memory_save",
    arguments={
        "key": "phase_3_checkpoint_1",
        "value": {
            "timestamp": "2026-01-09T14:30:00",
            "completed_tasks": ["3.1", "3.2"],
            "current_task": "3.3",
            "blockers": [],
            "notes": "Repository 구현 중"
        },
        "tags": ["phase", "checkpoint"]
    }
)
```

---

## Phase 완료 기준 (Definition of Done)

### ✅ 기능 완성도

- [ ] **모든 Task 완료**
  - 모든 Todo 항목 `completed`
  - 미완료 항목은 명확한 사유 기록

- [ ] **핵심 기능 동작 확인**
  - 수동 테스트 완료
  - Happy Path 검증
  - Edge Case 검증

- [ ] **테스트 작성 및 통과**
  - 단위 테스트 커버리지 80% 이상
  - 통합 테스트 통과
  - E2E 테스트 통과 (해당 시)

### 🔧 코드 품질

- [ ] **Linter 통과**
  - 0 errors
  - Warning은 합리적 수준

- [ ] **Type Check 통과**
  - mypy (Python) / tsc (TypeScript) 통과
  - 타입 누락 없음

- [ ] **코드 리뷰 완료**
  - `ask_reviewer` 페르소나 활용
  - 주요 피드백 반영

- [ ] **보안 검토**
  - `security` 페르소나 활용
  - OWASP Top 10 체크

### 📝 문서화

- [ ] **Completion 문서 작성**
  - 완료 항목 기록
  - 기술 세부사항 문서화
  - Lessons Learned 정리

- [ ] **API 문서 업데이트**
  - Swagger/OpenAPI 스펙 갱신
  - 예제 요청/응답 추가

- [ ] **KB 업로드**
  - 주요 설계 결정 기록
  - 문제 해결 사례 저장
  - 재사용 가능한 패턴 저장

- [ ] **README 업데이트**
  - 새로운 기능 설명
  - 설치/설정 가이드 갱신

### 🚀 배포 준비

- [ ] **Staging 환경 배포**
  - 정상 동작 확인
  - 로그 검증

- [ ] **Migration 스크립트** (DB 변경 시)
  - 순방향/역방향 테스트
  - Rollback 가능 확인

- [ ] **Rollback Plan**
  - 롤백 절차 문서화
  - 롤백 스크립트 준비

- [ ] **모니터링 설정**
  - 로그 수집 확인
  - 메트릭 대시보드 갱신
  - 알림 규칙 설정

---

## Completion 문서 템플릿

**파일**: `Docs/completion/YYYY-MM-DD_[project]_phase-[N]_[title].md`

```markdown
# Phase [N]: [Phase 제목] - Completion Report

**Date**: YYYY-MM-DD
**Author**: Claude Code
**Status**: Completed ✅
**Actual Duration**: X일 (예상: Y일)

---

## 1. Summary (요약)

[2-3문장으로 Phase 완료 내용 요약]

---

## 2. Completed Items (완료 항목)

### 계획된 Task
- [x] Task 3.1: Domain 모델 설계
- [x] Task 3.2: UseCase 구현
- [x] Task 3.3: Repository 구현
- [x] Task 3.4: API 엔드포인트
- [x] Task 3.5: 테스트 작성
- [x] Task 3.6: 문서화

### 추가 완료 항목
- [x] 캐싱 레이어 추가 (예상 외)

### 미완료 항목
- [ ] 알림 기능 (다음 Phase로 이관, 사유: 외부 API 미확정)

---

## 3. Technical Details (기술 세부사항)

### 3.1 Architecture
```
[최종 아키텍처 다이어그램]
```

### 3.2 Implementation Highlights

#### Domain Layer
- `Order` Aggregate Root 구현
- `OrderItem` Entity
- `Money`, `OrderStatus` Value Objects

#### Application Layer
- `CreateOrderUseCase`: 주문 생성 비즈니스 로직
- `ConfirmOrderUseCase`: 주문 확정
- `CancelOrderUseCase`: 주문 취소

#### Infrastructure Layer
- `OrderRepositoryImpl`: PostgreSQL 기반
- `OrderController`: FastAPI 라우터

### 3.3 Files Changed

| File | Change Type | Description |
|------|-------------|-------------|
| `src/domain/entities/order.py` | Added | Order Aggregate Root |
| `src/application/use_cases/create_order.py` | Added | 주문 생성 UseCase |
| `src/infrastructure/persistence/order_repo.py` | Added | PostgreSQL Repository |
| `tests/unit/domain/test_order.py` | Added | 단위 테스트 |

---

## 4. Testing Results (테스트 결과)

### 테스트 커버리지
| 계층 | 커버리지 | 목표 |
|------|---------|------|
| Domain | 95% | 95% ✅ |
| Application | 88% | 80% ✅ |
| Infrastructure | 72% | 70% ✅ |

### 테스트 실행 결과
```
pytest tests/ -v --cov=src
======================== 45 passed in 12.34s ========================
Coverage: 87%
```

---

## 5. Metrics (성과 측정)

| Metric | Before | After | Target |
|--------|--------|-------|--------|
| API 응답 시간 | N/A | 120ms | < 200ms ✅ |
| 테스트 커버리지 | 65% | 87% | > 80% ✅ |
| 코드 복잡도 | N/A | 12 | < 15 ✅ |

---

## 6. Lessons Learned (교훈)

### What Worked Well
- Clean Architecture 계층 분리로 테스트 용이성 향상
- KB 문서 사전 검토로 기존 패턴 재사용
- 체크포인트 주기적 저장으로 컨텍스트 유지

### What Could Be Improved
- 초기 Task 추정이 낙관적이었음 (실제 1.5배 소요)
- 통합 테스트 환경 설정에 시간 소요

### Technical Decisions
- **결정**: 비동기 메시지 큐 대신 동기 처리 선택
- **이유**: 현재 트래픽 규모에서 복잡도 증가 불필요
- **영향**: 추후 확장 시 리팩토링 필요

---

## 7. Next Steps (다음 단계)

### Phase [N+1] 준비
1. [ ] 알림 기능 구현
2. [ ] 결제 연동 설계
3. [ ] 성능 최적화

### 리팩토링 필요 항목
- `OrderRepository` 쿼리 최적화
- 캐싱 TTL 조정

---

## 8. References

- **Planning**: `Docs/planning/2026-01-05_TASKS_project_phase-3.md`
- **Troubleshooting**: `Docs/troubleshooting/2026-01-07_db-connection-issue.md`
- **Decision**: `Docs/decision/ADR-005_sync-vs-async.md`
- **Architecture**: `Docs/architecture/order-system.md`

---
**KB Sync Status**: ✅ Synced
**Document ID**: kb-doc-12345
```

---

## 긴급 Phase 중단 시 (Checkpoint)

### 상황
- 예상치 못한 이슈로 작업 중단 필요
- 다른 긴급 작업 우선 처리 필요
- 세션 종료 필요

### 중단 체크리스트

- [ ] **현재까지 작업 커밋**
  ```bash
  git add .
  git commit -m "WIP: Phase 3 - Task 3.3 진행 중"
  ```

- [ ] **Troubleshooting 문서 작성** (이슈 있는 경우)
  - 현재 이슈 상세 기록
  - 시도한 해결 방법
  - 다음 시도할 방법

- [ ] **Todo List 업데이트**
  - 진행 중인 Task 표시
  - 중단 사유 메모

- [ ] **세션 메모리 저장**
  ```python
  mcp__lazy-mcp-proxy__execute_tool(
      tool_path="hybrid-gemini-mcp.memory_save",
      arguments={
          "key": "phase_3_interrupted",
          "value": {
              "reason": "긴급 버그 수정 필요",
              "current_task": "3.3",
              "next_action": "OrderRepository.save() 구현 완료 필요",
              "blockers": ["DB 연결 이슈 - Troubleshooting 문서 참조"]
          },
          "tags": ["phase", "interrupted", "resume"]
      }
  )
  ```

### 재개 체크리스트

- [ ] **이전 세션 복구**
  ```python
  mcp__lazy-mcp-proxy__execute_tool(
      tool_path="hybrid-gemini-mcp.memory_search",
      arguments={"tags": ["phase", "interrupted"]}
  )
  ```

- [ ] **Troubleshooting 문서 검토**
- [ ] **Todo List 현행화**
- [ ] **코드 상태 확인**
  ```bash
  git status
  git log -3
  npm run build  # 또는 적절한 빌드 명령
  ```

---

**마지막 업데이트**: 2026-01-09
