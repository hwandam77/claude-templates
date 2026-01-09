# Troubleshooting 문서 템플릿

> 문제 해결 과정 기록 및 재발 방지

---

## 파일명 규칙

```
Docs/troubleshooting/YYYY-MM-DD_[project]_issue-[N]_[short-title].md
```

**예시**:
- `2026-01-09_myproject_issue-001_db-connection-timeout.md`
- `2026-01-09_myproject_issue-002_jwt-token-expiry.md`

---

## Troubleshooting 문서 템플릿

```markdown
# Issue [N]: [문제 제목]

**Date**: YYYY-MM-DD HH:MM
**Status**: 🔴 Open / 🟡 Investigating / 🟢 Resolved
**Severity**: Critical / High / Medium / Low
**Phase**: Phase [N] - [Phase 제목]
**Task**: Task [N.M] - [Task 제목]

---

## 1. Problem Summary (문제 요약)

### 증상
[사용자/시스템이 경험하는 증상 설명]

### 에러 메시지
```
[정확한 에러 메시지 복사]
```

### 재현 방법
1. [단계 1]
2. [단계 2]
3. [에러 발생]

### 영향 범위
- 영향받는 기능: [기능 목록]
- 영향받는 사용자: [사용자 유형/수]
- 비즈니스 영향: [영향도]

---

## 2. Environment (환경)

| 항목 | 값 |
|------|-----|
| OS | macOS 14.2 / Ubuntu 22.04 |
| Python | 3.11.5 |
| 프레임워크 | FastAPI 0.108.0 |
| 데이터베이스 | PostgreSQL 15.4 |
| 기타 | Docker 24.0.7 |

---

## 3. Investigation (조사)

### 3.1 초기 분석

**가설 1**: [첫 번째 가설]
- 검증 방법: [어떻게 확인했는지]
- 결과: ❌ 해당 없음 / ✅ 원인 확인

**가설 2**: [두 번째 가설]
- 검증 방법: [어떻게 확인했는지]
- 결과: ❌ 해당 없음 / ✅ 원인 확인

### 3.2 로그 분석

```log
[관련 로그 내용]
```

### 3.3 AI 페르소나 상담

```python
# Debugger 페르소나 활용
mcp__lazy-mcp-proxy__execute_tool(
    tool_path="hybrid-gemini-mcp.ask_debugger",
    arguments={
        "issue": "[문제 설명]",
        "context": "[에러 로그 및 환경 정보]"
    }
)
```

**디버거 분석 결과**:
[AI 분석 내용 요약]

---

## 4. Root Cause (근본 원인)

### 원인 분석
[문제가 발생한 근본적인 이유]

### 관련 코드
```python
# 문제가 있는 코드
# 파일: src/infrastructure/persistence/user_repo.py:45
def find_by_id(self, user_id: str):
    return self.session.query(UserModel).filter_by(id=user_id).first()
    # ❌ 문제: 세션이 이미 닫힌 상태에서 쿼리 실행
```

### 왜 발생했는가?
1. [원인 1]: [설명]
2. [원인 2]: [설명]
3. [원인 3]: [설명]

---

## 5. Solution (해결 방법)

### 5.1 즉각적인 해결 (Workaround)
[임시로 문제를 회피하는 방법 - 있는 경우]

### 5.2 영구적인 해결

**변경 사항**:

```python
# 수정된 코드
# 파일: src/infrastructure/persistence/user_repo.py:45
def find_by_id(self, user_id: str):
    with self.session_factory() as session:  # ✅ 새 세션 생성
        return session.query(UserModel).filter_by(id=user_id).first()
```

**변경 파일 목록**:
| 파일 | 변경 유형 | 설명 |
|------|----------|------|
| `src/infrastructure/persistence/user_repo.py` | Modified | 세션 관리 수정 |
| `tests/integration/test_user_repo.py` | Added | 통합 테스트 추가 |

### 5.3 검증

- [ ] 단위 테스트 통과
- [ ] 통합 테스트 통과
- [ ] 수동 테스트 완료
- [ ] 리그레션 없음 확인

---

## 6. Prevention (재발 방지)

### 6.1 단기 조치
- [ ] [조치 1]: [설명]
- [ ] [조치 2]: [설명]

### 6.2 장기 조치
- [ ] 코드 리뷰 체크리스트에 "세션 관리" 항목 추가
- [ ] Pre-commit hook으로 세션 패턴 검사
- [ ] 관련 문서 업데이트

### 6.3 모니터링 추가
```python
# 추가된 모니터링
logger.warning("Session reused after close", extra={
    "session_id": session.id,
    "operation": "find_by_id"
})
```

---

## 7. Timeline (타임라인)

| 시간 | 이벤트 |
|------|--------|
| 2026-01-09 10:00 | 문제 최초 발견 |
| 2026-01-09 10:15 | 조사 시작 |
| 2026-01-09 10:45 | 근본 원인 파악 |
| 2026-01-09 11:00 | 수정 완료 |
| 2026-01-09 11:30 | 테스트 완료 |
| 2026-01-09 12:00 | 배포 완료 |

**총 해결 시간**: 2시간

---

## 8. Lessons Learned (교훈)

### 잘된 점
- 로그가 충분해서 문제 파악이 빨랐음
- AI 디버거 활용으로 가설 검증 효율화

### 개선할 점
- 세션 관리에 대한 코드 리뷰 강화 필요
- 통합 테스트에서 세션 라이프사이클 테스트 추가 필요

### 재사용 가능한 패턴
```python
# 세션 관리 베스트 프랙티스
from contextlib import contextmanager

@contextmanager
def get_session():
    session = SessionLocal()
    try:
        yield session
        session.commit()
    except Exception:
        session.rollback()
        raise
    finally:
        session.close()
```

---

## 9. References (참조)

- **관련 코드**: `src/infrastructure/persistence/user_repo.py`
- **테스트**: `tests/integration/test_user_repo.py`
- **PR**: #123
- **KB 문서**: [세션 관리 가이드]
- **외부 링크**: [SQLAlchemy Session Management](https://docs.sqlalchemy.org)

---

**Resolution Date**: YYYY-MM-DD
**Resolved By**: Claude Code
**Review Status**: ⬜ Pending / ✅ Reviewed
```

---

## 심각도 기준

| 심각도 | 정의 | 예시 | 대응 시간 |
|--------|------|------|-----------|
| **Critical** | 서비스 전체 중단 | DB 연결 불가, 서버 다운 | 즉시 |
| **High** | 핵심 기능 장애 | 로그인 불가, 결제 실패 | 4시간 내 |
| **Medium** | 일부 기능 장애 | 알림 지연, 검색 오류 | 1일 내 |
| **Low** | 경미한 이슈 | UI 깨짐, 오타 | 1주 내 |

---

## Troubleshooting 워크플로우

```
문제 발생
    │
    ▼
┌─────────────────┐
│ 1. 증상 기록    │ → 에러 메시지, 재현 방법
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ 2. 환경 확인    │ → 버전, 설정, 로그
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ 3. 가설 수립    │ → AI 디버거 활용
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ 4. 가설 검증    │ → 로그 분석, 코드 확인
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ 5. 근본 원인    │ → 왜 발생했는가?
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ 6. 해결 구현    │ → 코드 수정, 테스트
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ 7. 재발 방지    │ → 모니터링, 체크리스트
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ 8. 문서화       │ → Troubleshooting 문서
└─────────────────┘
```

---

**마지막 업데이트**: 2026-01-09
