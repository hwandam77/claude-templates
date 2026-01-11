# Clean Architecture Templates

Claude Code를 활용한 Clean Architecture 기반 개발을 위한 템플릿 모음입니다.

## 템플릿 목록

| 카테고리 | 템플릿 | 설명 |
|----------|--------|------|
| **Guide** | [USAGE_EXAMPLES.md](./USAGE_EXAMPLES.md) | 시나리오별 적용 사례, 코드 예시 |
| **Clean Architecture** | [implementation.md](./clean-architecture/implementation.md) | DIP 구현, FastAPI Depends, Dishka DI |
| | [testing.md](./clean-architecture/testing.md) | 계층별 테스트, Fake Repository, Mock Factory |
| | [security-checklist.md](./clean-architecture/security-checklist.md) | OWASP Top 10, API/데이터/인프라 보안 |
| | [cqrs-pattern.md](./clean-architecture/cqrs-pattern.md) | Command/Query 분리, Bus 패턴 |
| | [monitoring-logging.md](./clean-architecture/monitoring-logging.md) | Observability, Prometheus, OpenTelemetry |
| | [event-sourcing.md](./clean-architecture/event-sourcing.md) | Event Store, Aggregate, Projection, Snapshot |
| **Workflow** | [phase-management.md](./workflow/phase-management.md) | Phase 라이프사이클, DoD |
| **Documentation** | [troubleshooting.md](./documentation/troubleshooting.md) | 문제 해결 기록, 근본 원인 분석 |
| | [decision-adr.md](./documentation/decision-adr.md) | ADR 기본 템플릿 |
| | [decision-adr-v2.md](./documentation/decision-adr-v2.md) | MADR 4.0.0, Confidence Level |
| **Project Setup** | [checklist.md](./project-setup/checklist.md) | 프로젝트 초기화 체크리스트 |
| | [settings-template.json](./project-setup/settings-template.json) | Claude Code 설정 템플릿 |
| **Hooks** | [auto-format.sh](./hooks/auto-format.sh) | 자동 포맷팅 훅 (Python, JS/TS, Go, Rust) |

## 디렉토리 구조

```
claude-templates/
├── USAGE_EXAMPLES.md              # 템플릿 활용 예시 가이드
├── clean-architecture/
│   ├── implementation.md          # 의존성 역전 구현
│   ├── testing.md                 # 테스트 전략
│   ├── security-checklist.md      # 보안 체크리스트
│   ├── cqrs-pattern.md            # CQRS 패턴
│   ├── monitoring-logging.md      # 모니터링 & 로깅
│   └── event-sourcing.md          # 이벤트 소싱
├── workflow/
│   └── phase-management.md        # Phase 관리
├── documentation/
│   ├── troubleshooting.md         # 문제 해결
│   ├── decision-adr.md            # ADR 기본
│   └── decision-adr-v2.md         # ADR v2 (MADR)
├── project-setup/
│   ├── checklist.md               # 초기화 체크리스트
│   └── settings-template.json     # Claude Code 설정 템플릿
└── hooks/
    └── auto-format.sh             # 자동 포맷팅 훅
```

## 사용 방법

### 1. 프로젝트에 복사

```bash
# 전체 템플릿 복사
cp -r claude-templates/ your-project/.claude/templates/

# 특정 템플릿만 복사
cp claude-templates/clean-architecture/testing.md your-project/docs/
```

### 2. Hooks 설치

```bash
# hooks 디렉토리 생성
mkdir -p ~/.claude/hooks

# 자동 포맷팅 훅 복사 및 실행 권한 부여
cp claude-templates/hooks/auto-format.sh ~/.claude/hooks/
chmod +x ~/.claude/hooks/auto-format.sh
```

**settings.json에 추가**:
```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Write|Edit|MultiEdit",
        "hooks": [
          {
            "type": "command",
            "command": "$HOME/.claude/hooks/auto-format.sh",
            "timeout": 30
          }
        ]
      }
    ]
  }
}
```

### 3. Claude Code에서 참조

```markdown
# CLAUDE.md에 추가
## 템플릿 참조
- 테스트 전략: `.claude/templates/clean-architecture/testing.md`
- 보안 체크리스트: `.claude/templates/clean-architecture/security-checklist.md`
```

### 4. KB에 업로드 (선택)

```bash
# Knowledge Base에 업로드하여 검색 가능하게
curl -X POST 'http://your-kb-server:8711/api/documents' \
  -H 'Content-Type: application/json' \
  -d '{
    "content": "$(cat template.md)",
    "metadata": {"title": "템플릿명", "tags": ["template"]},
    "project": "your-project"
  }'
```

## 템플릿 선택 가이드

| 상황 | 사용 템플릿 |
|------|------------|
| 프로젝트 시작 | `checklist.md` → `settings-template.json` → `phase-management.md` |
| 기능 개발 | `implementation.md` |
| 중요 결정 | `decision-adr-v2.md` |
| 테스트 작성 | `testing.md` |
| 보안 검토 | `security-checklist.md` |
| 운영 준비 | `monitoring-logging.md` |
| 장애 해결 | `troubleshooting.md` |
| 복잡한 조회 | `cqrs-pattern.md` |
| 감사 추적 | `event-sourcing.md` |

## 핵심 원칙

```
┌─────────────────────────────────────────────────────────────┐
│                    Clean Architecture                        │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│   ┌─────────────────────────────────────────────────────┐   │
│   │              Infrastructure Layer                    │   │
│   │   Controllers, Repositories (Impl), External APIs   │   │
│   │  ┌─────────────────────────────────────────────┐   │   │
│   │  │           Application Layer                  │   │   │
│   │  │   Use Cases, Ports (Interfaces), DTOs       │   │   │
│   │  │  ┌─────────────────────────────────────┐   │   │   │
│   │  │  │          Domain Layer               │   │   │   │
│   │  │  │   Entities, Value Objects, Events   │   │   │   │
│   │  │  └─────────────────────────────────────┘   │   │   │
│   │  └─────────────────────────────────────────────┘   │   │
│   └─────────────────────────────────────────────────────┘   │
│                                                              │
│   의존성 방향: 외부 → 내부 (Domain은 아무것도 의존하지 않음)   │
└─────────────────────────────────────────────────────────────┘
```

## 라이선스

MIT License

---

**마지막 업데이트**: 2026-01-09
