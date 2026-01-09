# Clean Architecture Event Sourcing 가이드

**목적**: Clean Architecture 원칙을 준수하면서 Event Sourcing 패턴 구현

---

## 목차
1. [개요](#1-개요)
2. [Domain Events 정의](#2-domain-events-정의)
3. [Event Store 구현](#3-event-store-구현)
4. [Aggregate 패턴](#4-aggregate-패턴)
5. [Projections (Read Models)](#5-projections-read-models)
6. [CQRS + Event Sourcing 통합](#6-cqrs--event-sourcing-통합)
7. [스냅샷 (Snapshots)](#7-스냅샷-snapshots)
8. [테스트 전략](#8-테스트-전략)

---

## 1. 개요

### 1.1 Event Sourcing이란?

```
┌─────────────────────────────────────────────────────────────────┐
│                    Event Sourcing vs Traditional                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Traditional (State-based)                                      │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  Order Table                                             │   │
│  │  ┌───────┬──────────┬────────┬───────────┐              │   │
│  │  │ ID    │ Status   │ Amount │ UpdatedAt │              │   │
│  │  ├───────┼──────────┼────────┼───────────┤              │   │
│  │  │ 1     │ SHIPPED  │ 100.00 │ 2024-01-03│ ← 현재 상태만 │   │
│  │  └───────┴──────────┴────────┴───────────┘              │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                  │
│  Event Sourcing                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  Event Store                                             │   │
│  │  ┌──────────────┬───────────────────┬───────────┐       │   │
│  │  │ OrderCreated │ {id:1, amt:100}   │ 2024-01-01│       │   │
│  │  │ OrderPaid    │ {id:1}            │ 2024-01-02│       │   │
│  │  │ OrderShipped │ {id:1, tracking:X}│ 2024-01-03│       │   │
│  │  └──────────────┴───────────────────┴───────────┘       │   │
│  │  ↓ Replay events → Current State                         │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                  │
│  장점: 완전한 이력, 감사 추적, 시간 여행, 이벤트 기반 통합      │
│  단점: 복잡성 증가, 학습 곡선, 저장소 크기                      │
└─────────────────────────────────────────────────────────────────┘
```

### 1.2 언제 사용해야 하는가?

| 적합한 경우 | 부적합한 경우 |
|-------------|---------------|
| 완전한 감사 추적 필요 | 단순 CRUD 애플리케이션 |
| 복잡한 비즈니스 도메인 | 이력 추적 불필요 |
| 시간 여행 쿼리 필요 | 팀이 패턴에 익숙하지 않음 |
| 이벤트 기반 통합 필요 | 실시간 일관성 필수 |
| 도메인 전문가와 협업 | 저장소 비용 제약 |

### 1.3 Clean Architecture에서의 위치

```
┌─────────────────────────────────────────────────────────────────┐
│                Clean Architecture + Event Sourcing               │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              Infrastructure Layer                         │   │
│  │   PostgresEventStore, RabbitMQPublisher, Projectors      │   │
│  │  ┌─────────────────────────────────────────────────┐    │   │
│  │  │              Application Layer                    │    │   │
│  │  │   EventStorePort, EventPublisherPort, Handlers    │    │   │
│  │  │  ┌─────────────────────────────────────────┐    │    │   │
│  │  │  │           Domain Layer                   │    │    │   │
│  │  │  │   Aggregates, DomainEvents, EventStream │    │    │   │
│  │  │  └─────────────────────────────────────────┘    │    │   │
│  │  └─────────────────────────────────────────────────┘    │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                  │
│  Domain: 순수한 이벤트와 Aggregate 로직                          │
│  Application: 이벤트 저장/조회 인터페이스                        │
│  Infrastructure: 실제 Event Store 구현                          │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. Domain Events 정의

### 2.1 Base Event 클래스

```python
# domain/events/base.py
from abc import ABC
from dataclasses import dataclass, field
from datetime import datetime
from typing import Any, Dict, Optional
import uuid

@dataclass(frozen=True)
class DomainEvent(ABC):
    """도메인 이벤트 기본 클래스"""
    event_id: str = field(default_factory=lambda: str(uuid.uuid4()))
    occurred_at: datetime = field(default_factory=datetime.utcnow)
    version: int = 1  # 이벤트 스키마 버전

    @property
    def event_type(self) -> str:
        return self.__class__.__name__

    def to_dict(self) -> Dict[str, Any]:
        """이벤트를 딕셔너리로 직렬화"""
        return {
            "event_id": self.event_id,
            "event_type": self.event_type,
            "occurred_at": self.occurred_at.isoformat(),
            "version": self.version,
            "data": self._serialize_data()
        }

    def _serialize_data(self) -> Dict[str, Any]:
        """하위 클래스에서 데이터 직렬화"""
        result = {}
        for field_name, field_value in self.__dict__.items():
            if field_name not in ("event_id", "occurred_at", "version"):
                if hasattr(field_value, "isoformat"):
                    result[field_name] = field_value.isoformat()
                elif hasattr(field_value, "__dict__"):
                    result[field_name] = str(field_value)
                else:
                    result[field_name] = field_value
        return result
```

### 2.2 도메인 이벤트 정의

```python
# domain/events/order_events.py
from dataclasses import dataclass
from datetime import datetime
from typing import List, Optional
from domain.events.base import DomainEvent
from domain.value_objects.money import Money
from domain.value_objects.address import Address

@dataclass(frozen=True)
class OrderCreated(DomainEvent):
    """주문 생성됨"""
    order_id: str
    customer_id: str
    items: List[dict]  # [{"product_id": "...", "quantity": 1, "price": 100}]
    total_amount: float
    currency: str = "KRW"

@dataclass(frozen=True)
class OrderItemAdded(DomainEvent):
    """주문 항목 추가됨"""
    order_id: str
    product_id: str
    quantity: int
    unit_price: float

@dataclass(frozen=True)
class OrderItemRemoved(DomainEvent):
    """주문 항목 제거됨"""
    order_id: str
    product_id: str

@dataclass(frozen=True)
class OrderShippingAddressSet(DomainEvent):
    """배송 주소 설정됨"""
    order_id: str
    street: str
    city: str
    postal_code: str
    country: str

@dataclass(frozen=True)
class OrderConfirmed(DomainEvent):
    """주문 확정됨"""
    order_id: str
    confirmed_at: datetime = None

    def __post_init__(self):
        if self.confirmed_at is None:
            object.__setattr__(self, 'confirmed_at', datetime.utcnow())

@dataclass(frozen=True)
class OrderPaid(DomainEvent):
    """결제 완료됨"""
    order_id: str
    payment_id: str
    amount: float
    payment_method: str
    paid_at: datetime = None

@dataclass(frozen=True)
class OrderShipped(DomainEvent):
    """배송 시작됨"""
    order_id: str
    tracking_number: str
    carrier: str
    shipped_at: datetime = None

@dataclass(frozen=True)
class OrderDelivered(DomainEvent):
    """배송 완료됨"""
    order_id: str
    delivered_at: datetime = None

@dataclass(frozen=True)
class OrderCancelled(DomainEvent):
    """주문 취소됨"""
    order_id: str
    reason: str
    cancelled_at: datetime = None
```

### 2.3 이벤트 레지스트리

```python
# domain/events/registry.py
from typing import Dict, Type
from domain.events.base import DomainEvent
from domain.events.order_events import (
    OrderCreated, OrderItemAdded, OrderItemRemoved,
    OrderConfirmed, OrderPaid, OrderShipped, OrderDelivered, OrderCancelled
)

class EventRegistry:
    """이벤트 타입 레지스트리 (역직렬화용)"""

    _registry: Dict[str, Type[DomainEvent]] = {}

    @classmethod
    def register(cls, event_class: Type[DomainEvent]) -> Type[DomainEvent]:
        cls._registry[event_class.__name__] = event_class
        return event_class

    @classmethod
    def get_event_class(cls, event_type: str) -> Type[DomainEvent]:
        if event_type not in cls._registry:
            raise ValueError(f"Unknown event type: {event_type}")
        return cls._registry[event_type]

    @classmethod
    def deserialize(cls, event_dict: Dict) -> DomainEvent:
        event_class = cls.get_event_class(event_dict["event_type"])
        return event_class(**event_dict["data"])

# 이벤트 등록
for event_class in [
    OrderCreated, OrderItemAdded, OrderItemRemoved,
    OrderConfirmed, OrderPaid, OrderShipped, OrderDelivered, OrderCancelled
]:
    EventRegistry.register(event_class)
```

---

## 3. Event Store 구현

### 3.1 Event Store 포트 (Application Layer)

```python
# application/ports/event_store_port.py
from abc import ABC, abstractmethod
from dataclasses import dataclass
from typing import List, Optional
from domain.events.base import DomainEvent

@dataclass
class EventStream:
    """이벤트 스트림"""
    aggregate_id: str
    aggregate_type: str
    events: List[DomainEvent]
    version: int  # 현재 버전

    @property
    def is_empty(self) -> bool:
        return len(self.events) == 0

class EventStorePort(ABC):
    """이벤트 저장소 추상 인터페이스"""

    @abstractmethod
    def append(
        self,
        aggregate_id: str,
        aggregate_type: str,
        events: List[DomainEvent],
        expected_version: int
    ) -> int:
        """
        이벤트를 스트림에 추가

        Args:
            aggregate_id: Aggregate ID
            aggregate_type: Aggregate 타입 이름
            events: 추가할 이벤트 목록
            expected_version: 낙관적 동시성을 위한 예상 버전

        Returns:
            새 버전 번호

        Raises:
            ConcurrencyError: 버전 충돌 시
        """
        pass

    @abstractmethod
    def load(
        self,
        aggregate_id: str,
        aggregate_type: str,
        from_version: int = 0
    ) -> EventStream:
        """
        이벤트 스트림 로드

        Args:
            aggregate_id: Aggregate ID
            aggregate_type: Aggregate 타입 이름
            from_version: 시작 버전 (스냅샷 이후 로드 시 사용)

        Returns:
            EventStream
        """
        pass

    @abstractmethod
    def load_all_streams(
        self,
        aggregate_type: str,
        from_position: int = 0,
        batch_size: int = 100
    ) -> List[EventStream]:
        """모든 스트림 로드 (Projection 재구축용)"""
        pass

class ConcurrencyError(Exception):
    """동시성 충돌 예외"""
    def __init__(self, aggregate_id: str, expected: int, actual: int):
        self.aggregate_id = aggregate_id
        self.expected = expected
        self.actual = actual
        super().__init__(
            f"Concurrency conflict for {aggregate_id}: "
            f"expected version {expected}, but found {actual}"
        )
```

### 3.2 PostgreSQL Event Store 구현 (Infrastructure Layer)

```python
# infrastructure/persistence/postgres_event_store.py
import json
from datetime import datetime
from typing import List, Optional
from sqlalchemy import Table, Column, String, Integer, DateTime, Text, Index
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Session
from application.ports.event_store_port import EventStorePort, EventStream, ConcurrencyError
from domain.events.base import DomainEvent
from domain.events.registry import EventRegistry

# 이벤트 테이블 정의
events_table = Table(
    'events',
    metadata,
    Column('id', Integer, primary_key=True, autoincrement=True),
    Column('aggregate_id', String(36), nullable=False),
    Column('aggregate_type', String(100), nullable=False),
    Column('event_type', String(100), nullable=False),
    Column('event_data', JSONB, nullable=False),
    Column('version', Integer, nullable=False),
    Column('created_at', DateTime, default=datetime.utcnow),

    # 복합 인덱스: aggregate별 이벤트 조회 최적화
    Index('ix_events_aggregate', 'aggregate_type', 'aggregate_id', 'version'),
    # 유니크 제약: 동시성 제어
    Index('ix_events_aggregate_version', 'aggregate_id', 'version', unique=True),
)

class PostgresEventStore(EventStorePort):
    """PostgreSQL 기반 Event Store"""

    def __init__(self, session_factory):
        self._session_factory = session_factory

    def append(
        self,
        aggregate_id: str,
        aggregate_type: str,
        events: List[DomainEvent],
        expected_version: int
    ) -> int:
        with self._session_factory() as session:
            # 현재 버전 확인 (락 획득)
            current_version = self._get_current_version(
                session, aggregate_id, aggregate_type
            )

            if current_version != expected_version:
                raise ConcurrencyError(aggregate_id, expected_version, current_version)

            # 이벤트 저장
            new_version = expected_version
            for event in events:
                new_version += 1
                session.execute(
                    events_table.insert().values(
                        aggregate_id=aggregate_id,
                        aggregate_type=aggregate_type,
                        event_type=event.event_type,
                        event_data=event.to_dict(),
                        version=new_version,
                    )
                )

            session.commit()
            return new_version

    def load(
        self,
        aggregate_id: str,
        aggregate_type: str,
        from_version: int = 0
    ) -> EventStream:
        with self._session_factory() as session:
            rows = session.execute(
                events_table.select()
                .where(events_table.c.aggregate_id == aggregate_id)
                .where(events_table.c.aggregate_type == aggregate_type)
                .where(events_table.c.version > from_version)
                .order_by(events_table.c.version)
            ).fetchall()

            events = [
                EventRegistry.deserialize(row.event_data)
                for row in rows
            ]

            version = rows[-1].version if rows else from_version

            return EventStream(
                aggregate_id=aggregate_id,
                aggregate_type=aggregate_type,
                events=events,
                version=version
            )

    def load_all_streams(
        self,
        aggregate_type: str,
        from_position: int = 0,
        batch_size: int = 100
    ) -> List[EventStream]:
        with self._session_factory() as session:
            # 고유 aggregate_id 목록 조회
            aggregate_ids = session.execute(
                events_table.select()
                .with_only_columns(events_table.c.aggregate_id)
                .where(events_table.c.aggregate_type == aggregate_type)
                .distinct()
                .offset(from_position)
                .limit(batch_size)
            ).fetchall()

            return [
                self.load(row.aggregate_id, aggregate_type)
                for row in aggregate_ids
            ]

    def _get_current_version(
        self,
        session: Session,
        aggregate_id: str,
        aggregate_type: str
    ) -> int:
        result = session.execute(
            events_table.select()
            .with_only_columns(events_table.c.version)
            .where(events_table.c.aggregate_id == aggregate_id)
            .where(events_table.c.aggregate_type == aggregate_type)
            .order_by(events_table.c.version.desc())
            .limit(1)
            .with_for_update()  # 비관적 락
        ).fetchone()

        return result.version if result else 0
```

### 3.3 이벤트 발행 포트

```python
# application/ports/event_publisher_port.py
from abc import ABC, abstractmethod
from typing import List
from domain.events.base import DomainEvent

class EventPublisherPort(ABC):
    """이벤트 발행 인터페이스"""

    @abstractmethod
    def publish(self, events: List[DomainEvent]) -> None:
        """이벤트 발행"""
        pass

    @abstractmethod
    def publish_single(self, event: DomainEvent) -> None:
        """단일 이벤트 발행"""
        pass
```

---

## 4. Aggregate 패턴

### 4.1 Event-Sourced Aggregate 기본 클래스

```python
# domain/aggregates/base.py
from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from typing import List, Type, Callable, Dict
from domain.events.base import DomainEvent

class EventSourcedAggregate(ABC):
    """Event Sourcing Aggregate 기본 클래스"""

    _event_handlers: Dict[Type[DomainEvent], Callable] = {}

    def __init__(self):
        self._id: str = None
        self._version: int = 0
        self._uncommitted_events: List[DomainEvent] = []

    @property
    def id(self) -> str:
        return self._id

    @property
    def version(self) -> int:
        return self._version

    def apply(self, event: DomainEvent, is_new: bool = True) -> None:
        """이벤트 적용"""
        handler_name = f"_on_{self._to_snake_case(event.event_type)}"
        handler = getattr(self, handler_name, None)

        if handler is None:
            raise ValueError(f"No handler for event: {event.event_type}")

        handler(event)

        if is_new:
            self._uncommitted_events.append(event)
        else:
            self._version += 1

    def load_from_history(self, events: List[DomainEvent]) -> None:
        """이벤트 히스토리에서 상태 복원"""
        for event in events:
            self.apply(event, is_new=False)

    def get_uncommitted_events(self) -> List[DomainEvent]:
        """커밋되지 않은 이벤트 반환"""
        return self._uncommitted_events.copy()

    def mark_changes_as_committed(self) -> None:
        """변경사항 커밋됨으로 표시"""
        self._version += len(self._uncommitted_events)
        self._uncommitted_events.clear()

    @staticmethod
    def _to_snake_case(name: str) -> str:
        """CamelCase → snake_case"""
        import re
        s1 = re.sub('(.)([A-Z][a-z]+)', r'\1_\2', name)
        return re.sub('([a-z0-9])([A-Z])', r'\1_\2', s1).lower()
```

### 4.2 Order Aggregate 구현

```python
# domain/aggregates/order.py
from dataclasses import dataclass, field
from datetime import datetime
from typing import List, Optional
from enum import Enum
from domain.aggregates.base import EventSourcedAggregate
from domain.events.order_events import (
    OrderCreated, OrderItemAdded, OrderItemRemoved,
    OrderConfirmed, OrderPaid, OrderShipped, OrderDelivered, OrderCancelled,
    OrderShippingAddressSet
)
from domain.value_objects.money import Money
from domain.value_objects.address import Address

class OrderStatus(Enum):
    DRAFT = "draft"
    CONFIRMED = "confirmed"
    PAID = "paid"
    SHIPPED = "shipped"
    DELIVERED = "delivered"
    CANCELLED = "cancelled"

@dataclass
class OrderItem:
    product_id: str
    quantity: int
    unit_price: float

    @property
    def total(self) -> float:
        return self.quantity * self.unit_price

class Order(EventSourcedAggregate):
    """주문 Aggregate"""

    def __init__(self):
        super().__init__()
        self._customer_id: str = None
        self._items: List[OrderItem] = []
        self._status: OrderStatus = None
        self._shipping_address: Optional[Address] = None
        self._payment_id: Optional[str] = None
        self._tracking_number: Optional[str] = None

    # --- Factory Methods ---

    @classmethod
    def create(cls, order_id: str, customer_id: str, items: List[dict]) -> "Order":
        """새 주문 생성"""
        order = cls()

        total_amount = sum(
            item["quantity"] * item["price"]
            for item in items
        )

        order.apply(OrderCreated(
            order_id=order_id,
            customer_id=customer_id,
            items=items,
            total_amount=total_amount
        ))

        return order

    # --- Commands ---

    def add_item(self, product_id: str, quantity: int, unit_price: float) -> None:
        """항목 추가"""
        self._ensure_status(OrderStatus.DRAFT)

        self.apply(OrderItemAdded(
            order_id=self._id,
            product_id=product_id,
            quantity=quantity,
            unit_price=unit_price
        ))

    def remove_item(self, product_id: str) -> None:
        """항목 제거"""
        self._ensure_status(OrderStatus.DRAFT)

        if not any(item.product_id == product_id for item in self._items):
            raise ValueError(f"Item not found: {product_id}")

        self.apply(OrderItemRemoved(
            order_id=self._id,
            product_id=product_id
        ))

    def set_shipping_address(self, address: Address) -> None:
        """배송 주소 설정"""
        self._ensure_status(OrderStatus.DRAFT)

        self.apply(OrderShippingAddressSet(
            order_id=self._id,
            street=address.street,
            city=address.city,
            postal_code=address.postal_code,
            country=address.country
        ))

    def confirm(self) -> None:
        """주문 확정"""
        self._ensure_status(OrderStatus.DRAFT)

        if not self._items:
            raise ValueError("Cannot confirm empty order")

        if not self._shipping_address:
            raise ValueError("Shipping address required")

        self.apply(OrderConfirmed(order_id=self._id))

    def mark_as_paid(self, payment_id: str, amount: float, payment_method: str) -> None:
        """결제 완료 처리"""
        self._ensure_status(OrderStatus.CONFIRMED)

        if amount < self.total_amount:
            raise ValueError("Insufficient payment amount")

        self.apply(OrderPaid(
            order_id=self._id,
            payment_id=payment_id,
            amount=amount,
            payment_method=payment_method
        ))

    def ship(self, tracking_number: str, carrier: str) -> None:
        """배송 시작"""
        self._ensure_status(OrderStatus.PAID)

        self.apply(OrderShipped(
            order_id=self._id,
            tracking_number=tracking_number,
            carrier=carrier
        ))

    def deliver(self) -> None:
        """배송 완료"""
        self._ensure_status(OrderStatus.SHIPPED)
        self.apply(OrderDelivered(order_id=self._id))

    def cancel(self, reason: str) -> None:
        """주문 취소"""
        if self._status in (OrderStatus.SHIPPED, OrderStatus.DELIVERED):
            raise ValueError("Cannot cancel shipped order")

        self.apply(OrderCancelled(order_id=self._id, reason=reason))

    # --- Event Handlers ---

    def _on_order_created(self, event: OrderCreated) -> None:
        self._id = event.order_id
        self._customer_id = event.customer_id
        self._items = [
            OrderItem(
                product_id=item["product_id"],
                quantity=item["quantity"],
                unit_price=item["price"]
            )
            for item in event.items
        ]
        self._status = OrderStatus.DRAFT

    def _on_order_item_added(self, event: OrderItemAdded) -> None:
        self._items.append(OrderItem(
            product_id=event.product_id,
            quantity=event.quantity,
            unit_price=event.unit_price
        ))

    def _on_order_item_removed(self, event: OrderItemRemoved) -> None:
        self._items = [
            item for item in self._items
            if item.product_id != event.product_id
        ]

    def _on_order_shipping_address_set(self, event: OrderShippingAddressSet) -> None:
        self._shipping_address = Address(
            street=event.street,
            city=event.city,
            postal_code=event.postal_code,
            country=event.country
        )

    def _on_order_confirmed(self, event: OrderConfirmed) -> None:
        self._status = OrderStatus.CONFIRMED

    def _on_order_paid(self, event: OrderPaid) -> None:
        self._status = OrderStatus.PAID
        self._payment_id = event.payment_id

    def _on_order_shipped(self, event: OrderShipped) -> None:
        self._status = OrderStatus.SHIPPED
        self._tracking_number = event.tracking_number

    def _on_order_delivered(self, event: OrderDelivered) -> None:
        self._status = OrderStatus.DELIVERED

    def _on_order_cancelled(self, event: OrderCancelled) -> None:
        self._status = OrderStatus.CANCELLED

    # --- Query Methods ---

    @property
    def status(self) -> OrderStatus:
        return self._status

    @property
    def total_amount(self) -> float:
        return sum(item.total for item in self._items)

    @property
    def item_count(self) -> int:
        return len(self._items)

    # --- Private Methods ---

    def _ensure_status(self, expected: OrderStatus) -> None:
        if self._status != expected:
            raise ValueError(
                f"Invalid status: expected {expected.value}, "
                f"but was {self._status.value}"
            )
```

### 4.3 Aggregate Repository

```python
# application/ports/order_repository.py
from abc import ABC, abstractmethod
from typing import Optional
from domain.aggregates.order import Order

class OrderRepository(ABC):
    """Order Aggregate Repository 인터페이스"""

    @abstractmethod
    def save(self, order: Order) -> None:
        """Aggregate 저장 (이벤트 추가)"""
        pass

    @abstractmethod
    def get(self, order_id: str) -> Optional[Order]:
        """Aggregate 로드 (이벤트에서 복원)"""
        pass

# infrastructure/persistence/event_sourced_order_repository.py
from typing import Optional
from application.ports.order_repository import OrderRepository
from application.ports.event_store_port import EventStorePort
from application.ports.event_publisher_port import EventPublisherPort
from domain.aggregates.order import Order

class EventSourcedOrderRepository(OrderRepository):
    """Event Sourcing 기반 Order Repository"""

    AGGREGATE_TYPE = "Order"

    def __init__(
        self,
        event_store: EventStorePort,
        event_publisher: EventPublisherPort
    ):
        self._event_store = event_store
        self._event_publisher = event_publisher

    def save(self, order: Order) -> None:
        uncommitted_events = order.get_uncommitted_events()

        if not uncommitted_events:
            return

        # 이벤트 저장
        self._event_store.append(
            aggregate_id=order.id,
            aggregate_type=self.AGGREGATE_TYPE,
            events=uncommitted_events,
            expected_version=order.version
        )

        # 이벤트 발행 (비동기 처리용)
        self._event_publisher.publish(uncommitted_events)

        # 커밋 완료 표시
        order.mark_changes_as_committed()

    def get(self, order_id: str) -> Optional[Order]:
        stream = self._event_store.load(order_id, self.AGGREGATE_TYPE)

        if stream.is_empty:
            return None

        order = Order()
        order.load_from_history(stream.events)

        return order
```

---

## 5. Projections (Read Models)

### 5.1 Projection 기본 구조

```python
# application/projections/base.py
from abc import ABC, abstractmethod
from typing import List
from domain.events.base import DomainEvent

class Projection(ABC):
    """Projection 기본 클래스"""

    @abstractmethod
    def apply(self, event: DomainEvent) -> None:
        """이벤트를 Read Model에 적용"""
        pass

    @abstractmethod
    def rebuild(self, events: List[DomainEvent]) -> None:
        """전체 Projection 재구축"""
        pass

class ProjectionManager:
    """Projection 관리자"""

    def __init__(self, projections: List[Projection]):
        self._projections = projections

    def apply(self, event: DomainEvent) -> None:
        for projection in self._projections:
            projection.apply(event)

    def apply_batch(self, events: List[DomainEvent]) -> None:
        for event in events:
            self.apply(event)
```

### 5.2 Order Summary Projection

```python
# infrastructure/projections/order_summary_projection.py
from sqlalchemy import Table, Column, String, Float, Integer, DateTime, Enum
from sqlalchemy.orm import Session
from typing import List
from domain.events.base import DomainEvent
from domain.events.order_events import (
    OrderCreated, OrderConfirmed, OrderPaid, OrderShipped,
    OrderDelivered, OrderCancelled
)
from application.projections.base import Projection

# Read Model 테이블
order_summary_table = Table(
    'order_summaries',
    metadata,
    Column('order_id', String(36), primary_key=True),
    Column('customer_id', String(36), nullable=False),
    Column('status', String(20), nullable=False),
    Column('item_count', Integer, nullable=False),
    Column('total_amount', Float, nullable=False),
    Column('created_at', DateTime, nullable=False),
    Column('confirmed_at', DateTime, nullable=True),
    Column('paid_at', DateTime, nullable=True),
    Column('shipped_at', DateTime, nullable=True),
    Column('delivered_at', DateTime, nullable=True),
    Column('cancelled_at', DateTime, nullable=True),
)

class OrderSummaryProjection(Projection):
    """주문 요약 Projection"""

    def __init__(self, session_factory):
        self._session_factory = session_factory
        self._handlers = {
            OrderCreated: self._on_order_created,
            OrderConfirmed: self._on_order_confirmed,
            OrderPaid: self._on_order_paid,
            OrderShipped: self._on_order_shipped,
            OrderDelivered: self._on_order_delivered,
            OrderCancelled: self._on_order_cancelled,
        }

    def apply(self, event: DomainEvent) -> None:
        handler = self._handlers.get(type(event))
        if handler:
            with self._session_factory() as session:
                handler(session, event)
                session.commit()

    def rebuild(self, events: List[DomainEvent]) -> None:
        with self._session_factory() as session:
            # 기존 데이터 삭제
            session.execute(order_summary_table.delete())

            # 이벤트 재적용
            for event in events:
                handler = self._handlers.get(type(event))
                if handler:
                    handler(session, event)

            session.commit()

    def _on_order_created(self, session: Session, event: OrderCreated) -> None:
        session.execute(
            order_summary_table.insert().values(
                order_id=event.order_id,
                customer_id=event.customer_id,
                status="draft",
                item_count=len(event.items),
                total_amount=event.total_amount,
                created_at=event.occurred_at,
            )
        )

    def _on_order_confirmed(self, session: Session, event: OrderConfirmed) -> None:
        session.execute(
            order_summary_table.update()
            .where(order_summary_table.c.order_id == event.order_id)
            .values(
                status="confirmed",
                confirmed_at=event.confirmed_at or event.occurred_at
            )
        )

    def _on_order_paid(self, session: Session, event: OrderPaid) -> None:
        session.execute(
            order_summary_table.update()
            .where(order_summary_table.c.order_id == event.order_id)
            .values(
                status="paid",
                paid_at=event.paid_at or event.occurred_at
            )
        )

    def _on_order_shipped(self, session: Session, event: OrderShipped) -> None:
        session.execute(
            order_summary_table.update()
            .where(order_summary_table.c.order_id == event.order_id)
            .values(
                status="shipped",
                shipped_at=event.shipped_at or event.occurred_at
            )
        )

    def _on_order_delivered(self, session: Session, event: OrderDelivered) -> None:
        session.execute(
            order_summary_table.update()
            .where(order_summary_table.c.order_id == event.order_id)
            .values(
                status="delivered",
                delivered_at=event.delivered_at or event.occurred_at
            )
        )

    def _on_order_cancelled(self, session: Session, event: OrderCancelled) -> None:
        session.execute(
            order_summary_table.update()
            .where(order_summary_table.c.order_id == event.order_id)
            .values(
                status="cancelled",
                cancelled_at=event.cancelled_at or event.occurred_at
            )
        )
```

### 5.3 Customer Order History Projection

```python
# infrastructure/projections/customer_orders_projection.py
from sqlalchemy import Table, Column, String, Float, Integer, DateTime, ForeignKey

customer_order_history_table = Table(
    'customer_order_history',
    metadata,
    Column('id', Integer, primary_key=True, autoincrement=True),
    Column('customer_id', String(36), nullable=False, index=True),
    Column('order_id', String(36), nullable=False),
    Column('total_amount', Float, nullable=False),
    Column('status', String(20), nullable=False),
    Column('created_at', DateTime, nullable=False),
    Column('last_updated_at', DateTime, nullable=False),
)

class CustomerOrderHistoryProjection(Projection):
    """고객별 주문 이력 Projection"""

    def __init__(self, session_factory):
        self._session_factory = session_factory

    def apply(self, event: DomainEvent) -> None:
        if isinstance(event, OrderCreated):
            self._on_order_created(event)
        elif hasattr(event, 'order_id'):
            self._update_status(event)

    def _on_order_created(self, event: OrderCreated) -> None:
        with self._session_factory() as session:
            session.execute(
                customer_order_history_table.insert().values(
                    customer_id=event.customer_id,
                    order_id=event.order_id,
                    total_amount=event.total_amount,
                    status="draft",
                    created_at=event.occurred_at,
                    last_updated_at=event.occurred_at,
                )
            )
            session.commit()

    def _update_status(self, event: DomainEvent) -> None:
        status_map = {
            "OrderConfirmed": "confirmed",
            "OrderPaid": "paid",
            "OrderShipped": "shipped",
            "OrderDelivered": "delivered",
            "OrderCancelled": "cancelled",
        }

        new_status = status_map.get(event.event_type)
        if new_status:
            with self._session_factory() as session:
                session.execute(
                    customer_order_history_table.update()
                    .where(customer_order_history_table.c.order_id == event.order_id)
                    .values(
                        status=new_status,
                        last_updated_at=event.occurred_at
                    )
                )
                session.commit()

    def rebuild(self, events: List[DomainEvent]) -> None:
        with self._session_factory() as session:
            session.execute(customer_order_history_table.delete())
            session.commit()

        for event in events:
            self.apply(event)
```

---

## 6. CQRS + Event Sourcing 통합

### 6.1 아키텍처 개요

```
┌─────────────────────────────────────────────────────────────────┐
│                CQRS + Event Sourcing Architecture                │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │                      Commands                             │  │
│  │   CreateOrder → CommandHandler → Order Aggregate          │  │
│  │                                     ↓                     │  │
│  │                              Event Store                  │  │
│  │                                     ↓                     │  │
│  │                           Event Publisher                 │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │                       Events                              │  │
│  │              ↓                 ↓                 ↓        │  │
│  │       Projection A      Projection B      Projection C   │  │
│  │       (Order List)    (Customer Stats) (Search Index)    │  │
│  │              ↓                 ↓                 ↓        │  │
│  │         Read DB           Read DB          Elasticsearch │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │                       Queries                             │  │
│  │   GetOrderList → QueryHandler → Read DB (Projection A)   │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 6.2 Command Handler (Event Sourcing 통합)

```python
# application/commands/create_order.py
from dataclasses import dataclass
from typing import List
from application.ports.order_repository import OrderRepository
from domain.aggregates.order import Order
import uuid

@dataclass
class CreateOrderCommand:
    customer_id: str
    items: List[dict]  # [{"product_id": "...", "quantity": 1, "price": 100}]

class CreateOrderCommandHandler:
    def __init__(self, order_repository: OrderRepository):
        self._order_repository = order_repository

    def handle(self, command: CreateOrderCommand) -> str:
        order_id = str(uuid.uuid4())

        order = Order.create(
            order_id=order_id,
            customer_id=command.customer_id,
            items=command.items
        )

        self._order_repository.save(order)

        return order_id

# application/commands/confirm_order.py
@dataclass
class ConfirmOrderCommand:
    order_id: str

class ConfirmOrderCommandHandler:
    def __init__(self, order_repository: OrderRepository):
        self._order_repository = order_repository

    def handle(self, command: ConfirmOrderCommand) -> None:
        order = self._order_repository.get(command.order_id)

        if order is None:
            raise ValueError(f"Order not found: {command.order_id}")

        order.confirm()

        self._order_repository.save(order)
```

### 6.3 Query Handler (Read Model 조회)

```python
# application/queries/get_order_summary.py
from dataclasses import dataclass
from typing import Optional
from sqlalchemy.orm import Session

@dataclass
class GetOrderSummaryQuery:
    order_id: str

@dataclass
class OrderSummaryDTO:
    order_id: str
    customer_id: str
    status: str
    item_count: int
    total_amount: float
    created_at: str

class GetOrderSummaryQueryHandler:
    def __init__(self, session_factory):
        self._session_factory = session_factory

    def handle(self, query: GetOrderSummaryQuery) -> Optional[OrderSummaryDTO]:
        with self._session_factory() as session:
            row = session.execute(
                """
                SELECT order_id, customer_id, status, item_count,
                       total_amount, created_at
                FROM order_summaries
                WHERE order_id = :order_id
                """,
                {"order_id": query.order_id}
            ).fetchone()

            if row is None:
                return None

            return OrderSummaryDTO(
                order_id=row.order_id,
                customer_id=row.customer_id,
                status=row.status,
                item_count=row.item_count,
                total_amount=row.total_amount,
                created_at=row.created_at.isoformat()
            )

# application/queries/list_customer_orders.py
@dataclass
class ListCustomerOrdersQuery:
    customer_id: str
    limit: int = 10
    offset: int = 0

class ListCustomerOrdersQueryHandler:
    def __init__(self, session_factory):
        self._session_factory = session_factory

    def handle(self, query: ListCustomerOrdersQuery) -> List[OrderSummaryDTO]:
        with self._session_factory() as session:
            rows = session.execute(
                """
                SELECT order_id, customer_id, status, item_count,
                       total_amount, created_at
                FROM customer_order_history
                WHERE customer_id = :customer_id
                ORDER BY created_at DESC
                LIMIT :limit OFFSET :offset
                """,
                {
                    "customer_id": query.customer_id,
                    "limit": query.limit,
                    "offset": query.offset
                }
            ).fetchall()

            return [
                OrderSummaryDTO(
                    order_id=row.order_id,
                    customer_id=row.customer_id,
                    status=row.status,
                    item_count=0,  # 이 projection에는 없음
                    total_amount=row.total_amount,
                    created_at=row.created_at.isoformat()
                )
                for row in rows
            ]
```

### 6.4 이벤트 핸들러 (Projection 업데이트)

```python
# infrastructure/event_handlers/projection_event_handler.py
from typing import List
from domain.events.base import DomainEvent
from application.projections.base import ProjectionManager

class ProjectionEventHandler:
    """이벤트를 Projection에 적용하는 핸들러"""

    def __init__(self, projection_manager: ProjectionManager):
        self._projection_manager = projection_manager

    def handle(self, event: DomainEvent) -> None:
        self._projection_manager.apply(event)

    def handle_batch(self, events: List[DomainEvent]) -> None:
        self._projection_manager.apply_batch(events)

# 이벤트 소비자 (예: RabbitMQ Consumer)
class EventConsumer:
    def __init__(
        self,
        event_handler: ProjectionEventHandler,
        message_broker
    ):
        self._event_handler = event_handler
        self._message_broker = message_broker

    async def start(self):
        await self._message_broker.consume(
            queue="projections",
            callback=self._on_event
        )

    async def _on_event(self, message):
        from domain.events.registry import EventRegistry

        event = EventRegistry.deserialize(message)
        self._event_handler.handle(event)
```

---

## 7. 스냅샷 (Snapshots)

### 7.1 스냅샷이 필요한 경우

- 이벤트 수가 많은 Aggregate (예: >100개 이벤트)
- 로드 성능이 중요한 경우
- 긴 수명의 Aggregate

### 7.2 스냅샷 저장소 포트

```python
# application/ports/snapshot_store_port.py
from abc import ABC, abstractmethod
from dataclasses import dataclass
from typing import Any, Dict, Optional

@dataclass
class Snapshot:
    aggregate_id: str
    aggregate_type: str
    version: int
    state: Dict[str, Any]

class SnapshotStorePort(ABC):
    """스냅샷 저장소 인터페이스"""

    @abstractmethod
    def save(self, snapshot: Snapshot) -> None:
        """스냅샷 저장"""
        pass

    @abstractmethod
    def load(self, aggregate_id: str, aggregate_type: str) -> Optional[Snapshot]:
        """최신 스냅샷 로드"""
        pass
```

### 7.3 스냅샷 구현

```python
# infrastructure/persistence/postgres_snapshot_store.py
from sqlalchemy import Table, Column, String, Integer, DateTime
from sqlalchemy.dialects.postgresql import JSONB
from datetime import datetime
from typing import Optional
from application.ports.snapshot_store_port import SnapshotStorePort, Snapshot

snapshots_table = Table(
    'snapshots',
    metadata,
    Column('aggregate_id', String(36), primary_key=True),
    Column('aggregate_type', String(100), nullable=False),
    Column('version', Integer, nullable=False),
    Column('state', JSONB, nullable=False),
    Column('created_at', DateTime, default=datetime.utcnow),
)

class PostgresSnapshotStore(SnapshotStorePort):
    def __init__(self, session_factory):
        self._session_factory = session_factory

    def save(self, snapshot: Snapshot) -> None:
        with self._session_factory() as session:
            # Upsert
            session.execute(
                """
                INSERT INTO snapshots (aggregate_id, aggregate_type, version, state, created_at)
                VALUES (:aggregate_id, :aggregate_type, :version, :state, :created_at)
                ON CONFLICT (aggregate_id)
                DO UPDATE SET version = :version, state = :state, created_at = :created_at
                """,
                {
                    "aggregate_id": snapshot.aggregate_id,
                    "aggregate_type": snapshot.aggregate_type,
                    "version": snapshot.version,
                    "state": snapshot.state,
                    "created_at": datetime.utcnow()
                }
            )
            session.commit()

    def load(self, aggregate_id: str, aggregate_type: str) -> Optional[Snapshot]:
        with self._session_factory() as session:
            row = session.execute(
                snapshots_table.select()
                .where(snapshots_table.c.aggregate_id == aggregate_id)
                .where(snapshots_table.c.aggregate_type == aggregate_type)
            ).fetchone()

            if row is None:
                return None

            return Snapshot(
                aggregate_id=row.aggregate_id,
                aggregate_type=row.aggregate_type,
                version=row.version,
                state=row.state
            )
```

### 7.4 스냅샷 지원 Repository

```python
# infrastructure/persistence/snapshotting_order_repository.py
from typing import Optional
from application.ports.order_repository import OrderRepository
from application.ports.event_store_port import EventStorePort
from application.ports.snapshot_store_port import SnapshotStorePort, Snapshot
from application.ports.event_publisher_port import EventPublisherPort
from domain.aggregates.order import Order

class SnapshottingOrderRepository(OrderRepository):
    """스냅샷 지원 Order Repository"""

    AGGREGATE_TYPE = "Order"
    SNAPSHOT_THRESHOLD = 50  # 50개 이벤트마다 스냅샷

    def __init__(
        self,
        event_store: EventStorePort,
        snapshot_store: SnapshotStorePort,
        event_publisher: EventPublisherPort
    ):
        self._event_store = event_store
        self._snapshot_store = snapshot_store
        self._event_publisher = event_publisher

    def save(self, order: Order) -> None:
        uncommitted_events = order.get_uncommitted_events()

        if not uncommitted_events:
            return

        # 이벤트 저장
        new_version = self._event_store.append(
            aggregate_id=order.id,
            aggregate_type=self.AGGREGATE_TYPE,
            events=uncommitted_events,
            expected_version=order.version
        )

        # 스냅샷 필요 여부 확인
        if new_version % self.SNAPSHOT_THRESHOLD == 0:
            self._create_snapshot(order, new_version)

        # 이벤트 발행
        self._event_publisher.publish(uncommitted_events)

        order.mark_changes_as_committed()

    def get(self, order_id: str) -> Optional[Order]:
        # 스냅샷 로드 시도
        snapshot = self._snapshot_store.load(order_id, self.AGGREGATE_TYPE)

        from_version = 0
        order = Order()

        if snapshot:
            # 스냅샷에서 상태 복원
            order._restore_from_snapshot(snapshot.state)
            from_version = snapshot.version

        # 스냅샷 이후 이벤트 로드
        stream = self._event_store.load(
            order_id,
            self.AGGREGATE_TYPE,
            from_version=from_version
        )

        if stream.is_empty and snapshot is None:
            return None

        # 이벤트 적용
        order.load_from_history(stream.events)

        return order

    def _create_snapshot(self, order: Order, version: int) -> None:
        snapshot = Snapshot(
            aggregate_id=order.id,
            aggregate_type=self.AGGREGATE_TYPE,
            version=version,
            state=order._create_snapshot_state()
        )
        self._snapshot_store.save(snapshot)

# Order Aggregate에 스냅샷 메서드 추가
class Order(EventSourcedAggregate):
    # ... 기존 코드 ...

    def _create_snapshot_state(self) -> dict:
        """스냅샷 상태 생성"""
        return {
            "id": self._id,
            "customer_id": self._customer_id,
            "items": [
                {"product_id": item.product_id, "quantity": item.quantity, "unit_price": item.unit_price}
                for item in self._items
            ],
            "status": self._status.value,
            "shipping_address": self._shipping_address.__dict__ if self._shipping_address else None,
            "payment_id": self._payment_id,
            "tracking_number": self._tracking_number,
        }

    def _restore_from_snapshot(self, state: dict) -> None:
        """스냅샷에서 상태 복원"""
        self._id = state["id"]
        self._customer_id = state["customer_id"]
        self._items = [
            OrderItem(**item) for item in state["items"]
        ]
        self._status = OrderStatus(state["status"])
        if state["shipping_address"]:
            self._shipping_address = Address(**state["shipping_address"])
        self._payment_id = state.get("payment_id")
        self._tracking_number = state.get("tracking_number")
```

---

## 8. 테스트 전략

### 8.1 Aggregate 테스트 (Given-When-Then)

```python
# tests/domain/test_order_aggregate.py
import pytest
from domain.aggregates.order import Order, OrderStatus
from domain.events.order_events import (
    OrderCreated, OrderConfirmed, OrderPaid, OrderCancelled
)

class TestOrderAggregate:
    """Order Aggregate 테스트"""

    def test_create_order_emits_order_created_event(self):
        # When
        order = Order.create(
            order_id="order-1",
            customer_id="customer-1",
            items=[{"product_id": "p1", "quantity": 2, "price": 100}]
        )

        # Then
        events = order.get_uncommitted_events()
        assert len(events) == 1
        assert isinstance(events[0], OrderCreated)
        assert events[0].order_id == "order-1"
        assert events[0].total_amount == 200

    def test_confirm_order_requires_items(self):
        # Given
        order = Order()
        order.load_from_history([
            OrderCreated(
                order_id="order-1",
                customer_id="customer-1",
                items=[],
                total_amount=0
            )
        ])

        # When/Then
        with pytest.raises(ValueError, match="Cannot confirm empty order"):
            order.confirm()

    def test_cancel_shipped_order_fails(self):
        # Given
        order = Order()
        order.load_from_history([
            OrderCreated(order_id="1", customer_id="c1", items=[{"product_id": "p1", "quantity": 1, "price": 100}], total_amount=100),
            OrderConfirmed(order_id="1"),
            OrderPaid(order_id="1", payment_id="pay-1", amount=100, payment_method="card"),
        ])
        # Order is now in PAID status, need to ship first to test shipping cancellation
        order.apply(OrderShipped(order_id="1", tracking_number="TRK123", carrier="DHL"))
        order.mark_changes_as_committed()

        # When/Then
        with pytest.raises(ValueError, match="Cannot cancel shipped order"):
            order.cancel("Changed my mind")

    def test_order_state_rebuilt_from_events(self):
        # Given
        events = [
            OrderCreated(order_id="1", customer_id="c1", items=[{"product_id": "p1", "quantity": 2, "price": 50}], total_amount=100),
            OrderConfirmed(order_id="1"),
            OrderPaid(order_id="1", payment_id="pay-1", amount=100, payment_method="card"),
        ]

        # When
        order = Order()
        order.load_from_history(events)

        # Then
        assert order.id == "1"
        assert order.status == OrderStatus.PAID
        assert order.total_amount == 100
        assert order.version == 3
```

### 8.2 Event Store 테스트

```python
# tests/infrastructure/test_event_store.py
import pytest
from infrastructure.persistence.postgres_event_store import PostgresEventStore
from application.ports.event_store_port import ConcurrencyError
from domain.events.order_events import OrderCreated, OrderConfirmed

class TestPostgresEventStore:
    @pytest.fixture
    def event_store(self, session_factory):
        return PostgresEventStore(session_factory)

    def test_append_and_load_events(self, event_store):
        # Given
        events = [
            OrderCreated(order_id="1", customer_id="c1", items=[], total_amount=0)
        ]

        # When
        new_version = event_store.append(
            aggregate_id="1",
            aggregate_type="Order",
            events=events,
            expected_version=0
        )

        # Then
        assert new_version == 1

        stream = event_store.load("1", "Order")
        assert len(stream.events) == 1
        assert stream.version == 1

    def test_concurrent_modification_raises_error(self, event_store):
        # Given
        event_store.append(
            aggregate_id="1",
            aggregate_type="Order",
            events=[OrderCreated(order_id="1", customer_id="c1", items=[], total_amount=0)],
            expected_version=0
        )

        # When/Then
        with pytest.raises(ConcurrencyError):
            event_store.append(
                aggregate_id="1",
                aggregate_type="Order",
                events=[OrderConfirmed(order_id="1")],
                expected_version=0  # Wrong version
            )
```

### 8.3 Projection 테스트

```python
# tests/infrastructure/test_order_projection.py
import pytest
from infrastructure.projections.order_summary_projection import OrderSummaryProjection
from domain.events.order_events import OrderCreated, OrderConfirmed, OrderPaid

class TestOrderSummaryProjection:
    @pytest.fixture
    def projection(self, session_factory):
        return OrderSummaryProjection(session_factory)

    def test_project_order_lifecycle(self, projection, session_factory):
        # Given
        events = [
            OrderCreated(order_id="1", customer_id="c1", items=[{"product_id": "p1", "quantity": 1, "price": 100}], total_amount=100),
            OrderConfirmed(order_id="1"),
            OrderPaid(order_id="1", payment_id="pay-1", amount=100, payment_method="card"),
        ]

        # When
        for event in events:
            projection.apply(event)

        # Then
        with session_factory() as session:
            row = session.execute(
                "SELECT * FROM order_summaries WHERE order_id = '1'"
            ).fetchone()

        assert row.status == "paid"
        assert row.total_amount == 100
        assert row.confirmed_at is not None
        assert row.paid_at is not None

    def test_rebuild_projection(self, projection, session_factory):
        # Given - Insert some data first
        projection.apply(OrderCreated(order_id="1", customer_id="c1", items=[], total_amount=0))

        # When - Rebuild with different events
        projection.rebuild([
            OrderCreated(order_id="2", customer_id="c2", items=[], total_amount=200)
        ])

        # Then - Old data gone, new data exists
        with session_factory() as session:
            rows = session.execute("SELECT * FROM order_summaries").fetchall()

        assert len(rows) == 1
        assert rows[0].order_id == "2"
```

---

## 디렉토리 구조 요약

```
src/
├── domain/
│   ├── aggregates/
│   │   ├── base.py              # EventSourcedAggregate 기본 클래스
│   │   └── order.py             # Order Aggregate
│   ├── events/
│   │   ├── base.py              # DomainEvent 기본 클래스
│   │   ├── order_events.py      # 주문 관련 이벤트
│   │   └── registry.py          # 이벤트 레지스트리
│   └── value_objects/
│       ├── money.py
│       └── address.py
│
├── application/
│   ├── ports/
│   │   ├── event_store_port.py  # Event Store 인터페이스
│   │   ├── snapshot_store_port.py
│   │   ├── event_publisher_port.py
│   │   └── order_repository.py
│   ├── commands/
│   │   ├── create_order.py
│   │   └── confirm_order.py
│   ├── queries/
│   │   ├── get_order_summary.py
│   │   └── list_customer_orders.py
│   └── projections/
│       └── base.py              # Projection 기본 클래스
│
└── infrastructure/
    ├── persistence/
    │   ├── postgres_event_store.py
    │   ├── postgres_snapshot_store.py
    │   └── event_sourced_order_repository.py
    ├── projections/
    │   ├── order_summary_projection.py
    │   └── customer_orders_projection.py
    └── event_handlers/
        └── projection_event_handler.py
```

---

## 체크리스트

### Domain Layer
- [ ] DomainEvent 기본 클래스 정의
- [ ] 모든 도메인 이벤트 정의 (과거형 명명)
- [ ] EventSourcedAggregate 기본 클래스 구현
- [ ] Aggregate에서 이벤트 발행 (apply 메서드)
- [ ] 이벤트 핸들러 (_on_xxx 메서드) 구현

### Application Layer
- [ ] EventStorePort 인터페이스 정의
- [ ] SnapshotStorePort 인터페이스 정의 (필요시)
- [ ] EventPublisherPort 인터페이스 정의
- [ ] Command Handler 구현
- [ ] Query Handler 구현 (Read Model 조회)

### Infrastructure Layer
- [ ] Event Store 구현 (PostgreSQL 등)
- [ ] Snapshot Store 구현 (필요시)
- [ ] Event Publisher 구현 (RabbitMQ 등)
- [ ] Projection 구현
- [ ] Event Consumer 구현

### 테스트
- [ ] Aggregate 단위 테스트 (Given-When-Then)
- [ ] Event Store 통합 테스트
- [ ] Projection 테스트
- [ ] 동시성 테스트

---

**마지막 업데이트**: 2026-01-09
