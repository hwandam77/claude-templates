# Clean Architecture 템플릿 활용 예시

**목적**: 각 템플릿의 실제 프로젝트 적용 사례와 활용 방법 안내

---

## 목차
1. [시나리오별 템플릿 활용](#시나리오별-템플릿-활용)
2. [프로젝트 초기화](#1-프로젝트-초기화)
3. [기능 개발](#2-기능-개발)
4. [테스트 작성](#3-테스트-작성)
5. [보안 검토](#4-보안-검토)
6. [운영 준비](#5-운영-준비)
7. [문서화](#6-문서화)
8. [고급 패턴](#7-고급-패턴)

---

## 시나리오별 템플릿 활용

```
┌─────────────────────────────────────────────────────────────────┐
│                    프로젝트 라이프사이클                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  [1. 초기화]     [2. 설계]      [3. 개발]      [4. 운영]        │
│       │              │              │              │            │
│       ▼              ▼              ▼              ▼            │
│  ┌─────────┐   ┌──────────┐   ┌──────────┐   ┌──────────┐      │
│  │checklist│   │decision- │   │implement-│   │monitoring│      │
│  │   .md   │   │adr-v2.md │   │ation.md  │   │-logging  │      │
│  └─────────┘   └──────────┘   │testing.md│   │   .md    │      │
│                               │security- │   └──────────┘      │
│                               │checklist │                      │
│                               └──────────┘                      │
│                                                                  │
│  [고급 패턴]                                                     │
│  ┌──────────┐   ┌──────────┐                                   │
│  │cqrs-     │   │event-    │                                   │
│  │pattern.md│   │sourcing  │                                   │
│  └──────────┘   │   .md    │                                   │
│                 └──────────┘                                    │
└─────────────────────────────────────────────────────────────────┘
```

---

## 1. 프로젝트 초기화

### 📋 사용 템플릿
- `project-setup/checklist.md`
- `workflow/phase-management.md`

### 시나리오: 새 마이크로서비스 프로젝트 시작

```bash
# 1. 프로젝트 디렉토리 생성
mkdir my-order-service && cd my-order-service

# 2. 기본 구조 생성 (checklist.md 참조)
mkdir -p src/{domain/{entities,value_objects,events},application/{use_cases,ports,dto},infrastructure/{persistence,web,external}}
mkdir -p tests/{unit,integration,e2e}
mkdir -p Docs/{planning,completion,decision,troubleshooting}
```

### 적용 예시: 디렉토리 구조

```
my-order-service/
├── src/
│   ├── domain/                    # 핵심 비즈니스 로직
│   │   ├── entities/
│   │   │   └── order.py          # Order Aggregate
│   │   ├── value_objects/
│   │   │   ├── money.py
│   │   │   └── order_id.py
│   │   └── events/
│   │       └── order_events.py   # Domain Events
│   │
│   ├── application/               # Use Cases
│   │   ├── use_cases/
│   │   │   ├── create_order.py
│   │   │   └── confirm_order.py
│   │   ├── ports/                # 추상 인터페이스
│   │   │   ├── order_repository.py
│   │   │   └── payment_gateway.py
│   │   └── dto/
│   │       └── order_dto.py
│   │
│   └── infrastructure/            # 외부 연동
│       ├── persistence/
│       │   └── postgres_order_repo.py
│       ├── web/
│       │   └── order_controller.py
│       └── external/
│           └── stripe_payment.py
│
├── tests/
│   ├── unit/
│   ├── integration/
│   └── e2e/
│
├── Docs/
│   ├── planning/
│   ├── completion/
│   └── decision/
│
├── pyproject.toml
└── README.md
```

### Phase 시작 문서 작성

```markdown
# Order Service Phase 1: 기본 주문 기능 - Planning

**Date**: 2026-01-09
**Status**: Planning 📋

## 1. Overview
### 1.1 Objectives
- 주문 생성 API 구현
- 주문 상태 조회 API 구현
- PostgreSQL 저장소 연동

### 1.2 Scope
**In Scope**:
- CreateOrder Use Case
- GetOrder Use Case
- Order Aggregate

**Out of Scope**:
- 결제 연동 (Phase 2)
- 배송 추적 (Phase 3)

## 2. Task Breakdown
| Task | Description | Priority |
|------|-------------|----------|
| T1 | Order Entity 정의 | P0 |
| T2 | OrderRepository Port 정의 | P0 |
| T3 | CreateOrder Use Case 구현 | P0 |
| T4 | PostgreSQL Repository 구현 | P1 |
| T5 | FastAPI Controller 구현 | P1 |

## 3. Success Criteria
- [ ] 주문 생성 API 정상 동작
- [ ] 단위 테스트 커버리지 85% 이상
- [ ] API 응답 시간 < 200ms
```

---

## 2. 기능 개발

### 📋 사용 템플릿
- `clean-architecture/implementation.md`
- `documentation/decision-adr-v2.md`

### 시나리오: 주문 생성 기능 구현

#### Step 1: Domain Entity 정의

```python
# src/domain/entities/order.py
from dataclasses import dataclass, field
from datetime import datetime
from typing import List
from enum import Enum
from domain.value_objects.money import Money
from domain.value_objects.order_id import OrderId
from domain.events.order_events import OrderCreated

class OrderStatus(Enum):
    DRAFT = "draft"
    CONFIRMED = "confirmed"
    PAID = "paid"
    SHIPPED = "shipped"
    CANCELLED = "cancelled"

@dataclass
class OrderItem:
    product_id: str
    quantity: int
    unit_price: Money

    @property
    def subtotal(self) -> Money:
        return self.unit_price * self.quantity

@dataclass
class Order:
    """Order Aggregate Root"""
    id: OrderId
    customer_id: str
    items: List[OrderItem] = field(default_factory=list)
    status: OrderStatus = OrderStatus.DRAFT
    created_at: datetime = field(default_factory=datetime.utcnow)
    _events: List = field(default_factory=list, repr=False)

    @classmethod
    def create(cls, customer_id: str, items: List[dict]) -> "Order":
        """Factory method for creating new order"""
        order_items = [
            OrderItem(
                product_id=item["product_id"],
                quantity=item["quantity"],
                unit_price=Money(item["price"])
            )
            for item in items
        ]

        order = cls(
            id=OrderId.generate(),
            customer_id=customer_id,
            items=order_items
        )

        # Domain Event 발행
        order._events.append(OrderCreated(
            order_id=str(order.id),
            customer_id=customer_id,
            total_amount=order.total.amount
        ))

        return order

    @property
    def total(self) -> Money:
        return sum((item.subtotal for item in self.items), Money(0))

    def confirm(self) -> None:
        if self.status != OrderStatus.DRAFT:
            raise ValueError("Only draft orders can be confirmed")
        if not self.items:
            raise ValueError("Cannot confirm empty order")
        self.status = OrderStatus.CONFIRMED

    def collect_events(self) -> List:
        events = self._events.copy()
        self._events.clear()
        return events
```

#### Step 2: Port (Interface) 정의

```python
# src/application/ports/order_repository.py
from abc import ABC, abstractmethod
from typing import Optional
from domain.entities.order import Order
from domain.value_objects.order_id import OrderId

class OrderRepository(ABC):
    """Order Repository 추상 인터페이스 (Port)"""

    @abstractmethod
    def save(self, order: Order) -> None:
        """주문 저장"""
        pass

    @abstractmethod
    def find_by_id(self, order_id: OrderId) -> Optional[Order]:
        """ID로 주문 조회"""
        pass

    @abstractmethod
    def find_by_customer(self, customer_id: str) -> List[Order]:
        """고객별 주문 목록 조회"""
        pass
```

#### Step 3: Use Case 구현

```python
# src/application/use_cases/create_order.py
from dataclasses import dataclass
from typing import List
from application.ports.order_repository import OrderRepository
from application.ports.event_publisher import EventPublisher
from domain.entities.order import Order

@dataclass
class CreateOrderCommand:
    customer_id: str
    items: List[dict]  # [{"product_id": "...", "quantity": 1, "price": 100}]

@dataclass
class CreateOrderResult:
    order_id: str
    total_amount: float
    status: str

class CreateOrderUseCase:
    """주문 생성 Use Case"""

    def __init__(
        self,
        order_repository: OrderRepository,
        event_publisher: EventPublisher
    ):
        self._order_repository = order_repository
        self._event_publisher = event_publisher

    def execute(self, command: CreateOrderCommand) -> CreateOrderResult:
        # 1. Order Aggregate 생성
        order = Order.create(
            customer_id=command.customer_id,
            items=command.items
        )

        # 2. 저장
        self._order_repository.save(order)

        # 3. Domain Events 발행
        events = order.collect_events()
        for event in events:
            self._event_publisher.publish(event)

        # 4. 결과 반환
        return CreateOrderResult(
            order_id=str(order.id),
            total_amount=order.total.amount,
            status=order.status.value
        )
```

#### Step 4: Infrastructure 구현

```python
# src/infrastructure/persistence/postgres_order_repository.py
from typing import Optional, List
from sqlalchemy.orm import Session
from application.ports.order_repository import OrderRepository
from domain.entities.order import Order, OrderItem, OrderStatus
from domain.value_objects.order_id import OrderId
from domain.value_objects.money import Money

class PostgresOrderRepository(OrderRepository):
    """PostgreSQL Order Repository 구현 (Adapter)"""

    def __init__(self, session: Session):
        self._session = session

    def save(self, order: Order) -> None:
        model = OrderModel(
            id=str(order.id),
            customer_id=order.customer_id,
            status=order.status.value,
            created_at=order.created_at,
            items=[
                OrderItemModel(
                    product_id=item.product_id,
                    quantity=item.quantity,
                    unit_price=item.unit_price.amount
                )
                for item in order.items
            ]
        )
        self._session.merge(model)
        self._session.commit()

    def find_by_id(self, order_id: OrderId) -> Optional[Order]:
        model = self._session.query(OrderModel).get(str(order_id))
        if model is None:
            return None
        return self._to_entity(model)

    def find_by_customer(self, customer_id: str) -> List[Order]:
        models = self._session.query(OrderModel).filter_by(
            customer_id=customer_id
        ).all()
        return [self._to_entity(m) for m in models]

    def _to_entity(self, model: OrderModel) -> Order:
        return Order(
            id=OrderId(model.id),
            customer_id=model.customer_id,
            status=OrderStatus(model.status),
            created_at=model.created_at,
            items=[
                OrderItem(
                    product_id=item.product_id,
                    quantity=item.quantity,
                    unit_price=Money(item.unit_price)
                )
                for item in model.items
            ]
        )
```

#### Step 5: ADR 작성 (중요 결정 시)

```markdown
# ADR-001: Order Aggregate 설계

**Date**: 2026-01-09
**Status**: Accepted
**Confidence**: High (90%)

## Context
주문 도메인에서 일관성 경계와 트랜잭션 범위를 정의해야 함

## Decision
Order를 Aggregate Root로 설계하고 OrderItem을 내부 Entity로 포함

## Options Considered
| Option | Pros | Cons |
|--------|------|------|
| **Order as Aggregate** | 일관성 보장, 단순한 트랜잭션 | 대량 항목 시 성능 |
| Order + Item 분리 | 유연한 확장 | 복잡한 일관성 관리 |

## Consequences
- Good: 주문 생성/수정의 원자성 보장
- Bad: 1000개 이상 항목 시 성능 검토 필요

## Review Date
2026-02-09 (1개월 후 검토)
```

---

## 3. 테스트 작성

### 📋 사용 템플릿
- `clean-architecture/testing.md`

### 시나리오: 주문 생성 기능 테스트

#### Domain Layer 테스트 (95% 커버리지 목표)

```python
# tests/unit/domain/test_order.py
import pytest
from domain.entities.order import Order, OrderStatus
from domain.events.order_events import OrderCreated

class TestOrder:
    """Order Aggregate 단위 테스트"""

    def test_create_order_with_items(self):
        # Given
        items = [
            {"product_id": "PROD-001", "quantity": 2, "price": 100},
            {"product_id": "PROD-002", "quantity": 1, "price": 200},
        ]

        # When
        order = Order.create(customer_id="CUST-001", items=items)

        # Then
        assert order.customer_id == "CUST-001"
        assert len(order.items) == 2
        assert order.total.amount == 400  # (2*100) + (1*200)
        assert order.status == OrderStatus.DRAFT

    def test_create_order_emits_event(self):
        # Given
        items = [{"product_id": "PROD-001", "quantity": 1, "price": 100}]

        # When
        order = Order.create(customer_id="CUST-001", items=items)
        events = order.collect_events()

        # Then
        assert len(events) == 1
        assert isinstance(events[0], OrderCreated)
        assert events[0].customer_id == "CUST-001"
        assert events[0].total_amount == 100

    def test_confirm_draft_order_succeeds(self):
        # Given
        order = Order.create(
            customer_id="CUST-001",
            items=[{"product_id": "PROD-001", "quantity": 1, "price": 100}]
        )

        # When
        order.confirm()

        # Then
        assert order.status == OrderStatus.CONFIRMED

    def test_confirm_empty_order_fails(self):
        # Given
        order = Order.create(customer_id="CUST-001", items=[])

        # When/Then
        with pytest.raises(ValueError, match="Cannot confirm empty order"):
            order.confirm()

    def test_confirm_non_draft_order_fails(self):
        # Given
        order = Order.create(
            customer_id="CUST-001",
            items=[{"product_id": "PROD-001", "quantity": 1, "price": 100}]
        )
        order.confirm()  # Now CONFIRMED

        # When/Then
        with pytest.raises(ValueError, match="Only draft orders"):
            order.confirm()
```

#### Application Layer 테스트 (Fake Repository 사용)

```python
# tests/unit/application/test_create_order.py
import pytest
from application.use_cases.create_order import CreateOrderUseCase, CreateOrderCommand

class FakeOrderRepository:
    """테스트용 Fake Repository"""
    def __init__(self):
        self._orders = {}

    def save(self, order):
        self._orders[str(order.id)] = order

    def find_by_id(self, order_id):
        return self._orders.get(str(order_id))

    def find_by_customer(self, customer_id):
        return [o for o in self._orders.values() if o.customer_id == customer_id]

class FakeEventPublisher:
    """테스트용 Fake Event Publisher"""
    def __init__(self):
        self.published_events = []

    def publish(self, event):
        self.published_events.append(event)

class TestCreateOrderUseCase:
    @pytest.fixture
    def use_case(self):
        return CreateOrderUseCase(
            order_repository=FakeOrderRepository(),
            event_publisher=FakeEventPublisher()
        )

    def test_create_order_returns_order_id(self, use_case):
        # Given
        command = CreateOrderCommand(
            customer_id="CUST-001",
            items=[{"product_id": "PROD-001", "quantity": 2, "price": 150}]
        )

        # When
        result = use_case.execute(command)

        # Then
        assert result.order_id is not None
        assert result.total_amount == 300
        assert result.status == "draft"

    def test_create_order_publishes_event(self):
        # Given
        repository = FakeOrderRepository()
        publisher = FakeEventPublisher()
        use_case = CreateOrderUseCase(repository, publisher)

        command = CreateOrderCommand(
            customer_id="CUST-001",
            items=[{"product_id": "PROD-001", "quantity": 1, "price": 100}]
        )

        # When
        use_case.execute(command)

        # Then
        assert len(publisher.published_events) == 1
        assert publisher.published_events[0].customer_id == "CUST-001"
```

#### Integration 테스트 (실제 DB 사용)

```python
# tests/integration/test_order_repository.py
import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from infrastructure.persistence.postgres_order_repository import PostgresOrderRepository
from domain.entities.order import Order

@pytest.fixture
def db_session():
    engine = create_engine("postgresql://test:test@localhost:5432/test_db")
    Session = sessionmaker(bind=engine)
    session = Session()
    yield session
    session.rollback()
    session.close()

class TestPostgresOrderRepository:
    def test_save_and_find_order(self, db_session):
        # Given
        repository = PostgresOrderRepository(db_session)
        order = Order.create(
            customer_id="CUST-001",
            items=[{"product_id": "PROD-001", "quantity": 1, "price": 100}]
        )

        # When
        repository.save(order)
        found = repository.find_by_id(order.id)

        # Then
        assert found is not None
        assert found.customer_id == "CUST-001"
        assert found.total.amount == 100
```

---

## 4. 보안 검토

### 📋 사용 템플릿
- `clean-architecture/security-checklist.md`

### 시나리오: API 보안 검토

#### 체크리스트 적용

```python
# src/infrastructure/web/order_controller.py
from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPBearer
from pydantic import BaseModel, validator
from typing import List
import re

router = APIRouter(prefix="/orders", tags=["orders"])
security = HTTPBearer()

# ✅ A03 Injection 방어: Pydantic 입력 검증
class CreateOrderRequest(BaseModel):
    customer_id: str
    items: List[dict]

    @validator("customer_id")
    def validate_customer_id(cls, v):
        if not re.match(r"^[A-Z]{4}-\d{6}$", v):
            raise ValueError("Invalid customer ID format")
        return v

    @validator("items")
    def validate_items(cls, v):
        if not v:
            raise ValueError("At least one item required")
        if len(v) > 100:
            raise ValueError("Maximum 100 items allowed")
        return v

# ✅ A01 Broken Access Control: 리소스 소유권 검증
async def verify_order_ownership(
    order_id: str,
    current_user: User = Depends(get_current_user),
    order_repo: OrderRepository = Depends(get_order_repository)
):
    order = order_repo.find_by_id(OrderId(order_id))
    if order is None:
        raise HTTPException(status_code=404, detail="Order not found")
    if order.customer_id != current_user.id:
        raise HTTPException(status_code=403, detail="Access denied")
    return order

@router.post("/", status_code=status.HTTP_201_CREATED)
async def create_order(
    request: CreateOrderRequest,
    current_user: User = Depends(get_current_user),  # ✅ 인증 필수
    use_case: CreateOrderUseCase = Depends(get_create_order_use_case)
):
    """주문 생성 API"""
    # ✅ A01: 자신의 주문만 생성 가능
    if request.customer_id != current_user.id:
        raise HTTPException(status_code=403, detail="Cannot create order for other customer")

    command = CreateOrderCommand(
        customer_id=request.customer_id,
        items=request.items
    )
    result = use_case.execute(command)

    return {"order_id": result.order_id, "total": result.total_amount}

@router.get("/{order_id}")
async def get_order(
    order: Order = Depends(verify_order_ownership)  # ✅ 소유권 검증
):
    """주문 조회 API"""
    return OrderResponse.from_entity(order)
```

#### Rate Limiting 적용

```python
# src/infrastructure/web/middleware/rate_limit.py
from fastapi import Request, HTTPException
from slowapi import Limiter
from slowapi.util import get_remote_address

limiter = Limiter(key_func=get_remote_address)

# ✅ A05 Security Misconfiguration: Rate Limiting
@router.post("/", status_code=status.HTTP_201_CREATED)
@limiter.limit("10/minute")  # 분당 10회 제한
async def create_order(request: Request, ...):
    ...
```

#### 민감 정보 로깅 방지

```python
# src/infrastructure/logging/sanitizer.py
import re

SENSITIVE_PATTERNS = {
    "card_number": re.compile(r"\b\d{4}[-\s]?\d{4}[-\s]?\d{4}[-\s]?\d{4}\b"),
    "email": re.compile(r"[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}"),
}

def sanitize_log_data(data: dict) -> dict:
    """로그 데이터에서 민감 정보 마스킹"""
    sanitized = {}
    for key, value in data.items():
        if isinstance(value, str):
            for pattern_name, pattern in SENSITIVE_PATTERNS.items():
                value = pattern.sub(f"[REDACTED:{pattern_name.upper()}]", value)
        sanitized[key] = value
    return sanitized

# 사용 예시
logger.info("Order created", **sanitize_log_data({
    "order_id": order.id,
    "customer_email": "user@example.com",  # → [REDACTED:EMAIL]
}))
```

---

## 5. 운영 준비

### 📋 사용 템플릿
- `clean-architecture/monitoring-logging.md`

### 시나리오: Observability 설정

#### 구조화된 로깅 설정

```python
# src/infrastructure/logging/config.py
import structlog

def configure_logging(service_name: str, environment: str):
    """Structlog 설정"""
    structlog.configure(
        processors=[
            structlog.contextvars.merge_contextvars,
            structlog.stdlib.add_log_level,
            structlog.processors.TimeStamper(fmt="iso"),
            structlog.processors.StackInfoRenderer(),
            add_service_context(service_name, environment),
            mask_sensitive_data,
            structlog.processors.JSONRenderer(),
        ],
        wrapper_class=structlog.make_filtering_bound_logger(logging.INFO),
        context_class=dict,
        logger_factory=structlog.PrintLoggerFactory(),
    )

def add_service_context(service_name: str, environment: str):
    def processor(logger, method_name, event_dict):
        event_dict["service"] = service_name
        event_dict["environment"] = environment
        return event_dict
    return processor
```

#### Prometheus 메트릭 설정

```python
# src/infrastructure/metrics/prometheus.py
from prometheus_client import Counter, Histogram, Gauge

# RED Metrics
http_requests_total = Counter(
    "http_requests_total",
    "Total HTTP requests",
    ["method", "path", "status_code"]
)

http_request_duration_seconds = Histogram(
    "http_request_duration_seconds",
    "HTTP request duration",
    ["method", "path"],
    buckets=[.01, .025, .05, .1, .25, .5, 1, 2.5, 5, 10]
)

# Business Metrics
orders_created_total = Counter(
    "orders_created_total",
    "Total orders created",
    ["customer_type"]
)

order_amount_histogram = Histogram(
    "order_amount",
    "Order amount distribution",
    buckets=[100, 500, 1000, 5000, 10000, 50000, 100000]
)

# 사용 예시
def record_order_created(order: Order):
    orders_created_total.labels(customer_type="regular").inc()
    order_amount_histogram.observe(order.total.amount)
```

#### Health Check 엔드포인트

```python
# src/infrastructure/web/health.py
from fastapi import APIRouter, Response
from enum import Enum

router = APIRouter(tags=["health"])

class HealthStatus(Enum):
    HEALTHY = "healthy"
    DEGRADED = "degraded"
    UNHEALTHY = "unhealthy"

@router.get("/health")
async def health_check(
    db_session = Depends(get_db_session),
    redis_client = Depends(get_redis_client)
):
    """종합 헬스 체크"""
    components = {}

    # DB 체크
    try:
        await db_session.execute("SELECT 1")
        components["database"] = {"status": "healthy"}
    except Exception as e:
        components["database"] = {"status": "unhealthy", "error": str(e)}

    # Redis 체크
    try:
        await redis_client.ping()
        components["redis"] = {"status": "healthy"}
    except Exception as e:
        components["redis"] = {"status": "unhealthy", "error": str(e)}

    # 전체 상태 결정
    overall = HealthStatus.HEALTHY
    if any(c["status"] == "unhealthy" for c in components.values()):
        overall = HealthStatus.UNHEALTHY

    status_code = 200 if overall == HealthStatus.HEALTHY else 503

    return Response(
        content=json.dumps({
            "status": overall.value,
            "components": components
        }),
        status_code=status_code,
        media_type="application/json"
    )

@router.get("/health/live")
async def liveness():
    """Kubernetes Liveness Probe"""
    return {"status": "alive"}

@router.get("/health/ready")
async def readiness(db = Depends(get_db_session)):
    """Kubernetes Readiness Probe"""
    try:
        await db.execute("SELECT 1")
        return {"status": "ready"}
    except:
        return Response(status_code=503)
```

---

## 6. 문서화

### 📋 사용 템플릿
- `documentation/troubleshooting.md`
- `workflow/phase-management.md`

### 시나리오: Phase 완료 보고서 작성

```markdown
# Order Service Phase 1: 기본 주문 기능 - Completion Report

**Date**: 2026-01-15
**Author**: Claude Code
**Status**: Completed ✅

## 1. Summary
주문 생성 및 조회 API를 Clean Architecture 기반으로 구현 완료.
PostgreSQL 연동 및 단위/통합 테스트 작성 완료.

## 2. Completed Items
- [x] Order Entity 및 Value Objects 정의
- [x] OrderRepository Port 정의
- [x] CreateOrder Use Case 구현
- [x] GetOrder Use Case 구현
- [x] PostgreSQL Repository 구현
- [x] FastAPI Controller 구현
- [x] 단위 테스트 (커버리지 92%)
- [x] 통합 테스트 (API 레벨)

## 3. Technical Details
### 3.1 Architecture
```
Controller → Use Case → Repository (Port)
                ↓              ↓
            Domain Entity   PostgreSQL (Adapter)
```

### 3.2 Files Changed
| File | Type | Description |
|------|------|-------------|
| `src/domain/entities/order.py` | New | Order Aggregate |
| `src/application/use_cases/create_order.py` | New | 주문 생성 Use Case |
| `src/infrastructure/persistence/postgres_order_repo.py` | New | Repository 구현 |
| `tests/unit/domain/test_order.py` | New | 단위 테스트 |

## 4. Metrics
| Metric | Target | Actual |
|--------|--------|--------|
| Test Coverage | 85% | 92% |
| API Response Time | < 200ms | 45ms (avg) |
| Code Review Issues | 0 critical | 0 |

## 5. Lessons Learned
### What Worked Well
- Domain-first 접근으로 비즈니스 로직 명확화
- Fake Repository로 빠른 단위 테스트

### What Could Be Improved
- Value Object 정의 초기에 더 신중하게

## 6. Next Steps
1. [ ] Phase 2: 결제 연동
2. [ ] Phase 3: 배송 추적

---
**KB Sync Status**: ✅ Uploaded
**Document ID**: DOC-ORDER-PHASE1-001
```

### 시나리오: 장애 해결 기록

```markdown
# Troubleshooting: 주문 생성 시 DB Connection Timeout

**Date**: 2026-01-20
**Severity**: High
**Status**: Resolved ✅

## 1. 문제 정의
### 증상
- 주문 생성 API 응답 시간 > 30초
- DB connection timeout 에러 발생

### 영향 범위
- 전체 주문 생성 기능 마비
- 약 500건의 실패 주문 발생

### 재현 방법
```bash
curl -X POST /api/orders -d '{"customer_id": "...", "items": [...]}'
# 30초 후 timeout 에러
```

## 2. 근본 원인 분석
### 5 Whys
1. **Why**: DB connection timeout 발생
2. **Why**: Connection pool 고갈
3. **Why**: Connection이 반환되지 않음
4. **Why**: Repository에서 session.close() 누락
5. **Why**: Context manager 미사용

### Root Cause
`PostgresOrderRepository.save()` 메서드에서 예외 발생 시
DB session이 반환되지 않아 connection pool 고갈

## 3. 해결책
### 임시 조치
```bash
# DB connection 수동 정리
psql -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE state = 'idle'"
```

### 영구 해결책
```python
# Before (문제 코드)
def save(self, order: Order) -> None:
    session = self._session_factory()
    session.add(order_model)
    session.commit()  # 예외 발생 시 session 미반환

# After (수정 코드)
def save(self, order: Order) -> None:
    with self._session_factory() as session:  # Context manager 사용
        session.add(order_model)
        session.commit()
```

## 4. 재발 방지
- [ ] 코드 리뷰 체크리스트에 "DB session 관리" 항목 추가
- [ ] Connection pool 모니터링 알림 설정 (사용률 > 80%)
- [ ] Integration 테스트에 connection leak 검증 추가

## 5. 타임라인
| 시간 | 이벤트 |
|------|--------|
| 10:00 | 장애 발생 |
| 10:05 | 알림 수신 |
| 10:15 | 원인 파악 |
| 10:30 | 임시 조치 완료 |
| 11:00 | 영구 수정 배포 |
| 11:15 | 정상화 확인 |

---
**KB Sync Status**: ✅ Uploaded
**Related ADR**: ADR-005 (DB Session 관리 정책)
```

---

## 7. 고급 패턴

### 📋 사용 템플릿
- `clean-architecture/cqrs-pattern.md`
- `clean-architecture/event-sourcing.md`

### 시나리오: CQRS 패턴 적용

#### Command/Query 분리

```python
# src/application/commands/create_order.py
@dataclass(frozen=True)
class CreateOrderCommand:
    customer_id: str
    items: List[dict]

class CreateOrderHandler:
    def __init__(self, order_repository: OrderRepository):
        self._repository = order_repository

    def handle(self, command: CreateOrderCommand) -> str:
        order = Order.create(command.customer_id, command.items)
        self._repository.save(order)
        return str(order.id)

# src/application/queries/get_order_list.py
@dataclass(frozen=True)
class GetOrderListQuery:
    customer_id: str
    limit: int = 10
    offset: int = 0

class GetOrderListHandler:
    def __init__(self, read_db_session):
        self._session = read_db_session

    def handle(self, query: GetOrderListQuery) -> List[OrderSummaryDTO]:
        # Read Model에서 직접 조회 (denormalized)
        rows = self._session.execute("""
            SELECT order_id, total_amount, status, created_at
            FROM order_summaries
            WHERE customer_id = :customer_id
            ORDER BY created_at DESC
            LIMIT :limit OFFSET :offset
        """, {
            "customer_id": query.customer_id,
            "limit": query.limit,
            "offset": query.offset
        })
        return [OrderSummaryDTO(**row) for row in rows]
```

#### Command Bus / Query Bus

```python
# src/application/bus.py
class CommandBus:
    def __init__(self):
        self._handlers = {}

    def register(self, command_type, handler):
        self._handlers[command_type] = handler

    def dispatch(self, command):
        handler = self._handlers.get(type(command))
        if handler is None:
            raise ValueError(f"No handler for {type(command)}")
        return handler.handle(command)

class QueryBus:
    def __init__(self):
        self._handlers = {}

    def register(self, query_type, handler):
        self._handlers[query_type] = handler

    def query(self, query):
        handler = self._handlers.get(type(query))
        if handler is None:
            raise ValueError(f"No handler for {type(query)}")
        return handler.handle(query)

# 사용 예시
command_bus = CommandBus()
command_bus.register(CreateOrderCommand, CreateOrderHandler(order_repo))

query_bus = QueryBus()
query_bus.register(GetOrderListQuery, GetOrderListHandler(read_session))

# Controller에서
@router.post("/orders")
async def create_order(request: CreateOrderRequest):
    order_id = command_bus.dispatch(CreateOrderCommand(
        customer_id=request.customer_id,
        items=request.items
    ))
    return {"order_id": order_id}

@router.get("/orders")
async def list_orders(customer_id: str, limit: int = 10):
    orders = query_bus.query(GetOrderListQuery(
        customer_id=customer_id,
        limit=limit
    ))
    return {"orders": orders}
```

### 시나리오: Event Sourcing 적용

```python
# src/domain/aggregates/order.py (Event Sourced)
class Order(EventSourcedAggregate):
    def __init__(self):
        super().__init__()
        self._customer_id = None
        self._items = []
        self._status = None

    @classmethod
    def create(cls, order_id: str, customer_id: str, items: List[dict]) -> "Order":
        order = cls()
        order.apply(OrderCreated(
            order_id=order_id,
            customer_id=customer_id,
            items=items,
            total_amount=sum(i["quantity"] * i["price"] for i in items)
        ))
        return order

    def confirm(self):
        if self._status != OrderStatus.DRAFT:
            raise ValueError("Only draft orders can be confirmed")
        self.apply(OrderConfirmed(order_id=self._id))

    # Event Handlers
    def _on_order_created(self, event: OrderCreated):
        self._id = event.order_id
        self._customer_id = event.customer_id
        self._items = event.items
        self._status = OrderStatus.DRAFT

    def _on_order_confirmed(self, event: OrderConfirmed):
        self._status = OrderStatus.CONFIRMED

# src/infrastructure/persistence/event_store_order_repo.py
class EventStoreOrderRepository:
    def __init__(self, event_store: EventStore, event_publisher: EventPublisher):
        self._event_store = event_store
        self._event_publisher = event_publisher

    def save(self, order: Order):
        events = order.get_uncommitted_events()
        self._event_store.append(
            aggregate_id=order.id,
            aggregate_type="Order",
            events=events,
            expected_version=order.version
        )
        for event in events:
            self._event_publisher.publish(event)
        order.mark_changes_as_committed()

    def get(self, order_id: str) -> Optional[Order]:
        stream = self._event_store.load(order_id, "Order")
        if stream.is_empty:
            return None
        order = Order()
        order.load_from_history(stream.events)
        return order
```

---

## Quick Reference

### 템플릿 선택 가이드

| 상황 | 사용 템플릿 |
|------|------------|
| 프로젝트 시작 | `checklist.md` → `phase-management.md` |
| 기능 개발 | `implementation.md` |
| 중요 결정 | `decision-adr-v2.md` |
| 테스트 작성 | `testing.md` |
| 보안 검토 | `security-checklist.md` |
| 운영 준비 | `monitoring-logging.md` |
| 장애 해결 | `troubleshooting.md` |
| 복잡한 조회 | `cqrs-pattern.md` |
| 감사 추적 필요 | `event-sourcing.md` |

### KB 검색 예시

```bash
# 의존성 역전 구현 방법
curl -X POST 'http://10.5.5.10:8711/api/search' \
  -d '{"question": "Clean Architecture 의존성 역전 Port Adapter", "max_docs": 5}'

# OWASP 보안 체크
curl -X POST 'http://10.5.5.10:8711/api/search' \
  -d '{"question": "OWASP SQL Injection 방어", "max_docs": 3}'

# 테스트 전략
curl -X POST 'http://10.5.5.10:8711/api/search' \
  -d '{"question": "Fake Repository Mock Factory 테스트", "max_docs": 3}'
```

---

**마지막 업데이트**: 2026-01-09
