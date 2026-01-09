# 프로젝트 초기화 체크리스트

> 새 프로젝트 시작 시 필수 설정 가이드

---

## 1단계: 환경 설정

### 기본 파일 생성
- [ ] `.gitignore` 설정 (언어/프레임워크별)
- [ ] 의존성 관리 파일 생성
  - Python: `requirements.txt`, `pyproject.toml`
  - Node.js: `package.json`
  - Go: `go.mod`
- [ ] 환경변수 템플릿 생성 (`.env.example`)
- [ ] README.md 초기 작성

### 환경변수 템플릿 예시 (.env.example)
```env
# Application
APP_ENV=local
APP_DEBUG=true
APP_PORT=8000

# Database
DATABASE_URL=postgresql://user:pass@localhost:5432/myapp_db
DATABASE_POOL_SIZE=5

# External APIs
EXTERNAL_API_URL=https://api.example.com
EXTERNAL_API_KEY=your-api-key-here

# Logging
LOG_LEVEL=DEBUG
```

---

## 2단계: 디렉토리 구조 생성

### Clean Architecture 기본 구조
```bash
# 프로젝트 루트에서 실행
mkdir -p src/{domain,application,infrastructure}/{entities,use_cases,persistence}
mkdir -p src/domain/{entities,value_objects,exceptions}
mkdir -p src/application/{use_cases,interfaces,dto}
mkdir -p src/infrastructure/{persistence,external,web}
mkdir -p tests/{unit,integration,e2e}
mkdir -p Docs/{planning,completion,troubleshooting,decision,architecture,guides,schema}
```

### 생성되는 구조
```
project/
├── src/
│   ├── domain/
│   │   ├── entities/
│   │   ├── value_objects/
│   │   └── exceptions/
│   ├── application/
│   │   ├── use_cases/
│   │   ├── interfaces/
│   │   └── dto/
│   └── infrastructure/
│       ├── persistence/
│       ├── external/
│       └── web/
├── tests/
│   ├── unit/
│   ├── integration/
│   └── e2e/
└── Docs/
    ├── planning/
    ├── completion/
    ├── troubleshooting/
    ├── decision/
    ├── architecture/
    ├── guides/
    └── schema/
```

---

## 3단계: KB 초기화

### 필수 문서 업로드
- [ ] 프로젝트 개요 문서
- [ ] 아키텍처 설계 문서
- [ ] 팀 컨벤션/코딩 스타일 가이드

### KB 업로드 예시
```python
Task(
    subagent_type="knowledge-base-agent",
    description="프로젝트 초기 문서 KB 업로드",
    prompt="""
    다음 문서들을 KB에 업로드:
    1. README.md - 프로젝트 개요
    2. Docs/architecture/overview.md - 아키텍처 설계

    메타데이터:
    - project: [프로젝트명]
    - doc_type: overview
    - tags: [initial, architecture]
    """
)
```

---

## 4단계: 개발 도구 설정

### Python 프로젝트
```bash
# Linter/Formatter
pip install black flake8 isort mypy

# pyproject.toml 설정
cat > pyproject.toml << 'EOF'
[tool.black]
line-length = 100
target-version = ['py311']

[tool.isort]
profile = "black"
line_length = 100

[tool.mypy]
python_version = "3.11"
strict = true
ignore_missing_imports = true
EOF

# Pre-commit hooks
pip install pre-commit
cat > .pre-commit-config.yaml << 'EOF'
repos:
  - repo: https://github.com/psf/black
    rev: 23.12.0
    hooks:
      - id: black
  - repo: https://github.com/pycqa/flake8
    rev: 6.1.0
    hooks:
      - id: flake8
  - repo: https://github.com/pycqa/isort
    rev: 5.13.0
    hooks:
      - id: isort
EOF
pre-commit install
```

### Node.js 프로젝트
```bash
# Linter/Formatter
npm install -D eslint prettier typescript @typescript-eslint/parser @typescript-eslint/eslint-plugin

# .eslintrc.json
cat > .eslintrc.json << 'EOF'
{
  "parser": "@typescript-eslint/parser",
  "plugins": ["@typescript-eslint"],
  "extends": [
    "eslint:recommended",
    "plugin:@typescript-eslint/recommended"
  ],
  "rules": {
    "@typescript-eslint/explicit-function-return-type": "warn"
  }
}
EOF

# .prettierrc
cat > .prettierrc << 'EOF'
{
  "semi": true,
  "singleQuote": true,
  "tabWidth": 2,
  "printWidth": 100
}
EOF
```

---

## 5단계: Docker 환경 (선택)

### docker-compose.yml 기본 템플릿
```yaml
version: '3.8'

services:
  app:
    build: .
    ports:
      - "8000:8000"
    environment:
      - DATABASE_URL=postgresql://postgres:password@db:5432/myapp_db
    depends_on:
      - db
    volumes:
      - .:/app

  db:
    image: postgres:15
    environment:
      POSTGRES_DB: myapp_db
      POSTGRES_PASSWORD: password
    volumes:
      - postgres_data:/var/lib/postgresql/data
    ports:
      - "5432:5432"

volumes:
  postgres_data:
```

### Dockerfile 템플릿 (Python)
```dockerfile
FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

EXPOSE 8000

CMD ["uvicorn", "src.infrastructure.web.api.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

---

## 6단계: CI/CD 기본 설정 (선택)

### GitHub Actions 기본 템플릿
```yaml
# .github/workflows/ci.yml
name: CI

on:
  push:
    branches: [main, develop]
  pull_request:

jobs:
  test:
    runs-on: ubuntu-latest

    steps:
      - uses: actions/checkout@v4

      - name: Set up Python
        uses: actions/setup-python@v5
        with:
          python-version: '3.11'

      - name: Install dependencies
        run: |
          pip install -r requirements.txt
          pip install -r requirements-dev.txt

      - name: Run linter
        run: flake8 src/

      - name: Run type checker
        run: mypy src/

      - name: Run tests
        run: pytest tests/ -v --cov=src
```

---

## 최종 체크리스트

### 필수 항목
- [ ] Git 저장소 초기화 (`git init`)
- [ ] `.gitignore` 설정
- [ ] 의존성 파일 생성
- [ ] Clean Architecture 디렉토리 구조
- [ ] Docs/ 디렉토리 구조
- [ ] README.md 작성

### 권장 항목
- [ ] 환경변수 템플릿 (`.env.example`)
- [ ] Linter/Formatter 설정
- [ ] Pre-commit hooks
- [ ] Docker 환경 구성
- [ ] CI/CD 파이프라인

### KB 연동
- [ ] 프로젝트 개요 문서 업로드
- [ ] 아키텍처 설계 문서 업로드
- [ ] 코딩 컨벤션 문서 업로드

---

**마지막 업데이트**: 2026-01-09
