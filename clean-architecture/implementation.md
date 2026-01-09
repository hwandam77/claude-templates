# Clean Architecture 구현 가이드

> 의존성 역전 원칙(DIP)과 계층별 구현 패턴

---

## 의존성 역전 원칙 (DIP) 구현

### ❌ 잘못된 예시 (의존성 규칙 위반)

```python
# application/use_cases/create_user.py
from infrastructure.persistence.user_repository_impl import UserRepositoryImpl  # ❌ 구체 클래스 직접 의존

class CreateUserUseCase:
    def __init__(self):
        self.repo = UserRepositoryImpl()  # ❌ Infrastructure 계층에 직접 의존

    def execute(self, name: str, email: str) -> User:
        user = User(name=name, email=email)
        return self.repo.save(user)
```

**문제점**:
- UseCase가 구체 Repository 클래스에 직접 의존
- 테스트 시 Mock 교체 불가능
- Infrastructure 변경 시 Application 계층도 변경 필요

---

### ✅ 올바른 예시 (의존성 역전)

#### 1. 포트 정의 (Application 계층)
```python
# application/interfaces/user_repository.py
from abc import ABC, abstractmethod
from domain.entities.user import User
from typing import Optional

class UserRepository(ABC):
    """Repository 포트 - 추상 인터페이스"""

    @abstractmethod
    def save(self, user: User) -> User:
        """사용자 저장"""
        pass

    @abstractmethod
    def find_by_id(self, user_id: str) -> Optional[User]:
        """ID로 사용자 조회"""
        pass

    @abstractmethod
    def find_by_email(self, email: str) -> Optional[User]:
        """이메일로 사용자 조회"""
        pass

    @abstractmethod
    def exists_by_email(self, email: str) -> bool:
        """이메일 존재 여부 확인"""
        pass
```

#### 2. UseCase 구현 (Application 계층)
```python
# application/use_cases/create_user.py
from application.interfaces.user_repository import UserRepository  # ✅ 추상 인터페이스 의존
from application.dto.user_dto import CreateUserRequest, CreateUserResponse
from domain.entities.user import User
from domain.exceptions import UserAlreadyExistsError

class CreateUserUseCase:
    def __init__(self, repo: UserRepository):  # ✅ DI를 통해 구체 클래스 주입
        self.repo = repo

    def execute(self, request: CreateUserRequest) -> CreateUserResponse:
        # 비즈니스 규칙 검증
        if self.repo.exists_by_email(request.email):
            raise UserAlreadyExistsError(f"Email {request.email} already exists")

        # 도메인 엔티티 생성
        user = User(name=request.name, email=request.email)

        # 저장
        saved_user = self.repo.save(user)

        # 응답 DTO 반환
        return CreateUserResponse(
            user_id=saved_user.id,
            name=saved_user.name,
            email=saved_user.email,
            created_at=saved_user.created_at
        )
```

#### 3. 어댑터 구현 (Infrastructure 계층)
```python
# infrastructure/persistence/user_repository_impl.py
from application.interfaces.user_repository import UserRepository  # 포트 구현
from domain.entities.user import User
from sqlalchemy.orm import Session
from typing import Optional

class UserRepositoryImpl(UserRepository):
    """PostgreSQL Repository 구현체"""

    def __init__(self, session: Session):
        self.session = session

    def save(self, user: User) -> User:
        db_user = UserModel.from_entity(user)
        self.session.add(db_user)
        self.session.commit()
        self.session.refresh(db_user)
        return db_user.to_entity()

    def find_by_id(self, user_id: str) -> Optional[User]:
        db_user = self.session.query(UserModel).filter_by(id=user_id).first()
        return db_user.to_entity() if db_user else None

    def find_by_email(self, email: str) -> Optional[User]:
        db_user = self.session.query(UserModel).filter_by(email=email).first()
        return db_user.to_entity() if db_user else None

    def exists_by_email(self, email: str) -> bool:
        return self.session.query(UserModel).filter_by(email=email).count() > 0
```

#### 4. 의존성 주입 (Main/Composition Root)
```python
# main.py
from fastapi import FastAPI, Depends
from sqlalchemy.orm import Session
from infrastructure.persistence.database import get_db
from infrastructure.persistence.user_repository_impl import UserRepositoryImpl
from application.use_cases.create_user import CreateUserUseCase
from application.dto.user_dto import CreateUserRequest

app = FastAPI()

# 의존성 주입 함수
def get_user_repository(db: Session = Depends(get_db)) -> UserRepositoryImpl:
    return UserRepositoryImpl(db)

def get_create_user_use_case(
    repo: UserRepositoryImpl = Depends(get_user_repository)
) -> CreateUserUseCase:
    return CreateUserUseCase(repo)

# 엔드포인트
@app.post("/users")
def create_user(
    request: CreateUserRequest,
    use_case: CreateUserUseCase = Depends(get_create_user_use_case)
):
    return use_case.execute(request)
```

---

## FastAPI Depends 문제와 해결책

> **중요**: FastAPI의 `Depends`는 편리하지만, Clean Architecture 원칙을 위반할 수 있습니다.

### ⚠️ 문제점: FastAPI Depends가 계층에 누출

```python
# ❌ 문제가 있는 코드: FastAPI Depends가 UseCase에 침투
# application/use_cases/create_user.py
from fastapi import Depends  # ❌ Application 계층에 웹 프레임워크 의존!
from infrastructure.persistence.database import get_db

class CreateUserUseCase:
    def __init__(self, db: Session = Depends(get_db)):  # ❌ Depends가 Application 계층에!
        self.repo = UserRepositoryImpl(db)
```

**문제점**:
- `Depends`는 FastAPI 프레임워크의 개념
- Application 계층이 Infrastructure(FastAPI)에 의존하게 됨
- UseCase를 CLI, gRPC, Message Queue에서 재사용 불가능
- 테스트 시 FastAPI 없이 UseCase 테스트 어려움

### ✅ 해결책 1: Composition Root 패턴 (표준)

```python
# main.py (Composition Root - 여기서만 FastAPI Depends 사용)
from fastapi import FastAPI, Depends
from sqlalchemy.orm import Session
from infrastructure.persistence.database import get_db
from infrastructure.persistence.user_repository_impl import UserRepositoryImpl
from application.use_cases.create_user import CreateUserUseCase
from application.interfaces.user_repository import UserRepository

app = FastAPI()

# 의존성 조립 함수 (Composition Root에서만)
def get_user_repository(db: Session = Depends(get_db)) -> UserRepository:
    return UserRepositoryImpl(db)

def get_create_user_use_case(
    repo: UserRepository = Depends(get_user_repository)
) -> CreateUserUseCase:
    return CreateUserUseCase(repo)

# 엔드포인트에서만 Depends 사용
@app.post("/users")
def create_user(
    request: CreateUserRequest,
    use_case: CreateUserUseCase = Depends(get_create_user_use_case)
):
    return use_case.execute(request)
```

```python
# application/use_cases/create_user.py
# ✅ 순수한 UseCase - FastAPI 의존성 없음
from application.interfaces.user_repository import UserRepository

class CreateUserUseCase:
    def __init__(self, repo: UserRepository):  # ✅ 순수한 생성자 주입
        self.repo = repo

    def execute(self, request: CreateUserRequest) -> CreateUserResponse:
        # 비즈니스 로직
        pass
```

### ✅ 해결책 2: Dishka DI 라이브러리 (권장)

[Dishka](https://github.com/reagento/dishka)는 FastAPI와 독립적인 DI 컨테이너입니다.

#### 설치
```bash
pip install dishka
```

#### Container 설정
```python
# infrastructure/di/container.py
from dishka import Container, Provider, Scope, provide
from sqlalchemy.orm import Session
from infrastructure.persistence.database import SessionLocal
from infrastructure.persistence.user_repository_impl import UserRepositoryImpl
from application.interfaces.user_repository import UserRepository
from application.use_cases.create_user import CreateUserUseCase

class AppProvider(Provider):
    """애플리케이션 의존성 제공자"""

    @provide(scope=Scope.REQUEST)
    def get_session(self) -> Session:
        """요청 스코프 DB 세션"""
        session = SessionLocal()
        try:
            yield session
        finally:
            session.close()

    @provide(scope=Scope.REQUEST)
    def get_user_repository(self, session: Session) -> UserRepository:
        """Repository 제공"""
        return UserRepositoryImpl(session)

    @provide(scope=Scope.REQUEST)
    def get_create_user_use_case(self, repo: UserRepository) -> CreateUserUseCase:
        """UseCase 제공"""
        return CreateUserUseCase(repo)

def create_container() -> Container:
    """DI 컨테이너 생성"""
    return Container(AppProvider())
```

#### FastAPI 통합
```python
# main.py
from fastapi import FastAPI
from dishka.integrations.fastapi import setup_dishka, FromDishka
from infrastructure.di.container import create_container
from application.use_cases.create_user import CreateUserUseCase
from application.dto.user_dto import CreateUserRequest

app = FastAPI()

# Dishka 컨테이너 설정
container = create_container()
setup_dishka(container, app)

@app.post("/users")
def create_user(
    request: CreateUserRequest,
    use_case: FromDishka[CreateUserUseCase]  # ✅ Dishka에서 주입
):
    return use_case.execute(request)
```

#### CLI에서 동일한 UseCase 재사용
```python
# cli/commands/create_user.py
import click
from dishka import Container
from infrastructure.di.container import create_container
from application.use_cases.create_user import CreateUserUseCase
from application.dto.user_dto import CreateUserRequest

@click.command()
@click.option("--name", required=True)
@click.option("--email", required=True)
def create_user(name: str, email: str):
    """CLI에서 UseCase 재사용"""
    container = create_container()

    with container() as request_container:
        use_case = request_container.get(CreateUserUseCase)
        result = use_case.execute(CreateUserRequest(name=name, email=email))
        click.echo(f"Created user: {result.user_id}")

if __name__ == "__main__":
    create_user()
```

### 비교: FastAPI Depends vs Dishka

| 구분 | FastAPI Depends | Dishka |
|------|-----------------|--------|
| **프레임워크 결합** | FastAPI 전용 | 프레임워크 독립 |
| **UseCase 재사용** | 어려움 (FastAPI 필요) | 쉬움 (CLI, gRPC 등) |
| **테스트** | FastAPI TestClient 필요 | 순수 Python 테스트 가능 |
| **스코프 관리** | Depends 체인 | Request/Session/Singleton 스코프 |
| **러닝 커브** | 낮음 | 중간 |
| **권장 사용** | 소규모 프로젝트 | 중대규모 프로젝트 |

### 선택 가이드

```yaml
use_fastapi_depends:
  conditions:
    - 소규모 프로젝트
    - FastAPI만 사용 예정
    - 빠른 개발 우선
  approach: "Composition Root 패턴 엄격 적용"

use_dishka:
  conditions:
    - 중대규모 프로젝트
    - 여러 인터페이스 지원 (API, CLI, gRPC)
    - Clean Architecture 엄격 적용
    - 테스트 용이성 중요
  approach: "Dishka Container + Provider 패턴"
```

---

## 계층 간 데이터 전달

### DTO vs Entity 구분

| 구분 | Entity | DTO |
|------|--------|-----|
| **위치** | `domain/entities/` | `application/dto/` |
| **목적** | 비즈니스 규칙 캡슐화 | 데이터 전달 |
| **의존성** | 없음 (Pure Domain) | Entity 의존 가능 |
| **검증** | 도메인 불변식 | 입력 유효성 |
| **예시** | `User(name, email, is_active)` | `CreateUserRequest(name, email)` |

### DTO 정의 예시
```python
# application/dto/user_dto.py
from pydantic import BaseModel, EmailStr
from datetime import datetime
from typing import Optional

class CreateUserRequest(BaseModel):
    """사용자 생성 요청 DTO"""
    name: str
    email: EmailStr

    class Config:
        json_schema_extra = {
            "example": {
                "name": "홍길동",
                "email": "hong@example.com"
            }
        }

class CreateUserResponse(BaseModel):
    """사용자 생성 응답 DTO"""
    user_id: str
    name: str
    email: str
    created_at: datetime

class UserResponse(BaseModel):
    """사용자 조회 응답 DTO"""
    id: str
    name: str
    email: str
    is_active: bool
    created_at: datetime

    @classmethod
    def from_entity(cls, user: "User") -> "UserResponse":
        return cls(
            id=user.id,
            name=user.name,
            email=user.email,
            is_active=user.is_active,
            created_at=user.created_at
        )
```

### 데이터 흐름

```
Controller (Infrastructure)
    ↓ CreateUserRequest (DTO)
UseCase (Application)
    ↓ User (Entity)
Repository Interface (Application)
    ↓ User (Entity)
Repository Implementation (Infrastructure)
    ↓ UserModel (ORM)
Database
```

---

## Domain 계층 상세

### Entity 정의
```python
# domain/entities/user.py
from dataclasses import dataclass, field
from datetime import datetime
from typing import Optional
import uuid

@dataclass
class User:
    """사용자 도메인 엔티티"""
    name: str
    email: str
    id: str = field(default_factory=lambda: str(uuid.uuid4()))
    is_active: bool = True
    created_at: datetime = field(default_factory=datetime.utcnow)

    def __post_init__(self):
        # 도메인 불변식 검증
        if not self.name or len(self.name) < 2:
            raise ValueError("Name must be at least 2 characters")
        if not self.email or "@" not in self.email:
            raise ValueError("Invalid email format")

    def deactivate(self) -> None:
        """사용자 비활성화 (비즈니스 규칙)"""
        self.is_active = False

    def update_email(self, new_email: str) -> None:
        """이메일 변경 (비즈니스 규칙)"""
        if not new_email or "@" not in new_email:
            raise ValueError("Invalid email format")
        self.email = new_email
```

### Value Object 정의
```python
# domain/value_objects/email.py
from dataclasses import dataclass
import re

@dataclass(frozen=True)  # 불변 객체
class Email:
    """이메일 값 객체"""
    value: str

    def __post_init__(self):
        pattern = r'^[\w\.-]+@[\w\.-]+\.\w+$'
        if not re.match(pattern, self.value):
            raise ValueError(f"Invalid email format: {self.value}")

    def __str__(self) -> str:
        return self.value

    @property
    def domain(self) -> str:
        return self.value.split("@")[1]

# domain/value_objects/money.py
from dataclasses import dataclass
from decimal import Decimal

@dataclass(frozen=True)
class Money:
    """금액 값 객체"""
    amount: Decimal
    currency: str = "KRW"

    def __post_init__(self):
        if self.amount < 0:
            raise ValueError("Amount cannot be negative")

    def add(self, other: "Money") -> "Money":
        if self.currency != other.currency:
            raise ValueError("Cannot add different currencies")
        return Money(self.amount + other.amount, self.currency)

    def multiply(self, factor: Decimal) -> "Money":
        return Money(self.amount * factor, self.currency)
```

### 도메인 예외
```python
# domain/exceptions/__init__.py

class DomainException(Exception):
    """도메인 계층 기본 예외"""
    pass

class UserAlreadyExistsError(DomainException):
    """사용자 중복 예외"""
    pass

class UserNotFoundError(DomainException):
    """사용자 미존재 예외"""
    pass

class InvalidOperationError(DomainException):
    """잘못된 작업 예외"""
    pass
```

---

## Aggregate 패턴

### Aggregate Root 예시 (Order)
```python
# domain/entities/order.py
from dataclasses import dataclass, field
from typing import List
from domain.entities.order_item import OrderItem
from domain.value_objects.money import Money
from domain.exceptions import InvalidOperationError
from enum import Enum
import uuid
from datetime import datetime

class OrderStatus(Enum):
    PENDING = "pending"
    CONFIRMED = "confirmed"
    SHIPPED = "shipped"
    DELIVERED = "delivered"
    CANCELLED = "cancelled"

@dataclass
class Order:
    """주문 Aggregate Root"""
    user_id: str
    id: str = field(default_factory=lambda: str(uuid.uuid4()))
    _items: List[OrderItem] = field(default_factory=list)
    _status: OrderStatus = OrderStatus.PENDING
    created_at: datetime = field(default_factory=datetime.utcnow)

    # Aggregate 내부 Entity 접근은 Root를 통해서만
    @property
    def items(self) -> List[OrderItem]:
        return self._items.copy()  # 불변 복사본 반환

    @property
    def status(self) -> OrderStatus:
        return self._status

    def add_item(self, item: OrderItem) -> None:
        """상품 추가 (비즈니스 규칙 적용)"""
        if self._status != OrderStatus.PENDING:
            raise InvalidOperationError("Cannot add item to non-pending order")
        self._items.append(item)

    def remove_item(self, product_id: str) -> None:
        """상품 제거"""
        if self._status != OrderStatus.PENDING:
            raise InvalidOperationError("Cannot remove item from non-pending order")
        self._items = [item for item in self._items if item.product_id != product_id]

    def total_amount(self) -> Money:
        """총 금액 계산 (비즈니스 로직)"""
        total = Money(Decimal("0"))
        for item in self._items:
            total = total.add(item.subtotal())
        return total

    def confirm(self) -> None:
        """주문 확정"""
        if self._status != OrderStatus.PENDING:
            raise InvalidOperationError("Only pending orders can be confirmed")
        if not self._items:
            raise InvalidOperationError("Cannot confirm empty order")
        self._status = OrderStatus.CONFIRMED

    def cancel(self) -> None:
        """주문 취소"""
        if self._status in [OrderStatus.SHIPPED, OrderStatus.DELIVERED]:
            raise InvalidOperationError("Cannot cancel shipped or delivered order")
        self._status = OrderStatus.CANCELLED
```

### Repository는 Aggregate Root만 다룸
```python
# application/interfaces/order_repository.py
from abc import ABC, abstractmethod
from domain.entities.order import Order
from typing import Optional, List

class OrderRepository(ABC):
    """Order Aggregate Root Repository"""

    @abstractmethod
    def save(self, order: Order) -> Order:
        pass

    @abstractmethod
    def find_by_id(self, order_id: str) -> Optional[Order]:
        pass

    @abstractmethod
    def find_by_user_id(self, user_id: str) -> List[Order]:
        pass

# ❌ OrderItemRepository는 만들지 않음 (Aggregate 경계 위반)
```

---

## Use Case 설계 원칙

### Single Responsibility
```python
# ✅ 올바른 예시 - 하나의 UseCase = 하나의 비즈니스 작업
class CreateOrderUseCase:
    def execute(self, request: CreateOrderRequest) -> CreateOrderResponse:
        pass

class ConfirmOrderUseCase:
    def execute(self, order_id: str) -> ConfirmOrderResponse:
        pass

class CancelOrderUseCase:
    def execute(self, order_id: str, reason: str) -> CancelOrderResponse:
        pass

# ❌ 잘못된 예시 - 여러 작업을 섞음
class OrderManagementUseCase:
    def create_order(self, ...): pass
    def confirm_order(self, ...): pass
    def cancel_order(self, ...): pass
```

### 명확한 입출력
```python
# ✅ 명확한 입출력
class CreateOrderUseCase:
    def __init__(
        self,
        order_repo: OrderRepository,
        user_repo: UserRepository,
        notification_service: NotificationService
    ):
        self.order_repo = order_repo
        self.user_repo = user_repo
        self.notification_service = notification_service

    def execute(self, request: CreateOrderRequest) -> CreateOrderResponse:
        # 1. 사용자 검증
        user = self.user_repo.find_by_id(request.user_id)
        if not user:
            raise UserNotFoundError(request.user_id)

        # 2. 주문 생성
        order = Order(user_id=user.id)
        for item in request.items:
            order.add_item(OrderItem(
                product_id=item.product_id,
                quantity=item.quantity,
                price=Money(item.price)
            ))

        # 3. 저장
        saved_order = self.order_repo.save(order)

        # 4. 알림 발송
        self.notification_service.send_order_created(user, saved_order)

        # 5. 응답 반환
        return CreateOrderResponse(
            order_id=saved_order.id,
            total_amount=saved_order.total_amount().amount,
            status=saved_order.status.value,
            created_at=saved_order.created_at
        )
```

---

## 예외 처리 계층 분리

```python
# infrastructure/web/exception_handlers.py
from fastapi import Request
from fastapi.responses import JSONResponse
from domain.exceptions import (
    DomainException,
    UserAlreadyExistsError,
    UserNotFoundError,
    InvalidOperationError
)

async def domain_exception_handler(request: Request, exc: DomainException):
    """도메인 예외 → HTTP 응답 변환"""
    status_map = {
        UserAlreadyExistsError: 409,  # Conflict
        UserNotFoundError: 404,       # Not Found
        InvalidOperationError: 400,   # Bad Request
    }

    status_code = status_map.get(type(exc), 400)
    error_type = type(exc).__name__.replace("Error", "").upper()

    return JSONResponse(
        status_code=status_code,
        content={
            "error": error_type,
            "message": str(exc),
            "type": "domain_error"
        }
    )

# main.py에서 등록
app.add_exception_handler(DomainException, domain_exception_handler)
```

---

## Clean Architecture 검증 체크리스트

### 코드 리뷰 시 확인 사항
- [ ] **의존성 방향**: domain ← application ← infrastructure
- [ ] **Entity 순수성**: 외부 프레임워크(ORM, Pydantic 등) 의존 없음
- [ ] **UseCase 인터페이스**: 구체 Repository가 아닌 추상 인터페이스 사용
- [ ] **Controller 책임**: 비즈니스 로직 없음, 요청/응답 변환만
- [ ] **테스트 용이성**: Mock으로 외부 의존성 대체 가능
- [ ] **DTO 분리**: 계층 간 데이터 전달에 DTO 사용

---

**마지막 업데이트**: 2026-01-09
