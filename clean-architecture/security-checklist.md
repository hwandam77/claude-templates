# 보안 체크리스트 가이드

> Clean Architecture 기반 애플리케이션을 위한 포괄적 보안 가이드

---

## 보안 체크리스트 개요

### 사용 시점

- [ ] 새 프로젝트 시작 시
- [ ] 새 기능 개발 전 보안 요구사항 검토
- [ ] 코드 리뷰 시 보안 항목 점검
- [ ] 배포 전 보안 검증
- [ ] 정기 보안 감사 (분기별)

### 심각도 레벨

| 레벨 | 설명 | 조치 |
|------|------|------|
| 🔴 **Critical** | 즉시 수정 필요, 배포 차단 | 즉시 |
| 🟠 **High** | 우선 수정 필요 | 1주 내 |
| 🟡 **Medium** | 가능한 빨리 수정 | 1개월 내 |
| 🟢 **Low** | 개선 권장 | 다음 스프린트 |

---

## 1. OWASP Top 10 체크리스트 (2021)

### A01: Broken Access Control 🔴

```python
# ❌ 잘못된 예시: 권한 검증 없음
@app.get("/users/{user_id}")
def get_user(user_id: str):
    return user_repo.find_by_id(user_id)  # 누구나 모든 사용자 조회 가능

# ✅ 올바른 예시: 권한 검증
@app.get("/users/{user_id}")
def get_user(
    user_id: str,
    current_user: User = Depends(get_current_user)
):
    # 본인 또는 관리자만 조회 가능
    if current_user.id != user_id and not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Forbidden")
    return user_repo.find_by_id(user_id)
```

**체크리스트**:
- [ ] 모든 엔드포인트에 인증 적용
- [ ] 리소스별 권한 검증 (RBAC/ABAC)
- [ ] ID 기반 접근 시 소유권 확인
- [ ] 관리자 기능 분리 및 추가 인증
- [ ] JWT 토큰 검증 (서명, 만료, 발급자)
- [ ] CORS 정책 설정

### A02: Cryptographic Failures 🔴

```python
# ❌ 잘못된 예시: 평문 비밀번호 저장
user.password = request.password

# ✅ 올바른 예시: bcrypt 해싱
from passlib.context import CryptContext

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

def hash_password(password: str) -> str:
    return pwd_context.hash(password)

def verify_password(plain: str, hashed: str) -> bool:
    return pwd_context.verify(plain, hashed)
```

**체크리스트**:
- [ ] 비밀번호 bcrypt/argon2 해싱 (salt 포함)
- [ ] 민감 데이터 AES-256 암호화 (저장 시)
- [ ] TLS 1.2+ 강제 (전송 시)
- [ ] API 키, 토큰 환경변수/시크릿 관리자 저장
- [ ] 하드코딩된 시크릿 없음
- [ ] 오래된 암호화 알고리즘 사용 안함 (MD5, SHA1, DES)

### A03: Injection 🔴

```python
# ❌ 잘못된 예시: SQL Injection 취약
query = f"SELECT * FROM users WHERE email = '{email}'"
db.execute(query)

# ✅ 올바른 예시: 파라미터화된 쿼리
from sqlalchemy import text

query = text("SELECT * FROM users WHERE email = :email")
db.execute(query, {"email": email})

# ✅ ORM 사용 (더 안전)
user = session.query(User).filter(User.email == email).first()
```

```python
# ❌ 잘못된 예시: Command Injection 취약
import os
os.system(f"ping {user_input}")

# ✅ 올바른 예시: subprocess + 입력 검증
import subprocess
import shlex

def safe_ping(host: str):
    # 화이트리스트 검증
    if not re.match(r'^[\w\.-]+$', host):
        raise ValueError("Invalid host")
    subprocess.run(["ping", "-c", "1", host], check=True, capture_output=True)
```

**체크리스트**:
- [ ] ORM 사용 또는 파라미터화된 쿼리
- [ ] 사용자 입력 화이트리스트 검증
- [ ] 동적 쿼리 생성 금지
- [ ] OS 명령 실행 최소화
- [ ] 템플릿 자동 이스케이프 활성화

### A04: Insecure Design 🟠

```python
# ✅ Clean Architecture에서 보안 계층 분리

# domain/entities/user.py - 도메인 규칙
@dataclass
class User:
    def can_access(self, resource: Resource) -> bool:
        """도메인 수준 접근 규칙"""
        return self.role in resource.allowed_roles

# application/use_cases/access_resource.py - 비즈니스 규칙
class AccessResourceUseCase:
    def execute(self, user: User, resource_id: str) -> Resource:
        resource = self.resource_repo.find_by_id(resource_id)

        # 도메인 규칙 적용
        if not user.can_access(resource):
            raise AccessDeniedError("Access denied")

        # 감사 로그
        self.audit_service.log_access(user, resource)

        return resource

# infrastructure/web/middleware/security.py - 인프라 수준
class SecurityMiddleware:
    async def __call__(self, request: Request, call_next):
        # Rate limiting
        # Request validation
        # Security headers
        pass
```

**체크리스트**:
- [ ] 위협 모델링 수행
- [ ] 보안 요구사항 명세
- [ ] 실패 시 안전한 기본값 (fail-safe)
- [ ] 최소 권한 원칙 적용
- [ ] 계층별 보안 책임 분리

### A05: Security Misconfiguration 🟠

```python
# ✅ FastAPI 보안 설정
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.trustedhost import TrustedHostMiddleware

app = FastAPI(
    docs_url=None if PRODUCTION else "/docs",  # 프로덕션에서 Swagger 비활성화
    redoc_url=None if PRODUCTION else "/redoc",
    openapi_url=None if PRODUCTION else "/openapi.json"
)

# CORS 설정
app.add_middleware(
    CORSMiddleware,
    allow_origins=["https://myapp.com"],  # 특정 도메인만
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["Authorization", "Content-Type"],
)

# Trusted Host
app.add_middleware(
    TrustedHostMiddleware,
    allowed_hosts=["myapp.com", "*.myapp.com"]
)

# 보안 헤더
@app.middleware("http")
async def add_security_headers(request: Request, call_next):
    response = await call_next(request)
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["X-XSS-Protection"] = "1; mode=block"
    response.headers["Strict-Transport-Security"] = "max-age=31536000; includeSubDomains"
    response.headers["Content-Security-Policy"] = "default-src 'self'"
    return response
```

**체크리스트**:
- [ ] 프로덕션에서 디버그 모드 비활성화
- [ ] 불필요한 기능/엔드포인트 제거
- [ ] 보안 헤더 설정
- [ ] 기본 자격 증명 변경
- [ ] 에러 메시지에 민감 정보 노출 안함
- [ ] 최신 보안 패치 적용

### A06: Vulnerable Components 🟡

```bash
# 취약점 스캔 도구
pip install safety pip-audit

# 취약점 검사
safety check
pip-audit

# requirements.txt 버전 고정
pip freeze > requirements.txt
```

```yaml
# .github/workflows/security.yml
name: Security Scan

on: [push, pull_request]

jobs:
  security:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Run Safety
        run: |
          pip install safety
          safety check -r requirements.txt

      - name: Run Bandit
        run: |
          pip install bandit
          bandit -r src/ -ll

      - name: Run Trivy
        uses: aquasecurity/trivy-action@master
        with:
          scan-type: 'fs'
          scan-ref: '.'
```

**체크리스트**:
- [ ] 의존성 정기 업데이트 (월 1회)
- [ ] 자동화된 취약점 스캔 (CI/CD)
- [ ] 버전 고정 (requirements.txt, poetry.lock)
- [ ] 미사용 의존성 제거
- [ ] 보안 권고 모니터링 (GitHub Dependabot)

### A07: Authentication Failures 🔴

```python
# ✅ JWT 인증 구현
from datetime import datetime, timedelta
from jose import jwt, JWTError
from pydantic import BaseModel

class TokenConfig:
    SECRET_KEY: str = os.getenv("JWT_SECRET_KEY")  # 256비트 이상
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 15  # 짧은 만료
    REFRESH_TOKEN_EXPIRE_DAYS: int = 7

def create_access_token(user_id: str) -> str:
    expires = datetime.utcnow() + timedelta(minutes=TokenConfig.ACCESS_TOKEN_EXPIRE_MINUTES)
    payload = {
        "sub": user_id,
        "exp": expires,
        "iat": datetime.utcnow(),
        "type": "access"
    }
    return jwt.encode(payload, TokenConfig.SECRET_KEY, algorithm=TokenConfig.ALGORITHM)

def verify_token(token: str) -> dict:
    try:
        payload = jwt.decode(
            token,
            TokenConfig.SECRET_KEY,
            algorithms=[TokenConfig.ALGORITHM]
        )
        if payload.get("type") != "access":
            raise JWTError("Invalid token type")
        return payload
    except JWTError:
        raise HTTPException(status_code=401, detail="Invalid token")

# Refresh Token Rotation
def rotate_refresh_token(old_refresh_token: str) -> tuple[str, str]:
    """Refresh Token 사용 시 새 토큰 쌍 발급"""
    payload = verify_refresh_token(old_refresh_token)

    # 기존 Refresh Token 무효화
    invalidate_refresh_token(old_refresh_token)

    # 새 토큰 쌍 발급
    new_access = create_access_token(payload["sub"])
    new_refresh = create_refresh_token(payload["sub"])

    return new_access, new_refresh
```

```python
# ✅ 로그인 시도 제한 (Rate Limiting)
from slowapi import Limiter
from slowapi.util import get_remote_address

limiter = Limiter(key_func=get_remote_address)

@app.post("/auth/login")
@limiter.limit("5/minute")  # 분당 5회 제한
async def login(request: Request, credentials: LoginRequest):
    user = await authenticate(credentials.email, credentials.password)
    if not user:
        # 실패 로그 기록 (IP, 시간)
        await log_failed_login(request.client.host, credentials.email)
        raise HTTPException(status_code=401, detail="Invalid credentials")

    return create_tokens(user)
```

**체크리스트**:
- [ ] 강력한 비밀번호 정책 (최소 12자, 복잡도)
- [ ] 로그인 시도 제한 (Rate Limiting)
- [ ] 계정 잠금 정책
- [ ] 세션/토큰 만료 정책
- [ ] Refresh Token Rotation
- [ ] 로그아웃 시 토큰 무효화
- [ ] MFA 지원 (중요 시스템)

### A08: Software and Data Integrity Failures 🟠

```python
# ✅ 입력 데이터 무결성 검증
from pydantic import BaseModel, validator, Field
from typing import Annotated
import re

class CreateUserRequest(BaseModel):
    name: Annotated[str, Field(min_length=2, max_length=100)]
    email: str

    @validator('email')
    def validate_email(cls, v):
        pattern = r'^[\w\.-]+@[\w\.-]+\.\w+$'
        if not re.match(pattern, v):
            raise ValueError('Invalid email format')
        return v.lower()

    @validator('name')
    def sanitize_name(cls, v):
        # HTML/Script 태그 제거
        import bleach
        return bleach.clean(v, tags=[], strip=True)
```

```yaml
# ✅ CI/CD 파이프라인 보안
# .github/workflows/deploy.yml
jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      # 코드 서명 검증
      - name: Verify Commit Signature
        run: git verify-commit HEAD

      # 이미지 서명 (Cosign)
      - name: Sign Container Image
        run: |
          cosign sign --key cosign.key $IMAGE_TAG

      # SBOM 생성
      - name: Generate SBOM
        uses: anchore/sbom-action@v0
```

**체크리스트**:
- [ ] 입력 데이터 스키마 검증 (Pydantic)
- [ ] 코드/커밋 서명
- [ ] CI/CD 파이프라인 보안
- [ ] 의존성 무결성 확인 (lock 파일 해시)
- [ ] 컨테이너 이미지 스캔 및 서명

### A09: Security Logging and Monitoring 🟡

```python
# ✅ 보안 이벤트 로깅
import structlog
from datetime import datetime

logger = structlog.get_logger()

class SecurityAuditService:
    """보안 감사 로그 서비스"""

    def log_authentication(self, user_id: str, success: bool, ip: str, user_agent: str):
        logger.info(
            "authentication_attempt",
            event_type="AUTH",
            user_id=user_id,
            success=success,
            ip_address=ip,
            user_agent=user_agent,
            timestamp=datetime.utcnow().isoformat()
        )

    def log_authorization(self, user_id: str, resource: str, action: str, allowed: bool):
        logger.info(
            "authorization_check",
            event_type="AUTHZ",
            user_id=user_id,
            resource=resource,
            action=action,
            allowed=allowed,
            timestamp=datetime.utcnow().isoformat()
        )

    def log_data_access(self, user_id: str, entity_type: str, entity_id: str, action: str):
        logger.info(
            "data_access",
            event_type="DATA",
            user_id=user_id,
            entity_type=entity_type,
            entity_id=entity_id,
            action=action,
            timestamp=datetime.utcnow().isoformat()
        )

    def log_security_event(self, event_type: str, severity: str, details: dict):
        logger.warning(
            "security_event",
            event_type=event_type,
            severity=severity,
            details=details,
            timestamp=datetime.utcnow().isoformat()
        )

# UseCase에서 사용
class TransferMoneyUseCase:
    def __init__(self, audit: SecurityAuditService, ...):
        self.audit = audit

    def execute(self, request: TransferRequest, current_user: User):
        self.audit.log_data_access(
            user_id=current_user.id,
            entity_type="account",
            entity_id=request.from_account_id,
            action="transfer"
        )
        # 비즈니스 로직...
```

**체크리스트**:
- [ ] 인증/인가 이벤트 로깅
- [ ] 민감 데이터 접근 로깅
- [ ] 실패한 시도 로깅
- [ ] 로그 무결성 보호
- [ ] 알림 설정 (비정상 패턴)
- [ ] 로그 보존 정책 (최소 90일)

### A10: Server-Side Request Forgery (SSRF) 🟠

```python
# ❌ 잘못된 예시: SSRF 취약
@app.post("/fetch-url")
def fetch_url(url: str):
    response = requests.get(url)  # 내부 네트워크 접근 가능
    return response.text

# ✅ 올바른 예시: URL 검증
import ipaddress
from urllib.parse import urlparse

ALLOWED_HOSTS = ["api.trusted.com", "cdn.trusted.com"]

def validate_url(url: str) -> bool:
    parsed = urlparse(url)

    # HTTPS만 허용
    if parsed.scheme != "https":
        return False

    # 화이트리스트 호스트만 허용
    if parsed.hostname not in ALLOWED_HOSTS:
        return False

    # 내부 IP 차단
    try:
        ip = ipaddress.ip_address(parsed.hostname)
        if ip.is_private or ip.is_loopback or ip.is_reserved:
            return False
    except ValueError:
        pass  # 호스트네임인 경우

    return True

@app.post("/fetch-url")
def fetch_url(url: str):
    if not validate_url(url):
        raise HTTPException(status_code=400, detail="Invalid URL")

    response = requests.get(url, timeout=5)
    return response.text
```

**체크리스트**:
- [ ] URL 화이트리스트 검증
- [ ] 내부 IP 주소 차단
- [ ] DNS Rebinding 방지
- [ ] 요청 타임아웃 설정
- [ ] 리다이렉션 제한

---

## 2. Clean Architecture 보안 패턴

### 계층별 보안 책임

```
┌─────────────────────────────────────────────────────────────┐
│                    Infrastructure Layer                      │
│  - Rate Limiting, CORS, Security Headers                    │
│  - Input Sanitization, Request Validation                   │
│  - Authentication (JWT 검증)                                │
├─────────────────────────────────────────────────────────────┤
│                    Application Layer                         │
│  - Authorization (권한 검증)                                │
│  - Business Rule Validation                                 │
│  - Audit Logging                                            │
├─────────────────────────────────────────────────────────────┤
│                      Domain Layer                            │
│  - Domain Invariants (불변식)                               │
│  - Business Logic Security                                  │
│  - Access Rules (도메인 규칙)                               │
└─────────────────────────────────────────────────────────────┘
```

### 보안 인터페이스 분리

```python
# application/interfaces/security.py
from abc import ABC, abstractmethod
from typing import Optional

class AuthenticationService(ABC):
    """인증 서비스 인터페이스"""

    @abstractmethod
    def authenticate(self, token: str) -> Optional[User]:
        """토큰으로 사용자 인증"""
        pass

    @abstractmethod
    def create_token(self, user: User) -> str:
        """사용자 토큰 생성"""
        pass

class AuthorizationService(ABC):
    """인가 서비스 인터페이스"""

    @abstractmethod
    def can_access(self, user: User, resource: str, action: str) -> bool:
        """접근 권한 확인"""
        pass

    @abstractmethod
    def get_permissions(self, user: User) -> list[str]:
        """사용자 권한 목록"""
        pass

class EncryptionService(ABC):
    """암호화 서비스 인터페이스"""

    @abstractmethod
    def encrypt(self, plaintext: str) -> str:
        """데이터 암호화"""
        pass

    @abstractmethod
    def decrypt(self, ciphertext: str) -> str:
        """데이터 복호화"""
        pass

class AuditService(ABC):
    """감사 로그 서비스 인터페이스"""

    @abstractmethod
    def log_event(self, event_type: str, user_id: str, details: dict) -> None:
        """보안 이벤트 기록"""
        pass
```

### UseCase에서 보안 적용

```python
# application/use_cases/transfer_money.py
from application.interfaces.security import AuthorizationService, AuditService
from domain.exceptions import AccessDeniedError

class TransferMoneyUseCase:
    def __init__(
        self,
        account_repo: AccountRepository,
        authz_service: AuthorizationService,
        audit_service: AuditService
    ):
        self.account_repo = account_repo
        self.authz = authz_service
        self.audit = audit_service

    def execute(self, request: TransferRequest, current_user: User) -> TransferResponse:
        # 1. 권한 검증 (Application Layer)
        if not self.authz.can_access(current_user, f"account:{request.from_account}", "transfer"):
            self.audit.log_event(
                "UNAUTHORIZED_ACCESS",
                current_user.id,
                {"resource": request.from_account, "action": "transfer"}
            )
            raise AccessDeniedError("Transfer not allowed")

        # 2. 계좌 조회
        from_account = self.account_repo.find_by_id(request.from_account)
        to_account = self.account_repo.find_by_id(request.to_account)

        # 3. 도메인 규칙 적용 (Domain Layer)
        from_account.withdraw(request.amount)  # 잔액 확인, 일일 한도 등
        to_account.deposit(request.amount)

        # 4. 저장
        self.account_repo.save(from_account)
        self.account_repo.save(to_account)

        # 5. 감사 로그
        self.audit.log_event(
            "MONEY_TRANSFER",
            current_user.id,
            {
                "from": request.from_account,
                "to": request.to_account,
                "amount": str(request.amount)
            }
        )

        return TransferResponse(success=True, transaction_id=str(uuid.uuid4()))
```

---

## 3. API 보안 체크리스트

### 입력 검증

```python
from pydantic import BaseModel, Field, validator
from typing import Annotated
import re

class SecureRequest(BaseModel):
    """보안을 고려한 요청 모델"""

    # 길이 제한
    name: Annotated[str, Field(min_length=1, max_length=100)]

    # 패턴 검증
    phone: str

    # 범위 제한
    age: Annotated[int, Field(ge=0, le=150)]

    # 열거형 제한
    status: Literal["active", "inactive", "pending"]

    @validator('phone')
    def validate_phone(cls, v):
        if not re.match(r'^\+?[\d\-]{10,15}$', v):
            raise ValueError('Invalid phone format')
        return v

    @validator('name')
    def sanitize_name(cls, v):
        # XSS 방지
        import html
        return html.escape(v)

    class Config:
        # 정의되지 않은 필드 거부
        extra = "forbid"
```

### Rate Limiting 설정

```python
from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.util import get_remote_address
from slowapi.errors import RateLimitExceeded

limiter = Limiter(key_func=get_remote_address)
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

# 엔드포인트별 제한
@app.post("/api/login")
@limiter.limit("5/minute")  # 로그인: 분당 5회
async def login(): pass

@app.get("/api/users")
@limiter.limit("100/minute")  # 일반 API: 분당 100회
async def get_users(): pass

@app.post("/api/upload")
@limiter.limit("10/hour")  # 업로드: 시간당 10회
async def upload_file(): pass
```

### API 버전 관리

```python
from fastapi import APIRouter

# 버전별 라우터
v1_router = APIRouter(prefix="/api/v1")
v2_router = APIRouter(prefix="/api/v2")

# 폐기 예정 엔드포인트 표시
@v1_router.get(
    "/users",
    deprecated=True,
    description="Deprecated: Use /api/v2/users instead"
)
async def get_users_v1():
    pass
```

---

## 4. 데이터 보호 체크리스트

### 민감 데이터 분류

| 분류 | 예시 | 보호 수준 |
|------|------|----------|
| **PII (개인정보)** | 이름, 이메일, 전화번호 | 암호화, 접근 제어 |
| **PCI (결제정보)** | 카드번호, CVV | 토큰화, PCI-DSS 준수 |
| **PHI (건강정보)** | 진료 기록, 처방전 | 암호화, HIPAA 준수 |
| **비밀정보** | API 키, 비밀번호 | 해싱, 시크릿 관리자 |

### 데이터 암호화 구현

```python
# infrastructure/security/encryption_service.py
from cryptography.fernet import Fernet
from application.interfaces.security import EncryptionService
import base64
import os

class FernetEncryptionService(EncryptionService):
    """Fernet 대칭키 암호화 구현"""

    def __init__(self):
        key = os.getenv("ENCRYPTION_KEY")
        if not key:
            raise ValueError("ENCRYPTION_KEY not set")
        self.cipher = Fernet(key.encode())

    def encrypt(self, plaintext: str) -> str:
        return self.cipher.encrypt(plaintext.encode()).decode()

    def decrypt(self, ciphertext: str) -> str:
        return self.cipher.decrypt(ciphertext.encode()).decode()

# 키 생성 (한 번만 실행)
# from cryptography.fernet import Fernet
# key = Fernet.generate_key()
# print(key.decode())  # 환경변수에 저장
```

```python
# 민감 데이터 필드 암호화
from sqlalchemy import TypeDecorator, String

class EncryptedString(TypeDecorator):
    """자동 암호화/복호화 SQLAlchemy 타입"""
    impl = String
    cache_ok = True

    def __init__(self, encryption_service: EncryptionService):
        super().__init__()
        self.encryption = encryption_service

    def process_bind_param(self, value, dialect):
        if value is not None:
            return self.encryption.encrypt(value)
        return value

    def process_result_value(self, value, dialect):
        if value is not None:
            return self.encryption.decrypt(value)
        return value
```

### 로그에서 민감 데이터 마스킹

```python
import re

class SensitiveDataMasker:
    """민감 데이터 마스킹"""

    PATTERNS = {
        'email': (r'[\w\.-]+@[\w\.-]+\.\w+', lambda m: m.group()[:3] + '***@***.***'),
        'phone': (r'\+?\d{10,15}', lambda m: m.group()[:3] + '****' + m.group()[-2:]),
        'card': (r'\d{13,19}', lambda m: '**** **** **** ' + m.group()[-4:]),
        'ssn': (r'\d{6}-\d{7}', lambda m: '******-*******'),
    }

    @classmethod
    def mask(cls, text: str) -> str:
        for pattern, replacer in cls.PATTERNS.values():
            text = re.sub(pattern, replacer, text)
        return text

# 로깅에서 사용
import structlog

def mask_processor(logger, method_name, event_dict):
    """로그 프로세서: 민감 데이터 마스킹"""
    for key, value in event_dict.items():
        if isinstance(value, str):
            event_dict[key] = SensitiveDataMasker.mask(value)
    return event_dict

structlog.configure(
    processors=[
        mask_processor,
        structlog.processors.JSONRenderer()
    ]
)
```

---

## 5. 인프라 보안 체크리스트

### Docker 보안

```dockerfile
# ✅ 보안을 고려한 Dockerfile
# 1. 비-root 사용자
FROM python:3.11-slim AS base

# 2. 최소 권한 사용자 생성
RUN groupadd -r appgroup && useradd -r -g appgroup appuser

# 3. 의존성만 먼저 복사 (레이어 캐싱)
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# 4. 애플리케이션 코드 복사
COPY --chown=appuser:appgroup . .

# 5. 비-root로 실행
USER appuser

# 6. 읽기 전용 파일시스템 권장
# docker run --read-only ...

EXPOSE 8000
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
```

```yaml
# docker-compose.yml 보안 설정
services:
  app:
    build: .
    security_opt:
      - no-new-privileges:true
    read_only: true
    tmpfs:
      - /tmp
    cap_drop:
      - ALL
    environment:
      - DATABASE_URL  # 시크릿으로 주입
    secrets:
      - db_password
      - jwt_secret

secrets:
  db_password:
    external: true
  jwt_secret:
    external: true
```

### 환경변수 및 시크릿 관리

```python
# ✅ Pydantic Settings로 환경변수 관리
from pydantic_settings import BaseSettings
from pydantic import SecretStr

class Settings(BaseSettings):
    # 일반 설정
    app_name: str = "MyApp"
    debug: bool = False

    # 민감 정보 (SecretStr로 로깅 시 마스킹)
    database_url: SecretStr
    jwt_secret_key: SecretStr
    encryption_key: SecretStr

    # API 키
    external_api_key: SecretStr | None = None

    class Config:
        env_file = ".env"
        env_file_encoding = "utf-8"

settings = Settings()

# 사용 시
db_url = settings.database_url.get_secret_value()
```

---

## 6. 보안 검토 체크리스트 (종합)

### 개발 단계

- [ ] **설계 단계**
  - [ ] 위협 모델링 수행
  - [ ] 보안 요구사항 정의
  - [ ] 데이터 분류 및 보호 수준 결정

- [ ] **구현 단계**
  - [ ] 입력 검증 (모든 사용자 입력)
  - [ ] 출력 인코딩 (XSS 방지)
  - [ ] 인증/인가 구현
  - [ ] 암호화 적용 (저장/전송)
  - [ ] 에러 처리 (정보 누출 방지)
  - [ ] 로깅 (보안 이벤트)

### 코드 리뷰

- [ ] OWASP Top 10 항목 점검
- [ ] 하드코딩된 시크릿 없음
- [ ] SQL Injection 취약점 없음
- [ ] XSS 취약점 없음
- [ ] 적절한 권한 검증
- [ ] 민감 데이터 처리 확인

### 배포 전

- [ ] 취약점 스캔 (SAST/DAST)
- [ ] 의존성 취약점 점검
- [ ] 보안 헤더 설정 확인
- [ ] TLS 설정 확인
- [ ] 접근 제어 확인
- [ ] 로깅/모니터링 설정

### 운영 단계

- [ ] 정기 보안 패치
- [ ] 접근 로그 모니터링
- [ ] 이상 탐지 알림
- [ ] 인시던트 대응 절차
- [ ] 정기 보안 감사

---

## 7. 보안 도구 추천

| 용도 | 도구 | 설명 |
|------|------|------|
| **SAST** | Bandit, Semgrep | Python 정적 분석 |
| **Dependency Scan** | Safety, pip-audit, Snyk | 의존성 취약점 |
| **Container Scan** | Trivy, Clair | 컨테이너 이미지 스캔 |
| **Secret Detection** | git-secrets, truffleHog | 시크릿 탐지 |
| **DAST** | OWASP ZAP | 동적 분석 |
| **Penetration Test** | Burp Suite | 수동 펜테스트 |

---

**마지막 업데이트**: 2026-01-09
**OWASP 기준**: Top 10 2021
