# Clean Architecture Monitoring & Logging 가이드

**목적**: Clean Architecture 원칙을 준수하면서 효과적인 모니터링과 로깅 시스템 구축

---

## 목차
1. [개요](#1-개요)
2. [구조화된 로깅 (Structured Logging)](#2-구조화된-로깅-structured-logging)
3. [계층별 로깅 전략](#3-계층별-로깅-전략)
4. [Observability 3대 축](#4-observability-3대-축)
5. [메트릭 수집 및 모니터링](#5-메트릭-수집-및-모니터링)
6. [분산 추적 (Distributed Tracing)](#6-분산-추적-distributed-tracing)
7. [알림 및 대시보드](#7-알림-및-대시보드)
8. [보안 고려사항](#8-보안-고려사항)

---

## 1. 개요

### 1.1 Clean Architecture에서의 로깅 원칙

```
┌─────────────────────────────────────────────────────────────────┐
│                    Logging Architecture                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │              Infrastructure Layer                         │   │
│   │   LoggingAdapter, MetricsCollector, TracingProvider      │   │
│   │  ┌─────────────────────────────────────────────────┐    │   │
│   │  │              Application Layer                    │    │   │
│   │  │   LoggingPort (Interface), LogContext            │    │   │
│   │  │  ┌─────────────────────────────────────────┐    │    │   │
│   │  │  │           Domain Layer                   │    │    │   │
│   │  │  │   Domain Events (로깅 아님!)             │    │    │   │
│   │  │  └─────────────────────────────────────────┘    │    │   │
│   │  └─────────────────────────────────────────────────┘    │   │
│   └─────────────────────────────────────────────────────────┘   │
│                                                                  │
│   핵심: Domain Layer는 로깅에 의존하지 않음                       │
│         Application Layer에서 Port 정의                          │
│         Infrastructure Layer에서 Adapter 구현                    │
└─────────────────────────────────────────────────────────────────┘
```

### 1.2 의존성 원칙

```python
# ❌ 잘못된 예: Domain에서 직접 로깅
# domain/entities/order.py
import logging  # Domain이 Infrastructure에 의존

class Order:
    def confirm(self):
        logging.info("Order confirmed")  # ❌ 의존성 위반
        self.status = OrderStatus.CONFIRMED

# ✅ 올바른 예: Domain Event로 분리
# domain/entities/order.py
from domain.events import OrderConfirmed

class Order:
    def __init__(self):
        self._events: list[DomainEvent] = []

    def confirm(self):
        self.status = OrderStatus.CONFIRMED
        self._events.append(OrderConfirmed(order_id=self.id))  # ✅ 이벤트 발행

    def collect_events(self) -> list[DomainEvent]:
        events = self._events.copy()
        self._events.clear()
        return events
```

---

## 2. 구조화된 로깅 (Structured Logging)

### 2.1 로깅 포트 정의 (Application Layer)

```python
# application/ports/logging_port.py
from abc import ABC, abstractmethod
from typing import Any, Optional
from dataclasses import dataclass
from enum import Enum

class LogLevel(Enum):
    DEBUG = "debug"
    INFO = "info"
    WARNING = "warning"
    ERROR = "error"
    CRITICAL = "critical"

@dataclass
class LogContext:
    """구조화된 로그 컨텍스트"""
    correlation_id: Optional[str] = None
    user_id: Optional[str] = None
    tenant_id: Optional[str] = None
    service_name: Optional[str] = None
    operation: Optional[str] = None
    extra: dict[str, Any] = None

    def to_dict(self) -> dict[str, Any]:
        result = {}
        if self.correlation_id:
            result["correlation_id"] = self.correlation_id
        if self.user_id:
            result["user_id"] = self.user_id
        if self.tenant_id:
            result["tenant_id"] = self.tenant_id
        if self.service_name:
            result["service_name"] = self.service_name
        if self.operation:
            result["operation"] = self.operation
        if self.extra:
            result.update(self.extra)
        return result

class LoggingPort(ABC):
    """로깅 추상 인터페이스"""

    @abstractmethod
    def log(
        self,
        level: LogLevel,
        message: str,
        context: Optional[LogContext] = None,
        exception: Optional[Exception] = None
    ) -> None:
        pass

    def debug(self, message: str, context: Optional[LogContext] = None) -> None:
        self.log(LogLevel.DEBUG, message, context)

    def info(self, message: str, context: Optional[LogContext] = None) -> None:
        self.log(LogLevel.INFO, message, context)

    def warning(self, message: str, context: Optional[LogContext] = None) -> None:
        self.log(LogLevel.WARNING, message, context)

    def error(
        self,
        message: str,
        context: Optional[LogContext] = None,
        exception: Optional[Exception] = None
    ) -> None:
        self.log(LogLevel.ERROR, message, context, exception)

    def critical(
        self,
        message: str,
        context: Optional[LogContext] = None,
        exception: Optional[Exception] = None
    ) -> None:
        self.log(LogLevel.CRITICAL, message, context, exception)
```

### 2.2 Structlog 기반 어댑터 구현 (Infrastructure Layer)

```python
# infrastructure/logging/structlog_adapter.py
import structlog
from typing import Any, Optional
from application.ports.logging_port import LoggingPort, LogLevel, LogContext

class StructlogAdapter(LoggingPort):
    """Structlog 기반 로깅 어댑터"""

    def __init__(self, logger_name: str = "app"):
        self._logger = structlog.get_logger(logger_name)

    def log(
        self,
        level: LogLevel,
        message: str,
        context: Optional[LogContext] = None,
        exception: Optional[Exception] = None
    ) -> None:
        log_method = getattr(self._logger, level.value)

        extra = context.to_dict() if context else {}

        if exception:
            extra["exception"] = str(exception)
            extra["exception_type"] = type(exception).__name__

        log_method(message, **extra)

# infrastructure/logging/config.py
import structlog
import logging
import sys
from typing import Optional

def configure_structlog(
    service_name: str,
    log_level: str = "INFO",
    json_format: bool = True,
    add_timestamp: bool = True
) -> None:
    """Structlog 전역 설정"""

    # 프로세서 체인 구성
    processors = [
        structlog.contextvars.merge_contextvars,
        structlog.stdlib.add_log_level,
        structlog.stdlib.add_logger_name,
        structlog.processors.TimeStamper(fmt="iso") if add_timestamp else lambda *a, **kw: None,
        structlog.processors.StackInfoRenderer(),
        structlog.processors.UnicodeDecoder(),
    ]

    # 민감 정보 마스킹 프로세서
    processors.append(mask_sensitive_data)

    # 출력 형식
    if json_format:
        processors.append(structlog.processors.JSONRenderer())
    else:
        processors.append(structlog.dev.ConsoleRenderer(colors=True))

    structlog.configure(
        processors=processors,
        wrapper_class=structlog.make_filtering_bound_logger(
            getattr(logging, log_level.upper())
        ),
        context_class=dict,
        logger_factory=structlog.PrintLoggerFactory(),
        cache_logger_on_first_use=True,
    )

def mask_sensitive_data(
    logger: structlog.types.WrappedLogger,
    method_name: str,
    event_dict: dict
) -> dict:
    """민감 정보 마스킹 프로세서"""
    sensitive_keys = {
        "password", "token", "secret", "api_key", "authorization",
        "credit_card", "ssn", "phone", "email"
    }

    def mask_value(key: str, value: Any) -> Any:
        key_lower = key.lower()
        if any(s in key_lower for s in sensitive_keys):
            if isinstance(value, str) and len(value) > 4:
                return f"{value[:2]}***{value[-2:]}"
            return "***MASKED***"
        return value

    def mask_dict(d: dict) -> dict:
        return {k: mask_value(k, v) if not isinstance(v, dict) else mask_dict(v)
                for k, v in d.items()}

    return mask_dict(event_dict)
```

### 2.3 Context 전파 (Request-scoped)

```python
# infrastructure/logging/context_middleware.py
import uuid
from contextvars import ContextVar
from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request
import structlog

# Context Variables
correlation_id_var: ContextVar[str] = ContextVar("correlation_id", default="")
user_id_var: ContextVar[str] = ContextVar("user_id", default="")

class LoggingContextMiddleware(BaseHTTPMiddleware):
    """요청별 로깅 컨텍스트 설정 미들웨어"""

    async def dispatch(self, request: Request, call_next):
        # Correlation ID 추출 또는 생성
        correlation_id = request.headers.get(
            "X-Correlation-ID",
            str(uuid.uuid4())
        )
        correlation_id_var.set(correlation_id)

        # User ID 추출 (인증 후)
        user_id = getattr(request.state, "user_id", None)
        if user_id:
            user_id_var.set(user_id)

        # Structlog contextvars에 바인딩
        structlog.contextvars.clear_contextvars()
        structlog.contextvars.bind_contextvars(
            correlation_id=correlation_id,
            user_id=user_id,
            path=request.url.path,
            method=request.method,
        )

        response = await call_next(request)

        # 응답 헤더에 Correlation ID 추가
        response.headers["X-Correlation-ID"] = correlation_id

        return response

# 현재 컨텍스트 가져오기 유틸리티
def get_current_context() -> LogContext:
    """현재 요청의 로그 컨텍스트 반환"""
    from application.ports.logging_port import LogContext
    return LogContext(
        correlation_id=correlation_id_var.get(),
        user_id=user_id_var.get(),
    )
```

---

## 3. 계층별 로깅 전략

### 3.1 Domain Layer

```python
# domain/events/order_events.py
from dataclasses import dataclass
from datetime import datetime
from domain.events.base import DomainEvent

@dataclass
class OrderCreated(DomainEvent):
    order_id: str
    customer_id: str
    total_amount: float
    occurred_at: datetime = None

    def __post_init__(self):
        if self.occurred_at is None:
            self.occurred_at = datetime.utcnow()

@dataclass
class OrderConfirmed(DomainEvent):
    order_id: str
    confirmed_at: datetime = None

@dataclass
class PaymentFailed(DomainEvent):
    order_id: str
    reason: str
    amount: float

# Domain Layer는 로깅하지 않고 Event만 발행
# → Application Layer에서 Event를 수신하여 로깅
```

### 3.2 Application Layer (Use Cases)

```python
# application/use_cases/create_order.py
from dataclasses import dataclass
from application.ports.logging_port import LoggingPort, LogContext
from application.ports.order_repository import OrderRepository
from domain.entities.order import Order

@dataclass
class CreateOrderCommand:
    customer_id: str
    items: list[dict]

class CreateOrderUseCase:
    def __init__(
        self,
        order_repository: OrderRepository,
        logger: LoggingPort
    ):
        self._order_repository = order_repository
        self._logger = logger

    def execute(self, command: CreateOrderCommand) -> Order:
        context = LogContext(
            operation="create_order",
            extra={"customer_id": command.customer_id}
        )

        self._logger.info(
            "Creating order",
            context=context
        )

        try:
            order = Order.create(
                customer_id=command.customer_id,
                items=command.items
            )

            saved_order = self._order_repository.save(order)

            # Domain Event 처리
            for event in order.collect_events():
                self._logger.info(
                    f"Domain event: {type(event).__name__}",
                    context=LogContext(
                        operation="domain_event",
                        extra={"event_type": type(event).__name__, "order_id": str(order.id)}
                    )
                )

            self._logger.info(
                "Order created successfully",
                context=LogContext(
                    operation="create_order",
                    extra={"order_id": str(saved_order.id)}
                )
            )

            return saved_order

        except Exception as e:
            self._logger.error(
                "Failed to create order",
                context=context,
                exception=e
            )
            raise
```

### 3.3 Infrastructure Layer (Controllers)

```python
# infrastructure/web/controllers/order_controller.py
from fastapi import APIRouter, Depends, HTTPException
from application.use_cases.create_order import CreateOrderUseCase, CreateOrderCommand
from infrastructure.logging.context_middleware import get_current_context
import structlog

router = APIRouter(prefix="/orders", tags=["orders"])
logger = structlog.get_logger()

@router.post("/")
async def create_order(
    request: CreateOrderRequest,
    use_case: CreateOrderUseCase = Depends(get_create_order_use_case)
):
    """주문 생성 API"""
    # Controller에서는 요청/응답 로깅
    logger.info(
        "Received create order request",
        customer_id=request.customer_id,
        item_count=len(request.items)
    )

    try:
        command = CreateOrderCommand(
            customer_id=request.customer_id,
            items=request.items
        )
        order = use_case.execute(command)

        logger.info(
            "Order creation API completed",
            order_id=str(order.id),
            status="success"
        )

        return OrderResponse.from_entity(order)

    except ValidationError as e:
        logger.warning(
            "Order validation failed",
            error=str(e),
            status="validation_error"
        )
        raise HTTPException(status_code=400, detail=str(e))

    except Exception as e:
        logger.error(
            "Order creation API failed",
            error=str(e),
            status="error"
        )
        raise HTTPException(status_code=500, detail="Internal server error")
```

### 3.4 Repository Layer

```python
# infrastructure/persistence/postgres_order_repository.py
from application.ports.order_repository import OrderRepository
from application.ports.logging_port import LoggingPort, LogContext
from domain.entities.order import Order
import structlog

class PostgresOrderRepository(OrderRepository):
    def __init__(self, session_factory, logger: LoggingPort):
        self._session_factory = session_factory
        self._logger = logger

    def save(self, order: Order) -> Order:
        context = LogContext(
            operation="repository.save",
            extra={"entity": "Order", "order_id": str(order.id)}
        )

        self._logger.debug("Saving order to database", context=context)

        try:
            with self._session_factory() as session:
                model = OrderModel.from_entity(order)
                session.add(model)
                session.commit()
                session.refresh(model)

            self._logger.debug("Order saved successfully", context=context)
            return model.to_entity()

        except Exception as e:
            self._logger.error(
                "Failed to save order",
                context=context,
                exception=e
            )
            raise

    def find_by_id(self, order_id: str) -> Optional[Order]:
        context = LogContext(
            operation="repository.find_by_id",
            extra={"entity": "Order", "order_id": order_id}
        )

        self._logger.debug("Finding order by ID", context=context)

        # ... 구현
```

---

## 4. Observability 3대 축

### 4.1 개요

```
┌─────────────────────────────────────────────────────────────────┐
│                    Observability Pillars                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│    ┌─────────────┐   ┌─────────────┐   ┌─────────────┐         │
│    │    Logs     │   │   Metrics   │   │   Traces    │         │
│    │             │   │             │   │             │         │
│    │ 이벤트 기록  │   │ 수치 집계   │   │ 요청 추적   │         │
│    │ What?       │   │ How many?   │   │ Where?      │         │
│    │             │   │ How long?   │   │ Which path? │         │
│    └──────┬──────┘   └──────┬──────┘   └──────┬──────┘         │
│           │                 │                 │                 │
│           └────────────────┼────────────────┘                 │
│                            ↓                                    │
│                   ┌─────────────────┐                           │
│                   │  Correlation ID  │                          │
│                   │   (연결 고리)     │                          │
│                   └─────────────────┘                           │
│                                                                  │
│   Logs + Metrics + Traces = Full Observability                  │
└─────────────────────────────────────────────────────────────────┘
```

### 4.2 통합 Correlation

```python
# infrastructure/observability/correlation.py
import uuid
from contextvars import ContextVar
from opentelemetry import trace
from opentelemetry.trace import SpanContext

correlation_id_var: ContextVar[str] = ContextVar("correlation_id", default="")

class CorrelationManager:
    """Logs, Metrics, Traces 간 Correlation 관리"""

    @staticmethod
    def get_or_create_correlation_id() -> str:
        """현재 Correlation ID 또는 새로 생성"""
        existing = correlation_id_var.get()
        if existing:
            return existing

        # OpenTelemetry Trace ID 사용 (있는 경우)
        span = trace.get_current_span()
        if span and span.get_span_context().is_valid:
            trace_id = format(span.get_span_context().trace_id, '032x')
            correlation_id_var.set(trace_id)
            return trace_id

        # 새 ID 생성
        new_id = str(uuid.uuid4())
        correlation_id_var.set(new_id)
        return new_id

    @staticmethod
    def set_correlation_id(correlation_id: str) -> None:
        correlation_id_var.set(correlation_id)

    @staticmethod
    def get_correlation_id() -> str:
        return correlation_id_var.get()
```

---

## 5. 메트릭 수집 및 모니터링

### 5.1 메트릭 포트 정의 (Application Layer)

```python
# application/ports/metrics_port.py
from abc import ABC, abstractmethod
from typing import Optional, Dict, Any
from enum import Enum

class MetricType(Enum):
    COUNTER = "counter"
    GAUGE = "gauge"
    HISTOGRAM = "histogram"
    SUMMARY = "summary"

class MetricsPort(ABC):
    """메트릭 수집 추상 인터페이스"""

    @abstractmethod
    def increment_counter(
        self,
        name: str,
        value: float = 1.0,
        labels: Optional[Dict[str, str]] = None
    ) -> None:
        """카운터 증가"""
        pass

    @abstractmethod
    def set_gauge(
        self,
        name: str,
        value: float,
        labels: Optional[Dict[str, str]] = None
    ) -> None:
        """게이지 설정"""
        pass

    @abstractmethod
    def observe_histogram(
        self,
        name: str,
        value: float,
        labels: Optional[Dict[str, str]] = None
    ) -> None:
        """히스토그램 관측"""
        pass

    @abstractmethod
    def time(self, name: str, labels: Optional[Dict[str, str]] = None):
        """실행 시간 측정 컨텍스트 매니저"""
        pass
```

### 5.2 Prometheus 어댑터 구현 (Infrastructure Layer)

```python
# infrastructure/metrics/prometheus_adapter.py
from prometheus_client import Counter, Gauge, Histogram, Summary
from typing import Optional, Dict
from contextlib import contextmanager
import time
from application.ports.metrics_port import MetricsPort

class PrometheusMetricsAdapter(MetricsPort):
    """Prometheus 메트릭 어댑터"""

    def __init__(self, namespace: str = "app"):
        self._namespace = namespace
        self._counters: Dict[str, Counter] = {}
        self._gauges: Dict[str, Gauge] = {}
        self._histograms: Dict[str, Histogram] = {}

    def _get_or_create_counter(
        self,
        name: str,
        labels: Optional[Dict[str, str]] = None
    ) -> Counter:
        key = f"{self._namespace}_{name}"
        if key not in self._counters:
            label_names = list(labels.keys()) if labels else []
            self._counters[key] = Counter(
                key,
                f"{name} counter",
                label_names
            )
        return self._counters[key]

    def increment_counter(
        self,
        name: str,
        value: float = 1.0,
        labels: Optional[Dict[str, str]] = None
    ) -> None:
        counter = self._get_or_create_counter(name, labels)
        if labels:
            counter.labels(**labels).inc(value)
        else:
            counter.inc(value)

    def _get_or_create_gauge(
        self,
        name: str,
        labels: Optional[Dict[str, str]] = None
    ) -> Gauge:
        key = f"{self._namespace}_{name}"
        if key not in self._gauges:
            label_names = list(labels.keys()) if labels else []
            self._gauges[key] = Gauge(
                key,
                f"{name} gauge",
                label_names
            )
        return self._gauges[key]

    def set_gauge(
        self,
        name: str,
        value: float,
        labels: Optional[Dict[str, str]] = None
    ) -> None:
        gauge = self._get_or_create_gauge(name, labels)
        if labels:
            gauge.labels(**labels).set(value)
        else:
            gauge.set(value)

    def _get_or_create_histogram(
        self,
        name: str,
        labels: Optional[Dict[str, str]] = None,
        buckets: tuple = None
    ) -> Histogram:
        key = f"{self._namespace}_{name}"
        if key not in self._histograms:
            label_names = list(labels.keys()) if labels else []
            self._histograms[key] = Histogram(
                key,
                f"{name} histogram",
                label_names,
                buckets=buckets or Histogram.DEFAULT_BUCKETS
            )
        return self._histograms[key]

    def observe_histogram(
        self,
        name: str,
        value: float,
        labels: Optional[Dict[str, str]] = None
    ) -> None:
        histogram = self._get_or_create_histogram(name, labels)
        if labels:
            histogram.labels(**labels).observe(value)
        else:
            histogram.observe(value)

    @contextmanager
    def time(self, name: str, labels: Optional[Dict[str, str]] = None):
        """실행 시간 측정"""
        start = time.perf_counter()
        try:
            yield
        finally:
            duration = time.perf_counter() - start
            self.observe_histogram(f"{name}_duration_seconds", duration, labels)

# 비즈니스 메트릭 정의
class BusinessMetrics:
    """비즈니스 도메인 메트릭"""

    def __init__(self, metrics: MetricsPort):
        self._metrics = metrics

    def order_created(self, customer_type: str, amount: float) -> None:
        self._metrics.increment_counter(
            "orders_created_total",
            labels={"customer_type": customer_type}
        )
        self._metrics.observe_histogram(
            "order_amount",
            amount,
            labels={"customer_type": customer_type}
        )

    def order_failed(self, reason: str) -> None:
        self._metrics.increment_counter(
            "orders_failed_total",
            labels={"reason": reason}
        )

    def active_users(self, count: int) -> None:
        self._metrics.set_gauge("active_users", count)
```

### 5.3 FastAPI 메트릭 미들웨어

```python
# infrastructure/metrics/middleware.py
from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request
import time
from application.ports.metrics_port import MetricsPort

class MetricsMiddleware(BaseHTTPMiddleware):
    """HTTP 요청 메트릭 수집 미들웨어"""

    def __init__(self, app, metrics: MetricsPort):
        super().__init__(app)
        self._metrics = metrics

    async def dispatch(self, request: Request, call_next):
        start_time = time.perf_counter()

        response = await call_next(request)

        duration = time.perf_counter() - start_time

        labels = {
            "method": request.method,
            "path": self._normalize_path(request.url.path),
            "status_code": str(response.status_code),
        }

        # 요청 수 카운터
        self._metrics.increment_counter("http_requests_total", labels=labels)

        # 응답 시간 히스토그램
        self._metrics.observe_histogram(
            "http_request_duration_seconds",
            duration,
            labels=labels
        )

        return response

    def _normalize_path(self, path: str) -> str:
        """경로 정규화 (ID 파라미터 제거)"""
        import re
        # /orders/123 -> /orders/{id}
        return re.sub(r'/[0-9a-f-]{36}', '/{id}', path)
        return re.sub(r'/\d+', '/{id}', path)
```

### 5.4 권장 메트릭 (RED Method)

```python
# infrastructure/metrics/red_metrics.py
"""
RED Method: Rate, Errors, Duration
- 모든 서비스에 적용해야 하는 핵심 메트릭
"""

from prometheus_client import Counter, Histogram, Gauge

# Rate: 요청 수
http_requests_total = Counter(
    "http_requests_total",
    "Total HTTP requests",
    ["method", "path", "status_code"]
)

# Errors: 에러 수
http_errors_total = Counter(
    "http_errors_total",
    "Total HTTP errors (4xx, 5xx)",
    ["method", "path", "error_type"]
)

# Duration: 응답 시간
http_request_duration_seconds = Histogram(
    "http_request_duration_seconds",
    "HTTP request duration in seconds",
    ["method", "path"],
    buckets=[.005, .01, .025, .05, .075, .1, .25, .5, .75, 1.0, 2.5, 5.0, 7.5, 10.0]
)

# 추가 권장 메트릭
# Active connections (동시 연결 수)
active_connections = Gauge(
    "active_connections",
    "Number of active connections"
)

# Database connection pool
db_pool_size = Gauge(
    "db_pool_size",
    "Database connection pool size",
    ["pool_name"]
)

db_pool_in_use = Gauge(
    "db_pool_in_use",
    "Database connections in use",
    ["pool_name"]
)
```

---

## 6. 분산 추적 (Distributed Tracing)

### 6.1 OpenTelemetry 설정

```python
# infrastructure/tracing/otel_config.py
from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from opentelemetry.sdk.resources import Resource
from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor
from opentelemetry.instrumentation.sqlalchemy import SQLAlchemyInstrumentor
from opentelemetry.instrumentation.httpx import HTTPXClientInstrumentor

def configure_tracing(
    service_name: str,
    otlp_endpoint: str = "http://localhost:4317",
    sample_rate: float = 1.0
) -> None:
    """OpenTelemetry 분산 추적 설정"""

    # Resource 정의
    resource = Resource.create({
        "service.name": service_name,
        "service.version": "1.0.0",
        "deployment.environment": "production",
    })

    # TracerProvider 설정
    provider = TracerProvider(resource=resource)

    # OTLP Exporter (Jaeger, Tempo 등으로 전송)
    otlp_exporter = OTLPSpanExporter(endpoint=otlp_endpoint)
    provider.add_span_processor(BatchSpanProcessor(otlp_exporter))

    trace.set_tracer_provider(provider)

    # 자동 계측 활성화
    FastAPIInstrumentor.instrument()
    SQLAlchemyInstrumentor.instrument()
    HTTPXClientInstrumentor.instrument()

def get_tracer(name: str) -> trace.Tracer:
    """Tracer 인스턴스 반환"""
    return trace.get_tracer(name)
```

### 6.2 Tracing 포트 정의 (Application Layer)

```python
# application/ports/tracing_port.py
from abc import ABC, abstractmethod
from typing import Any, Optional, Dict
from contextlib import contextmanager

class TracingPort(ABC):
    """분산 추적 추상 인터페이스"""

    @abstractmethod
    @contextmanager
    def start_span(
        self,
        name: str,
        attributes: Optional[Dict[str, Any]] = None
    ):
        """새 Span 시작"""
        pass

    @abstractmethod
    def add_event(self, name: str, attributes: Optional[Dict[str, Any]] = None) -> None:
        """현재 Span에 이벤트 추가"""
        pass

    @abstractmethod
    def set_attribute(self, key: str, value: Any) -> None:
        """현재 Span에 속성 추가"""
        pass

    @abstractmethod
    def record_exception(self, exception: Exception) -> None:
        """예외 기록"""
        pass
```

### 6.3 OpenTelemetry 어댑터 구현

```python
# infrastructure/tracing/otel_adapter.py
from opentelemetry import trace
from opentelemetry.trace import Status, StatusCode
from typing import Any, Optional, Dict
from contextlib import contextmanager
from application.ports.tracing_port import TracingPort

class OpenTelemetryAdapter(TracingPort):
    """OpenTelemetry 분산 추적 어댑터"""

    def __init__(self, service_name: str):
        self._tracer = trace.get_tracer(service_name)

    @contextmanager
    def start_span(
        self,
        name: str,
        attributes: Optional[Dict[str, Any]] = None
    ):
        with self._tracer.start_as_current_span(name) as span:
            if attributes:
                for key, value in attributes.items():
                    span.set_attribute(key, value)
            try:
                yield span
            except Exception as e:
                span.set_status(Status(StatusCode.ERROR, str(e)))
                span.record_exception(e)
                raise

    def add_event(self, name: str, attributes: Optional[Dict[str, Any]] = None) -> None:
        span = trace.get_current_span()
        span.add_event(name, attributes or {})

    def set_attribute(self, key: str, value: Any) -> None:
        span = trace.get_current_span()
        span.set_attribute(key, value)

    def record_exception(self, exception: Exception) -> None:
        span = trace.get_current_span()
        span.record_exception(exception)
        span.set_status(Status(StatusCode.ERROR, str(exception)))
```

### 6.4 Use Case에서 Tracing 사용

```python
# application/use_cases/create_order.py
from application.ports.tracing_port import TracingPort

class CreateOrderUseCase:
    def __init__(
        self,
        order_repository: OrderRepository,
        logger: LoggingPort,
        tracer: TracingPort
    ):
        self._order_repository = order_repository
        self._logger = logger
        self._tracer = tracer

    def execute(self, command: CreateOrderCommand) -> Order:
        with self._tracer.start_span(
            "create_order",
            attributes={"customer_id": command.customer_id}
        ):
            self._tracer.add_event("validating_order")
            order = Order.create(
                customer_id=command.customer_id,
                items=command.items
            )

            with self._tracer.start_span("save_to_database"):
                saved_order = self._order_repository.save(order)

            self._tracer.add_event(
                "order_created",
                {"order_id": str(saved_order.id)}
            )

            return saved_order
```

---

## 7. 알림 및 대시보드

### 7.1 알림 규칙 (Prometheus Alerting Rules)

```yaml
# alerting/order_service_alerts.yml
groups:
  - name: order_service_alerts
    rules:
      # 높은 에러율
      - alert: HighErrorRate
        expr: |
          sum(rate(http_requests_total{status_code=~"5.."}[5m]))
          / sum(rate(http_requests_total[5m])) > 0.05
        for: 5m
        labels:
          severity: critical
        annotations:
          summary: "High error rate detected"
          description: "Error rate is {{ $value | humanizePercentage }} over 5 minutes"

      # 느린 응답 시간
      - alert: SlowResponseTime
        expr: |
          histogram_quantile(0.95,
            sum(rate(http_request_duration_seconds_bucket[5m])) by (le, path)
          ) > 2
        for: 10m
        labels:
          severity: warning
        annotations:
          summary: "Slow response time on {{ $labels.path }}"
          description: "95th percentile latency is {{ $value }}s"

      # 주문 생성 실패율
      - alert: HighOrderFailureRate
        expr: |
          sum(rate(orders_failed_total[5m]))
          / sum(rate(orders_created_total[5m])) > 0.1
        for: 5m
        labels:
          severity: critical
        annotations:
          summary: "High order failure rate"
          description: "{{ $value | humanizePercentage }} of orders are failing"

      # DB 연결 풀 고갈
      - alert: DatabasePoolExhausted
        expr: db_pool_in_use / db_pool_size > 0.9
        for: 2m
        labels:
          severity: warning
        annotations:
          summary: "Database connection pool nearly exhausted"
          description: "Pool usage is at {{ $value | humanizePercentage }}"
```

### 7.2 Grafana 대시보드 JSON

```json
{
  "dashboard": {
    "title": "Order Service Dashboard",
    "panels": [
      {
        "title": "Request Rate",
        "type": "graph",
        "targets": [
          {
            "expr": "sum(rate(http_requests_total[5m])) by (path)",
            "legendFormat": "{{ path }}"
          }
        ]
      },
      {
        "title": "Error Rate",
        "type": "stat",
        "targets": [
          {
            "expr": "sum(rate(http_requests_total{status_code=~\"5..\"}[5m])) / sum(rate(http_requests_total[5m])) * 100"
          }
        ],
        "fieldConfig": {
          "defaults": {
            "unit": "percent",
            "thresholds": {
              "steps": [
                {"value": 0, "color": "green"},
                {"value": 1, "color": "yellow"},
                {"value": 5, "color": "red"}
              ]
            }
          }
        }
      },
      {
        "title": "Response Time (p95)",
        "type": "graph",
        "targets": [
          {
            "expr": "histogram_quantile(0.95, sum(rate(http_request_duration_seconds_bucket[5m])) by (le, path))",
            "legendFormat": "{{ path }}"
          }
        ]
      },
      {
        "title": "Orders Created",
        "type": "stat",
        "targets": [
          {
            "expr": "sum(increase(orders_created_total[24h]))"
          }
        ]
      }
    ]
  }
}
```

### 7.3 Health Check 엔드포인트

```python
# infrastructure/web/health.py
from fastapi import APIRouter, Response
from enum import Enum
from dataclasses import dataclass
from typing import Dict, Any
import asyncio

router = APIRouter(tags=["health"])

class HealthStatus(Enum):
    HEALTHY = "healthy"
    DEGRADED = "degraded"
    UNHEALTHY = "unhealthy"

@dataclass
class ComponentHealth:
    name: str
    status: HealthStatus
    details: Dict[str, Any] = None

class HealthChecker:
    def __init__(self, db_session_factory, redis_client):
        self._db_session_factory = db_session_factory
        self._redis_client = redis_client

    async def check_database(self) -> ComponentHealth:
        try:
            async with self._db_session_factory() as session:
                await session.execute("SELECT 1")
            return ComponentHealth("database", HealthStatus.HEALTHY)
        except Exception as e:
            return ComponentHealth(
                "database",
                HealthStatus.UNHEALTHY,
                {"error": str(e)}
            )

    async def check_redis(self) -> ComponentHealth:
        try:
            await self._redis_client.ping()
            return ComponentHealth("redis", HealthStatus.HEALTHY)
        except Exception as e:
            return ComponentHealth(
                "redis",
                HealthStatus.UNHEALTHY,
                {"error": str(e)}
            )

    async def check_all(self) -> tuple[HealthStatus, list[ComponentHealth]]:
        checks = await asyncio.gather(
            self.check_database(),
            self.check_redis(),
            return_exceptions=True
        )

        components = []
        overall = HealthStatus.HEALTHY

        for check in checks:
            if isinstance(check, Exception):
                components.append(ComponentHealth(
                    "unknown",
                    HealthStatus.UNHEALTHY,
                    {"error": str(check)}
                ))
                overall = HealthStatus.UNHEALTHY
            else:
                components.append(check)
                if check.status == HealthStatus.UNHEALTHY:
                    overall = HealthStatus.UNHEALTHY
                elif check.status == HealthStatus.DEGRADED and overall == HealthStatus.HEALTHY:
                    overall = HealthStatus.DEGRADED

        return overall, components

@router.get("/health")
async def health_check(checker: HealthChecker = Depends(get_health_checker)):
    overall, components = await checker.check_all()

    response_data = {
        "status": overall.value,
        "components": {
            c.name: {"status": c.status.value, "details": c.details}
            for c in components
        }
    }

    status_code = 200 if overall == HealthStatus.HEALTHY else 503
    return Response(
        content=json.dumps(response_data),
        media_type="application/json",
        status_code=status_code
    )

@router.get("/health/live")
async def liveness():
    """Kubernetes Liveness Probe"""
    return {"status": "alive"}

@router.get("/health/ready")
async def readiness(checker: HealthChecker = Depends(get_health_checker)):
    """Kubernetes Readiness Probe"""
    overall, _ = await checker.check_all()
    if overall == HealthStatus.UNHEALTHY:
        return Response(status_code=503)
    return {"status": "ready"}
```

---

## 8. 보안 고려사항

### 8.1 민감 정보 처리

```python
# infrastructure/logging/sanitizers.py
import re
from typing import Any, Dict, Set

class LogSanitizer:
    """로그 데이터 살균 (민감 정보 제거)"""

    SENSITIVE_PATTERNS = {
        "email": re.compile(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'),
        "phone": re.compile(r'\b\d{3}[-.]?\d{4}[-.]?\d{4}\b'),
        "card": re.compile(r'\b\d{4}[-\s]?\d{4}[-\s]?\d{4}[-\s]?\d{4}\b'),
        "ssn": re.compile(r'\b\d{6}[-]?\d{7}\b'),  # 주민등록번호
        "jwt": re.compile(r'eyJ[a-zA-Z0-9_-]*\.eyJ[a-zA-Z0-9_-]*\.[a-zA-Z0-9_-]*'),
    }

    SENSITIVE_KEYS: Set[str] = {
        "password", "token", "secret", "api_key", "authorization",
        "credit_card", "ssn", "phone", "email", "bearer"
    }

    @classmethod
    def sanitize(cls, data: Any) -> Any:
        if isinstance(data, dict):
            return cls._sanitize_dict(data)
        elif isinstance(data, str):
            return cls._sanitize_string(data)
        elif isinstance(data, (list, tuple)):
            return type(data)(cls.sanitize(item) for item in data)
        return data

    @classmethod
    def _sanitize_dict(cls, data: Dict) -> Dict:
        result = {}
        for key, value in data.items():
            if cls._is_sensitive_key(key):
                result[key] = cls._mask_value(value)
            else:
                result[key] = cls.sanitize(value)
        return result

    @classmethod
    def _sanitize_string(cls, value: str) -> str:
        for pattern_name, pattern in cls.SENSITIVE_PATTERNS.items():
            value = pattern.sub(f"[REDACTED:{pattern_name.upper()}]", value)
        return value

    @classmethod
    def _is_sensitive_key(cls, key: str) -> bool:
        key_lower = key.lower()
        return any(s in key_lower for s in cls.SENSITIVE_KEYS)

    @classmethod
    def _mask_value(cls, value: Any) -> str:
        if isinstance(value, str):
            if len(value) > 4:
                return f"{value[:2]}***{value[-2:]}"
        return "***MASKED***"
```

### 8.2 로그 접근 제어

```yaml
# 로그 접근 권한 정책
log_access_policy:
  production_logs:
    - role: sre
      access: read
    - role: security
      access: read
    - role: developer
      access: read_filtered  # 민감 정보 마스킹된 로그만

  audit_logs:
    - role: security
      access: read
    - role: compliance
      access: read

  debug_logs:
    - role: developer
      access: read
      environment: [development, staging]
```

### 8.3 감사 로깅 (Audit Logging)

```python
# infrastructure/logging/audit_logger.py
from dataclasses import dataclass
from datetime import datetime
from typing import Any, Optional
from enum import Enum
import json

class AuditAction(Enum):
    CREATE = "create"
    READ = "read"
    UPDATE = "update"
    DELETE = "delete"
    LOGIN = "login"
    LOGOUT = "logout"
    PERMISSION_CHANGE = "permission_change"

@dataclass
class AuditEvent:
    action: AuditAction
    actor_id: str
    actor_type: str  # user, service, system
    resource_type: str
    resource_id: str
    timestamp: datetime
    success: bool
    ip_address: Optional[str] = None
    user_agent: Optional[str] = None
    changes: Optional[dict] = None
    reason: Optional[str] = None

class AuditLogger:
    """감사 로그 전용 로거"""

    def __init__(self, storage):
        self._storage = storage

    def log(self, event: AuditEvent) -> None:
        audit_record = {
            "timestamp": event.timestamp.isoformat(),
            "action": event.action.value,
            "actor": {
                "id": event.actor_id,
                "type": event.actor_type,
            },
            "resource": {
                "type": event.resource_type,
                "id": event.resource_id,
            },
            "success": event.success,
            "metadata": {
                "ip_address": event.ip_address,
                "user_agent": event.user_agent,
            },
            "changes": event.changes,
            "reason": event.reason,
        }

        # 감사 로그는 변조 방지를 위해 별도 저장소에 기록
        self._storage.append(audit_record)

    def log_data_access(
        self,
        actor_id: str,
        resource_type: str,
        resource_id: str,
        fields_accessed: list[str],
        ip_address: str = None
    ) -> None:
        """민감 데이터 접근 로깅"""
        event = AuditEvent(
            action=AuditAction.READ,
            actor_id=actor_id,
            actor_type="user",
            resource_type=resource_type,
            resource_id=resource_id,
            timestamp=datetime.utcnow(),
            success=True,
            ip_address=ip_address,
            changes={"fields_accessed": fields_accessed}
        )
        self.log(event)
```

---

## 디렉토리 구조 요약

```
src/
├── application/
│   └── ports/
│       ├── logging_port.py      # 로깅 추상 인터페이스
│       ├── metrics_port.py      # 메트릭 추상 인터페이스
│       └── tracing_port.py      # 트레이싱 추상 인터페이스
│
└── infrastructure/
    ├── logging/
    │   ├── structlog_adapter.py # Structlog 어댑터
    │   ├── config.py            # 로깅 설정
    │   ├── context_middleware.py # 컨텍스트 미들웨어
    │   ├── sanitizers.py        # 민감 정보 살균
    │   └── audit_logger.py      # 감사 로깅
    │
    ├── metrics/
    │   ├── prometheus_adapter.py # Prometheus 어댑터
    │   ├── middleware.py        # 메트릭 미들웨어
    │   └── red_metrics.py       # RED 메트릭 정의
    │
    ├── tracing/
    │   ├── otel_config.py       # OpenTelemetry 설정
    │   └── otel_adapter.py      # OpenTelemetry 어댑터
    │
    └── observability/
        └── correlation.py       # Correlation ID 관리
```

---

## 체크리스트

### 로깅
- [ ] Structlog 또는 동등한 구조화 로깅 라이브러리 사용
- [ ] LoggingPort 추상화로 의존성 역전
- [ ] 요청별 Correlation ID 전파
- [ ] 민감 정보 마스킹 처리
- [ ] 계층별 적절한 로그 레벨 사용

### 메트릭
- [ ] RED Method (Rate, Error, Duration) 메트릭 구현
- [ ] Prometheus 또는 호환 시스템 연동
- [ ] 비즈니스 메트릭 정의 및 수집
- [ ] 메트릭 미들웨어 적용

### 트레이싱
- [ ] OpenTelemetry 설정
- [ ] 자동 계측 (FastAPI, SQLAlchemy, HTTP Client)
- [ ] 수동 Span 생성 (Use Case 레벨)
- [ ] Jaeger/Tempo 등 백엔드 연동

### 알림
- [ ] 핵심 알림 규칙 정의 (에러율, 응답시간, 비즈니스 메트릭)
- [ ] 알림 채널 설정 (Slack, PagerDuty 등)
- [ ] 대시보드 구성

### 보안
- [ ] 민감 정보 로깅 방지
- [ ] 감사 로깅 구현
- [ ] 로그 접근 제어

---

**마지막 업데이트**: 2026-01-09
