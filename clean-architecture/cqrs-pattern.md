# CQRS 패턴 가이드

> Command Query Responsibility Segregation - 명령과 조회의 책임 분리

---

## CQRS 개요

### 정의

**CQRS (Command Query Responsibility Segregation)**는 데이터 변경(Command)과 데이터 조회(Query)를 분리하는 아키텍처 패턴입니다.

```
┌─────────────────────────────────────────────────────────────┐
│                      Traditional CRUD                        │
│                                                             │
│    Client ──▶ Service ──▶ Repository ──▶ Database          │
│              (Read & Write 혼합)                            │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                          CQRS                                │
│                                                             │
│              ┌──▶ Command Handler ──▶ Write DB             │
│    Client ──┤                                               │
│              └──▶ Query Handler ───▶ Read DB               │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### Command vs Query

| 구분 | Command | Query |
|------|---------|-------|
| **목적** | 상태 변경 | 데이터 조회 |
| **반환값** | 성공/실패 또는 ID | 데이터 |
| **부작용** | 있음 (Side Effect) | 없음 (Pure) |
| **멱등성** | 보통 아님 | 항상 멱등 |
| **예시** | CreateOrder, UpdateUser | GetOrderById, ListUsers |

### CQRS 적용 시점

**✅ 적합한 경우**:
- 읽기/쓰기 비율이 극단적 (예: 읽기 90%, 쓰기 10%)
- 읽기와 쓰기의 스케일링 요구사항이 다름
- 복잡한 도메인 로직 (DDD와 함께)
- 이벤트 소싱 적용 시
- 다양한 읽기 최적화 필요 (캐시, 검색 엔진, 리포트)

**❌ 부적합한 경우**:
- 단순 CRUD 애플리케이션
- 작은 팀, 빠른 개발 필요
- 읽기/쓰기 복잡도가 비슷함
- 강한 일관성 필수 (은행 잔액 등)

---

## CQRS 구현 레벨

### Level 1: 논리적 분리 (권장 시작점)

같은 데이터베이스, 같은 모델이지만 Command/Query 핸들러 분리

```python
# application/
├── commands/           # Command Handlers
│   ├── create_order.py
│   └── update_order.py
└── queries/            # Query Handlers
    ├── get_order.py
    └── list_orders.py
```

### Level 2: 모델 분리

같은 데이터베이스, 다른 모델 (Write Model vs Read Model)

```python
# Write Model (정규화)
class Order:
    id: str
    user_id: str
    status: OrderStatus
    items: List[OrderItem]

# Read Model (비정규화, 조회 최적화)
class OrderReadModel:
    id: str
    user_name: str          # 조인 없이 바로 조회
    item_count: int         # 미리 계산
    total_amount: Decimal   # 미리 계산
    status_label: str       # 상태 라벨
```

### Level 3: 물리적 분리

다른 데이터베이스 (Write DB → Event → Read DB)

```
Write Request ──▶ Command Handler ──▶ PostgreSQL (Write)
                         │
                         ▼
                   Domain Event
                         │
                         ▼
                  Event Handler ──▶ Elasticsearch (Read)
```

---

## Clean Architecture + CQRS 통합

### 디렉토리 구조

```
src/
├── domain/
│   ├── entities/
│   │   └── order.py              # Write Model (Aggregate)
│   ├── events/
│   │   └── order_events.py       # Domain Events
│   └── value_objects/
│       └── money.py
│
├── application/
│   ├── commands/                 # Command Handlers
│   │   ├── __init__.py
│   │   ├── base.py               # Command 기본 클래스
│   │   ├── create_order.py
│   │   ├── confirm_order.py
│   │   └── cancel_order.py
│   │
│   ├── queries/                  # Query Handlers
│   │   ├── __init__.py
│   │   ├── base.py               # Query 기본 클래스
│   │   ├── get_order.py
│   │   ├── list_orders.py
│   │   └── get_order_summary.py
│   │
│   ├── interfaces/
│   │   ├── command_bus.py        # Command Bus 인터페이스
│   │   ├── query_bus.py          # Query Bus 인터페이스
│   │   └── repositories.py       # Repository 인터페이스
│   │
│   └── read_models/              # Read Models (Query용)
│       ├── order_read_model.py
│       └── order_summary.py
│
├── infrastructure/
│   ├── persistence/
│   │   ├── write/                # Write Repository
│   │   │   └── order_repository.py
│   │   └── read/                 # Read Repository
│   │       └── order_query_repository.py
│   │
│   ├── bus/
│   │   ├── command_bus.py        # Command Bus 구현
│   │   └── query_bus.py          # Query Bus 구현
│   │
│   └── web/
│       └── controllers/
│           └── order_controller.py
│
└── main.py
```

---

## 구현 상세

### 1. Command 기본 구조

```python
# application/commands/base.py
from abc import ABC, abstractmethod
from dataclasses import dataclass
from typing import TypeVar, Generic

@dataclass(frozen=True)
class Command:
    """Command 기본 클래스 - 불변 데이터"""
    pass

T = TypeVar('T')

class CommandHandler(ABC, Generic[T]):
    """Command Handler 기본 클래스"""

    @abstractmethod
    def handle(self, command: Command) -> T:
        """Command 처리 - 상태 변경 수행"""
        pass
```

```python
# application/commands/create_order.py
from dataclasses import dataclass
from typing import List
from decimal import Decimal
from application.commands.base import Command, CommandHandler
from application.interfaces.repositories import OrderRepository, UserRepository
from domain.entities.order import Order, OrderItem
from domain.events.order_events import OrderCreatedEvent
from domain.exceptions import UserNotFoundError

@dataclass(frozen=True)
class CreateOrderCommand(Command):
    """주문 생성 Command"""
    user_id: str
    items: List[dict]  # [{"product_id": "...", "quantity": 1, "price": "10000"}]

@dataclass
class CreateOrderResult:
    """주문 생성 결과"""
    order_id: str
    total_amount: Decimal

class CreateOrderHandler(CommandHandler[CreateOrderResult]):
    """주문 생성 Handler"""

    def __init__(
        self,
        order_repo: OrderRepository,
        user_repo: UserRepository,
        event_publisher: EventPublisher
    ):
        self.order_repo = order_repo
        self.user_repo = user_repo
        self.event_publisher = event_publisher

    def handle(self, command: CreateOrderCommand) -> CreateOrderResult:
        # 1. 사용자 검증
        user = self.user_repo.find_by_id(command.user_id)
        if not user:
            raise UserNotFoundError(command.user_id)

        # 2. 도메인 엔티티 생성 (비즈니스 규칙 적용)
        order = Order(user_id=user.id)
        for item_data in command.items:
            order.add_item(OrderItem(
                product_id=item_data["product_id"],
                quantity=item_data["quantity"],
                price=Money(Decimal(item_data["price"]))
            ))

        # 3. 저장
        saved_order = self.order_repo.save(order)

        # 4. 도메인 이벤트 발행
        self.event_publisher.publish(
            OrderCreatedEvent(
                order_id=saved_order.id,
                user_id=saved_order.user_id,
                total_amount=saved_order.total_amount().amount
            )
        )

        # 5. 결과 반환 (최소한의 정보)
        return CreateOrderResult(
            order_id=saved_order.id,
            total_amount=saved_order.total_amount().amount
        )
```

```python
# application/commands/confirm_order.py
@dataclass(frozen=True)
class ConfirmOrderCommand(Command):
    """주문 확정 Command"""
    order_id: str
    confirmed_by: str  # 관리자 ID

class ConfirmOrderHandler(CommandHandler[None]):
    """주문 확정 Handler"""

    def __init__(self, order_repo: OrderRepository, event_publisher: EventPublisher):
        self.order_repo = order_repo
        self.event_publisher = event_publisher

    def handle(self, command: ConfirmOrderCommand) -> None:
        # 1. 주문 조회
        order = self.order_repo.find_by_id(command.order_id)
        if not order:
            raise OrderNotFoundError(command.order_id)

        # 2. 도메인 로직 실행 (상태 전이 규칙 적용)
        order.confirm()

        # 3. 저장
        self.order_repo.save(order)

        # 4. 이벤트 발행
        self.event_publisher.publish(
            OrderConfirmedEvent(
                order_id=order.id,
                confirmed_by=command.confirmed_by,
                confirmed_at=datetime.utcnow()
            )
        )
```

### 2. Query 기본 구조

```python
# application/queries/base.py
from abc import ABC, abstractmethod
from dataclasses import dataclass
from typing import TypeVar, Generic, Optional

@dataclass(frozen=True)
class Query:
    """Query 기본 클래스"""
    pass

T = TypeVar('T')

class QueryHandler(ABC, Generic[T]):
    """Query Handler 기본 클래스"""

    @abstractmethod
    def handle(self, query: Query) -> T:
        """Query 처리 - 데이터 조회만 (부작용 없음)"""
        pass
```

```python
# application/queries/get_order.py
from dataclasses import dataclass
from typing import Optional
from application.queries.base import Query, QueryHandler
from application.read_models.order_read_model import OrderReadModel

@dataclass(frozen=True)
class GetOrderQuery(Query):
    """주문 상세 조회 Query"""
    order_id: str

class GetOrderHandler(QueryHandler[Optional[OrderReadModel]]):
    """주문 상세 조회 Handler"""

    def __init__(self, query_repo: OrderQueryRepository):
        self.query_repo = query_repo

    def handle(self, query: GetOrderQuery) -> Optional[OrderReadModel]:
        # Read Model 직접 조회 (조인, 계산 없이 바로 반환)
        return self.query_repo.find_by_id(query.order_id)
```

```python
# application/queries/list_orders.py
from dataclasses import dataclass
from typing import List, Optional
from application.queries.base import Query, QueryHandler
from application.read_models.order_read_model import OrderListItem

@dataclass(frozen=True)
class ListOrdersQuery(Query):
    """주문 목록 조회 Query"""
    user_id: Optional[str] = None
    status: Optional[str] = None
    page: int = 1
    page_size: int = 20

@dataclass
class ListOrdersResult:
    """주문 목록 결과"""
    items: List[OrderListItem]
    total_count: int
    page: int
    page_size: int
    has_next: bool

class ListOrdersHandler(QueryHandler[ListOrdersResult]):
    """주문 목록 조회 Handler"""

    def __init__(self, query_repo: OrderQueryRepository):
        self.query_repo = query_repo

    def handle(self, query: ListOrdersQuery) -> ListOrdersResult:
        # 최적화된 조회 (페이지네이션, 필터링)
        items, total = self.query_repo.list_orders(
            user_id=query.user_id,
            status=query.status,
            offset=(query.page - 1) * query.page_size,
            limit=query.page_size
        )

        return ListOrdersResult(
            items=items,
            total_count=total,
            page=query.page,
            page_size=query.page_size,
            has_next=query.page * query.page_size < total
        )
```

### 3. Read Model 정의

```python
# application/read_models/order_read_model.py
from dataclasses import dataclass
from datetime import datetime
from decimal import Decimal
from typing import List

@dataclass
class OrderItemReadModel:
    """주문 항목 Read Model"""
    product_id: str
    product_name: str      # 비정규화: 상품명 포함
    quantity: int
    unit_price: Decimal
    subtotal: Decimal      # 미리 계산

@dataclass
class OrderReadModel:
    """주문 상세 Read Model"""
    id: str
    user_id: str
    user_name: str             # 비정규화: 사용자명 포함
    user_email: str            # 비정규화
    status: str
    status_label: str          # 상태 라벨 (한글)
    items: List[OrderItemReadModel]
    item_count: int            # 항목 수
    total_amount: Decimal      # 총액 (미리 계산)
    created_at: datetime
    updated_at: datetime

    @property
    def can_cancel(self) -> bool:
        """취소 가능 여부 (UI 힌트)"""
        return self.status in ["pending", "confirmed"]

@dataclass
class OrderListItem:
    """주문 목록 항목 (요약)"""
    id: str
    user_name: str
    status_label: str
    item_count: int
    total_amount: Decimal
    created_at: datetime
```

### 4. Command Bus / Query Bus

```python
# application/interfaces/command_bus.py
from abc import ABC, abstractmethod
from typing import TypeVar, Type
from application.commands.base import Command, CommandHandler

T = TypeVar('T')

class CommandBus(ABC):
    """Command Bus 인터페이스"""

    @abstractmethod
    def register(self, command_type: Type[Command], handler: CommandHandler) -> None:
        """Command Handler 등록"""
        pass

    @abstractmethod
    def dispatch(self, command: Command) -> T:
        """Command 디스패치 및 실행"""
        pass
```

```python
# infrastructure/bus/command_bus.py
from typing import Dict, Type, TypeVar
from application.interfaces.command_bus import CommandBus
from application.commands.base import Command, CommandHandler

T = TypeVar('T')

class InMemoryCommandBus(CommandBus):
    """메모리 기반 Command Bus 구현"""

    def __init__(self):
        self._handlers: Dict[Type[Command], CommandHandler] = {}

    def register(self, command_type: Type[Command], handler: CommandHandler) -> None:
        if command_type in self._handlers:
            raise ValueError(f"Handler already registered for {command_type}")
        self._handlers[command_type] = handler

    def dispatch(self, command: Command) -> T:
        command_type = type(command)
        handler = self._handlers.get(command_type)

        if not handler:
            raise ValueError(f"No handler registered for {command_type}")

        return handler.handle(command)
```

```python
# infrastructure/bus/query_bus.py
from typing import Dict, Type, TypeVar
from application.interfaces.query_bus import QueryBus
from application.queries.base import Query, QueryHandler

T = TypeVar('T')

class InMemoryQueryBus(QueryBus):
    """메모리 기반 Query Bus 구현"""

    def __init__(self):
        self._handlers: Dict[Type[Query], QueryHandler] = {}

    def register(self, query_type: Type[Query], handler: QueryHandler) -> None:
        if query_type in self._handlers:
            raise ValueError(f"Handler already registered for {query_type}")
        self._handlers[query_type] = handler

    def dispatch(self, query: Query) -> T:
        query_type = type(query)
        handler = self._handlers.get(query_type)

        if not handler:
            raise ValueError(f"No handler registered for {query_type}")

        return handler.handle(query)
```

### 5. Controller 통합

```python
# infrastructure/web/controllers/order_controller.py
from fastapi import APIRouter, Depends, HTTPException
from application.interfaces.command_bus import CommandBus
from application.interfaces.query_bus import QueryBus
from application.commands.create_order import CreateOrderCommand
from application.commands.confirm_order import ConfirmOrderCommand
from application.queries.get_order import GetOrderQuery
from application.queries.list_orders import ListOrdersQuery

router = APIRouter(prefix="/orders", tags=["orders"])

# === Commands (POST, PUT, DELETE) ===

@router.post("/", status_code=201)
def create_order(
    request: CreateOrderRequest,
    command_bus: CommandBus = Depends(get_command_bus),
    current_user: User = Depends(get_current_user)
):
    """주문 생성 (Command)"""
    command = CreateOrderCommand(
        user_id=current_user.id,
        items=request.items
    )
    result = command_bus.dispatch(command)
    return {"order_id": result.order_id, "total_amount": result.total_amount}

@router.post("/{order_id}/confirm", status_code=200)
def confirm_order(
    order_id: str,
    command_bus: CommandBus = Depends(get_command_bus),
    current_user: User = Depends(get_current_admin)
):
    """주문 확정 (Command)"""
    command = ConfirmOrderCommand(
        order_id=order_id,
        confirmed_by=current_user.id
    )
    command_bus.dispatch(command)
    return {"message": "Order confirmed"}

# === Queries (GET) ===

@router.get("/{order_id}")
def get_order(
    order_id: str,
    query_bus: QueryBus = Depends(get_query_bus)
):
    """주문 상세 조회 (Query)"""
    query = GetOrderQuery(order_id=order_id)
    result = query_bus.dispatch(query)

    if not result:
        raise HTTPException(status_code=404, detail="Order not found")

    return result

@router.get("/")
def list_orders(
    user_id: str = None,
    status: str = None,
    page: int = 1,
    page_size: int = 20,
    query_bus: QueryBus = Depends(get_query_bus)
):
    """주문 목록 조회 (Query)"""
    query = ListOrdersQuery(
        user_id=user_id,
        status=status,
        page=page,
        page_size=page_size
    )
    return query_bus.dispatch(query)
```

### 6. 의존성 주입 설정

```python
# main.py
from fastapi import FastAPI
from infrastructure.bus.command_bus import InMemoryCommandBus
from infrastructure.bus.query_bus import InMemoryQueryBus
from application.commands.create_order import CreateOrderCommand, CreateOrderHandler
from application.commands.confirm_order import ConfirmOrderCommand, ConfirmOrderHandler
from application.queries.get_order import GetOrderQuery, GetOrderHandler
from application.queries.list_orders import ListOrdersQuery, ListOrdersHandler

app = FastAPI()

# Command Bus 설정
command_bus = InMemoryCommandBus()
command_bus.register(CreateOrderCommand, CreateOrderHandler(
    order_repo=order_repo,
    user_repo=user_repo,
    event_publisher=event_publisher
))
command_bus.register(ConfirmOrderCommand, ConfirmOrderHandler(
    order_repo=order_repo,
    event_publisher=event_publisher
))

# Query Bus 설정
query_bus = InMemoryQueryBus()
query_bus.register(GetOrderQuery, GetOrderHandler(query_repo=order_query_repo))
query_bus.register(ListOrdersQuery, ListOrdersHandler(query_repo=order_query_repo))

# 의존성 주입
def get_command_bus() -> CommandBus:
    return command_bus

def get_query_bus() -> QueryBus:
    return query_bus
```

---

## Read Model 동기화

### 이벤트 기반 동기화 (권장)

```python
# domain/events/order_events.py
from dataclasses import dataclass
from datetime import datetime
from decimal import Decimal

@dataclass(frozen=True)
class DomainEvent:
    """도메인 이벤트 기본 클래스"""
    occurred_at: datetime = None

    def __post_init__(self):
        if self.occurred_at is None:
            object.__setattr__(self, 'occurred_at', datetime.utcnow())

@dataclass(frozen=True)
class OrderCreatedEvent(DomainEvent):
    order_id: str
    user_id: str
    total_amount: Decimal

@dataclass(frozen=True)
class OrderConfirmedEvent(DomainEvent):
    order_id: str
    confirmed_by: str
    confirmed_at: datetime

@dataclass(frozen=True)
class OrderCancelledEvent(DomainEvent):
    order_id: str
    cancelled_by: str
    reason: str
```

```python
# infrastructure/projections/order_projection.py
from application.read_models.order_read_model import OrderReadModel
from domain.events.order_events import (
    OrderCreatedEvent,
    OrderConfirmedEvent,
    OrderCancelledEvent
)

class OrderProjection:
    """주문 Read Model 프로젝션 (이벤트 → Read Model)"""

    def __init__(self, read_repo: OrderReadRepository, user_repo: UserRepository):
        self.read_repo = read_repo
        self.user_repo = user_repo

    def on_order_created(self, event: OrderCreatedEvent):
        """주문 생성 이벤트 처리"""
        user = self.user_repo.find_by_id(event.user_id)

        read_model = OrderReadModel(
            id=event.order_id,
            user_id=event.user_id,
            user_name=user.name,
            user_email=user.email,
            status="pending",
            status_label="주문 대기",
            items=[],  # 별도 조회 또는 이벤트에 포함
            item_count=0,
            total_amount=event.total_amount,
            created_at=event.occurred_at,
            updated_at=event.occurred_at
        )
        self.read_repo.save(read_model)

    def on_order_confirmed(self, event: OrderConfirmedEvent):
        """주문 확정 이벤트 처리"""
        read_model = self.read_repo.find_by_id(event.order_id)
        if read_model:
            read_model.status = "confirmed"
            read_model.status_label = "주문 확정"
            read_model.updated_at = event.confirmed_at
            self.read_repo.save(read_model)

    def on_order_cancelled(self, event: OrderCancelledEvent):
        """주문 취소 이벤트 처리"""
        read_model = self.read_repo.find_by_id(event.order_id)
        if read_model:
            read_model.status = "cancelled"
            read_model.status_label = "주문 취소"
            read_model.updated_at = event.occurred_at
            self.read_repo.save(read_model)
```

```python
# infrastructure/event_handlers/order_event_handler.py
from infrastructure.projections.order_projection import OrderProjection
from domain.events.order_events import (
    OrderCreatedEvent,
    OrderConfirmedEvent,
    OrderCancelledEvent
)

class OrderEventHandler:
    """주문 이벤트 핸들러 (이벤트 구독)"""

    def __init__(self, projection: OrderProjection):
        self.projection = projection

    def handle(self, event):
        """이벤트 타입별 처리"""
        handlers = {
            OrderCreatedEvent: self.projection.on_order_created,
            OrderConfirmedEvent: self.projection.on_order_confirmed,
            OrderCancelledEvent: self.projection.on_order_cancelled,
        }

        handler = handlers.get(type(event))
        if handler:
            handler(event)
```

---

## CQRS 테스트 전략

### Command Handler 테스트

```python
# tests/unit/application/commands/test_create_order.py
import pytest
from unittest.mock import Mock
from application.commands.create_order import (
    CreateOrderCommand,
    CreateOrderHandler,
    CreateOrderResult
)
from domain.entities.user import User
from domain.exceptions import UserNotFoundError

class TestCreateOrderHandler:
    """CreateOrderHandler 단위 테스트"""

    @pytest.fixture
    def mock_order_repo(self):
        repo = Mock()
        repo.save.side_effect = lambda order: order
        return repo

    @pytest.fixture
    def mock_user_repo(self):
        return Mock()

    @pytest.fixture
    def mock_event_publisher(self):
        return Mock()

    @pytest.fixture
    def handler(self, mock_order_repo, mock_user_repo, mock_event_publisher):
        return CreateOrderHandler(
            order_repo=mock_order_repo,
            user_repo=mock_user_repo,
            event_publisher=mock_event_publisher
        )

    def test_create_order_success(self, handler, mock_user_repo, mock_event_publisher):
        """주문 생성 성공"""
        # Arrange
        mock_user_repo.find_by_id.return_value = User(
            id="user-1", name="홍길동", email="hong@example.com"
        )
        command = CreateOrderCommand(
            user_id="user-1",
            items=[{"product_id": "prod-1", "quantity": 2, "price": "10000"}]
        )

        # Act
        result = handler.handle(command)

        # Assert
        assert isinstance(result, CreateOrderResult)
        assert result.order_id is not None
        mock_event_publisher.publish.assert_called_once()

    def test_create_order_with_invalid_user(self, handler, mock_user_repo):
        """존재하지 않는 사용자"""
        # Arrange
        mock_user_repo.find_by_id.return_value = None
        command = CreateOrderCommand(user_id="invalid", items=[])

        # Act & Assert
        with pytest.raises(UserNotFoundError):
            handler.handle(command)
```

### Query Handler 테스트

```python
# tests/unit/application/queries/test_get_order.py
import pytest
from unittest.mock import Mock
from application.queries.get_order import GetOrderQuery, GetOrderHandler
from application.read_models.order_read_model import OrderReadModel

class TestGetOrderHandler:
    """GetOrderHandler 단위 테스트"""

    @pytest.fixture
    def mock_query_repo(self):
        return Mock()

    @pytest.fixture
    def handler(self, mock_query_repo):
        return GetOrderHandler(query_repo=mock_query_repo)

    def test_get_order_found(self, handler, mock_query_repo):
        """주문 조회 성공"""
        # Arrange
        mock_query_repo.find_by_id.return_value = OrderReadModel(
            id="order-1",
            user_id="user-1",
            user_name="홍길동",
            user_email="hong@example.com",
            status="pending",
            status_label="주문 대기",
            items=[],
            item_count=2,
            total_amount=Decimal("20000"),
            created_at=datetime.utcnow(),
            updated_at=datetime.utcnow()
        )
        query = GetOrderQuery(order_id="order-1")

        # Act
        result = handler.handle(query)

        # Assert
        assert result is not None
        assert result.id == "order-1"
        assert result.user_name == "홍길동"

    def test_get_order_not_found(self, handler, mock_query_repo):
        """주문 없음"""
        # Arrange
        mock_query_repo.find_by_id.return_value = None
        query = GetOrderQuery(order_id="nonexistent")

        # Act
        result = handler.handle(query)

        # Assert
        assert result is None
```

### Command Bus 통합 테스트

```python
# tests/integration/test_command_bus.py
import pytest
from infrastructure.bus.command_bus import InMemoryCommandBus
from application.commands.create_order import CreateOrderCommand, CreateOrderHandler

class TestCommandBusIntegration:
    """Command Bus 통합 테스트"""

    @pytest.fixture
    def command_bus(self, order_repo, user_repo, event_publisher):
        bus = InMemoryCommandBus()
        bus.register(CreateOrderCommand, CreateOrderHandler(
            order_repo=order_repo,
            user_repo=user_repo,
            event_publisher=event_publisher
        ))
        return bus

    def test_dispatch_command(self, command_bus, seeded_user):
        """Command 디스패치 및 실행"""
        command = CreateOrderCommand(
            user_id=seeded_user.id,
            items=[{"product_id": "prod-1", "quantity": 1, "price": "10000"}]
        )

        result = command_bus.dispatch(command)

        assert result.order_id is not None

    def test_dispatch_unregistered_command_fails(self, command_bus):
        """등록되지 않은 Command 실패"""
        command = UnknownCommand()

        with pytest.raises(ValueError, match="No handler registered"):
            command_bus.dispatch(command)
```

---

## CQRS 구현 체크리스트

### Level 1 (논리적 분리) 체크리스트

- [ ] Command/Query 디렉토리 분리
- [ ] Command는 상태 변경만, Query는 조회만
- [ ] Command Handler는 void 또는 최소 결과 반환
- [ ] Query Handler는 Read Model 반환
- [ ] Controller에서 Command/Query 명확히 구분

### Level 2 (모델 분리) 체크리스트

- [ ] Write Model (Entity) 정의
- [ ] Read Model (조회 최적화) 정의
- [ ] Read Model에 필요한 데이터 비정규화
- [ ] 동기화 메커니즘 구현 (이벤트 기반)
- [ ] 일관성 전략 결정 (Eventual vs Strong)

### Level 3 (물리적 분리) 체크리스트

- [ ] Write DB 선택 (PostgreSQL 등)
- [ ] Read DB 선택 (Elasticsearch, Redis 등)
- [ ] 이벤트 버스 구현 (Kafka, RabbitMQ 등)
- [ ] Projection 구현 (이벤트 → Read Model)
- [ ] 장애 복구 전략 (이벤트 재생)

---

## CQRS 안티패턴

| 안티패턴 | 문제점 | 해결책 |
|----------|--------|--------|
| **Query에서 상태 변경** | CQRS 원칙 위반 | Query는 순수 조회만 |
| **Command에서 데이터 반환** | Command의 책임 과다 | 생성된 ID만 반환, 상세는 Query로 |
| **과도한 복잡성** | 단순 CRUD에 CQRS | Level 1부터 시작 |
| **동기화 무시** | 데이터 불일치 | 이벤트 기반 동기화 |
| **트랜잭션 경계 혼동** | 데이터 정합성 이슈 | Command 단위로 트랜잭션 |

---

## 참고 자료

- [Martin Fowler - CQRS](https://martinfowler.com/bliki/CQRS.html)
- [Microsoft - CQRS Pattern](https://docs.microsoft.com/en-us/azure/architecture/patterns/cqrs)
- [Greg Young - CQRS Documents](https://cqrs.files.wordpress.com/2010/11/cqrs_documents.pdf)

---

**마지막 업데이트**: 2026-01-09
