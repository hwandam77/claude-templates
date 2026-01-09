# 테스트 전략 가이드

> Clean Architecture 계층별 테스트 접근법

---

## 테스트 피라미드

```
        /\
       /  \
      / E2E \           ← 적음 (느림, 비용 높음)
     /------\
    /        \
   /Integration\        ← 중간
  /--------------\
 /                \
/    Unit Tests    \    ← 많음 (빠름, 비용 낮음)
--------------------
```

---

## 계층별 테스트 전략

| 계층 | 테스트 유형 | 도구 | 격리 수준 | 실행 속도 |
|------|------------|------|-----------|----------|
| **Domain** | 단위 테스트 | pytest | 완전 격리 (Mock 불필요) | 매우 빠름 |
| **Application** | 단위 테스트 | pytest + Mock | Repository Mock | 빠름 |
| **Infrastructure** | 통합 테스트 | pytest + testcontainers | 실제 DB (Docker) | 느림 |
| **Web API** | E2E 테스트 | pytest + TestClient / playwright | 전체 스택 | 매우 느림 |

---

## 테스트 디렉토리 구조

```
tests/
├── unit/
│   ├── domain/               # Entity, ValueObject 단위 테스트
│   │   ├── test_user.py
│   │   ├── test_order.py
│   │   └── test_value_objects.py
│   └── application/          # UseCase 단위 테스트 (Mock Repository)
│       ├── test_create_user.py
│       ├── test_create_order.py
│       └── test_confirm_order.py
├── integration/
│   └── infrastructure/       # Repository 통합 테스트 (실제 DB)
│       ├── test_user_repository.py
│       └── test_order_repository.py
├── e2e/
│   └── api/                  # API E2E 테스트
│       ├── test_user_api.py
│       └── test_order_api.py
├── fixtures/                 # 공통 테스트 데이터
│   ├── user_fixtures.py
│   └── order_fixtures.py
└── conftest.py               # pytest 전역 설정
```

---

## Domain 계층 단위 테스트

> **특징**: Mock 불필요, 순수 Python 테스트

### Entity 테스트
```python
# tests/unit/domain/test_user.py
import pytest
from domain.entities.user import User
from domain.exceptions import ValueError

class TestUser:
    """User Entity 단위 테스트"""

    def test_user_creation_success(self):
        """정상적인 사용자 생성"""
        user = User(name="홍길동", email="hong@example.com")

        assert user.name == "홍길동"
        assert user.email == "hong@example.com"
        assert user.is_active is True
        assert user.id is not None
        assert user.created_at is not None

    def test_user_creation_with_short_name_fails(self):
        """이름이 너무 짧으면 실패"""
        with pytest.raises(ValueError, match="Name must be at least 2 characters"):
            User(name="A", email="test@example.com")

    def test_user_creation_with_invalid_email_fails(self):
        """잘못된 이메일 형식이면 실패"""
        with pytest.raises(ValueError, match="Invalid email format"):
            User(name="홍길동", email="invalid-email")

    def test_deactivate_user(self):
        """사용자 비활성화"""
        user = User(name="홍길동", email="hong@example.com")

        user.deactivate()

        assert user.is_active is False

    def test_update_email(self):
        """이메일 변경"""
        user = User(name="홍길동", email="old@example.com")

        user.update_email("new@example.com")

        assert user.email == "new@example.com"

    def test_update_email_with_invalid_format_fails(self):
        """잘못된 형식으로 이메일 변경 시 실패"""
        user = User(name="홍길동", email="hong@example.com")

        with pytest.raises(ValueError, match="Invalid email format"):
            user.update_email("invalid")
```

### Value Object 테스트
```python
# tests/unit/domain/test_value_objects.py
import pytest
from decimal import Decimal
from domain.value_objects.email import Email
from domain.value_objects.money import Money

class TestEmail:
    """Email Value Object 테스트"""

    def test_valid_email(self):
        email = Email("test@example.com")
        assert str(email) == "test@example.com"
        assert email.domain == "example.com"

    def test_invalid_email_raises_error(self):
        with pytest.raises(ValueError, match="Invalid email format"):
            Email("invalid-email")

    def test_email_equality(self):
        """동일한 값이면 같음 (Value Object 특성)"""
        email1 = Email("test@example.com")
        email2 = Email("test@example.com")
        assert email1 == email2

class TestMoney:
    """Money Value Object 테스트"""

    def test_money_creation(self):
        money = Money(Decimal("1000"))
        assert money.amount == Decimal("1000")
        assert money.currency == "KRW"

    def test_negative_amount_raises_error(self):
        with pytest.raises(ValueError, match="Amount cannot be negative"):
            Money(Decimal("-100"))

    def test_money_addition(self):
        money1 = Money(Decimal("1000"))
        money2 = Money(Decimal("500"))
        result = money1.add(money2)
        assert result.amount == Decimal("1500")

    def test_money_addition_different_currency_fails(self):
        krw = Money(Decimal("1000"), "KRW")
        usd = Money(Decimal("10"), "USD")
        with pytest.raises(ValueError, match="Cannot add different currencies"):
            krw.add(usd)

    def test_money_multiplication(self):
        money = Money(Decimal("1000"))
        result = money.multiply(Decimal("3"))
        assert result.amount == Decimal("3000")
```

### Aggregate 테스트
```python
# tests/unit/domain/test_order.py
import pytest
from decimal import Decimal
from domain.entities.order import Order, OrderStatus
from domain.entities.order_item import OrderItem
from domain.value_objects.money import Money
from domain.exceptions import InvalidOperationError

class TestOrder:
    """Order Aggregate Root 테스트"""

    @pytest.fixture
    def order(self):
        return Order(user_id="user-123")

    @pytest.fixture
    def order_item(self):
        return OrderItem(
            product_id="prod-1",
            quantity=2,
            price=Money(Decimal("10000"))
        )

    def test_order_creation(self, order):
        assert order.user_id == "user-123"
        assert order.status == OrderStatus.PENDING
        assert order.items == []

    def test_add_item_to_pending_order(self, order, order_item):
        order.add_item(order_item)
        assert len(order.items) == 1
        assert order.items[0].product_id == "prod-1"

    def test_cannot_add_item_to_confirmed_order(self, order, order_item):
        order.add_item(order_item)
        order.confirm()

        with pytest.raises(InvalidOperationError, match="Cannot add item to non-pending order"):
            order.add_item(order_item)

    def test_total_amount_calculation(self, order):
        order.add_item(OrderItem("prod-1", 2, Money(Decimal("10000"))))  # 20000
        order.add_item(OrderItem("prod-2", 1, Money(Decimal("5000"))))   # 5000

        total = order.total_amount()
        assert total.amount == Decimal("25000")

    def test_confirm_order_success(self, order, order_item):
        order.add_item(order_item)
        order.confirm()
        assert order.status == OrderStatus.CONFIRMED

    def test_cannot_confirm_empty_order(self, order):
        with pytest.raises(InvalidOperationError, match="Cannot confirm empty order"):
            order.confirm()

    def test_cancel_pending_order(self, order, order_item):
        order.add_item(order_item)
        order.cancel()
        assert order.status == OrderStatus.CANCELLED
```

---

## Application 계층 단위 테스트

> **특징**: Repository Mock 사용, 비즈니스 로직 검증

```python
# tests/unit/application/test_create_user.py
import pytest
from unittest.mock import Mock, MagicMock
from application.use_cases.create_user import CreateUserUseCase
from application.dto.user_dto import CreateUserRequest
from domain.entities.user import User
from domain.exceptions import UserAlreadyExistsError

class TestCreateUserUseCase:
    """CreateUserUseCase 단위 테스트"""

    @pytest.fixture
    def mock_repo(self):
        return Mock()

    @pytest.fixture
    def use_case(self, mock_repo):
        return CreateUserUseCase(mock_repo)

    @pytest.fixture
    def valid_request(self):
        return CreateUserRequest(name="홍길동", email="hong@example.com")

    def test_create_user_success(self, use_case, mock_repo, valid_request):
        """정상적인 사용자 생성"""
        # Arrange
        mock_repo.exists_by_email.return_value = False
        mock_repo.save.return_value = User(
            id="user-123",
            name="홍길동",
            email="hong@example.com"
        )

        # Act
        result = use_case.execute(valid_request)

        # Assert
        assert result.user_id == "user-123"
        assert result.name == "홍길동"
        assert result.email == "hong@example.com"
        mock_repo.exists_by_email.assert_called_once_with("hong@example.com")
        mock_repo.save.assert_called_once()

    def test_create_user_with_existing_email_fails(self, use_case, mock_repo, valid_request):
        """이미 존재하는 이메일로 생성 시 실패"""
        # Arrange
        mock_repo.exists_by_email.return_value = True

        # Act & Assert
        with pytest.raises(UserAlreadyExistsError, match="already exists"):
            use_case.execute(valid_request)

        mock_repo.save.assert_not_called()
```

```python
# tests/unit/application/test_create_order.py
import pytest
from unittest.mock import Mock
from decimal import Decimal
from application.use_cases.create_order import CreateOrderUseCase
from application.dto.order_dto import CreateOrderRequest, OrderItemRequest
from domain.entities.user import User
from domain.entities.order import Order
from domain.exceptions import UserNotFoundError

class TestCreateOrderUseCase:
    """CreateOrderUseCase 단위 테스트"""

    @pytest.fixture
    def mock_order_repo(self):
        return Mock()

    @pytest.fixture
    def mock_user_repo(self):
        return Mock()

    @pytest.fixture
    def mock_notification(self):
        return Mock()

    @pytest.fixture
    def use_case(self, mock_order_repo, mock_user_repo, mock_notification):
        return CreateOrderUseCase(
            order_repo=mock_order_repo,
            user_repo=mock_user_repo,
            notification_service=mock_notification
        )

    @pytest.fixture
    def valid_request(self):
        return CreateOrderRequest(
            user_id="user-123",
            items=[
                OrderItemRequest(product_id="prod-1", quantity=2, price=Decimal("10000")),
                OrderItemRequest(product_id="prod-2", quantity=1, price=Decimal("5000"))
            ]
        )

    def test_create_order_success(self, use_case, mock_order_repo, mock_user_repo,
                                   mock_notification, valid_request):
        """정상적인 주문 생성"""
        # Arrange
        mock_user = User(id="user-123", name="홍길동", email="hong@example.com")
        mock_user_repo.find_by_id.return_value = mock_user

        def save_order(order):
            order.id = "order-456"
            return order
        mock_order_repo.save.side_effect = save_order

        # Act
        result = use_case.execute(valid_request)

        # Assert
        assert result.order_id == "order-456"
        assert result.total_amount == Decimal("25000")  # 10000*2 + 5000*1
        mock_notification.send_order_created.assert_called_once()

    def test_create_order_with_invalid_user_fails(self, use_case, mock_user_repo, valid_request):
        """존재하지 않는 사용자로 주문 시 실패"""
        # Arrange
        mock_user_repo.find_by_id.return_value = None

        # Act & Assert
        with pytest.raises(UserNotFoundError):
            use_case.execute(valid_request)
```

---

## Infrastructure 계층 통합 테스트

> **특징**: 실제 DB 사용 (Docker), testcontainers 활용

### 사전 설정
```bash
pip install testcontainers pytest-asyncio
```

### 통합 테스트 예시
```python
# tests/integration/infrastructure/test_user_repository.py
import pytest
from testcontainers.postgres import PostgresContainer
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from infrastructure.persistence.user_repository_impl import UserRepositoryImpl
from infrastructure.persistence.models import Base, UserModel
from domain.entities.user import User

class TestUserRepositoryIntegration:
    """UserRepository 통합 테스트 (실제 PostgreSQL)"""

    @pytest.fixture(scope="class")
    def postgres_container(self):
        """PostgreSQL Docker 컨테이너 시작"""
        with PostgresContainer("postgres:15") as postgres:
            yield postgres

    @pytest.fixture
    def db_session(self, postgres_container):
        """테스트용 DB 세션"""
        engine = create_engine(postgres_container.get_connection_url())
        Base.metadata.create_all(engine)

        Session = sessionmaker(bind=engine)
        session = Session()

        yield session

        session.rollback()
        session.close()

    @pytest.fixture
    def repository(self, db_session):
        return UserRepositoryImpl(db_session)

    def test_save_and_find_user(self, repository):
        """사용자 저장 및 조회"""
        # Arrange
        user = User(name="홍길동", email="hong@example.com")

        # Act
        saved_user = repository.save(user)
        found_user = repository.find_by_id(saved_user.id)

        # Assert
        assert found_user is not None
        assert found_user.name == "홍길동"
        assert found_user.email == "hong@example.com"

    def test_find_by_email(self, repository):
        """이메일로 사용자 조회"""
        # Arrange
        user = User(name="김철수", email="kim@example.com")
        repository.save(user)

        # Act
        found_user = repository.find_by_email("kim@example.com")

        # Assert
        assert found_user is not None
        assert found_user.name == "김철수"

    def test_exists_by_email(self, repository):
        """이메일 존재 여부 확인"""
        # Arrange
        user = User(name="이영희", email="lee@example.com")
        repository.save(user)

        # Act & Assert
        assert repository.exists_by_email("lee@example.com") is True
        assert repository.exists_by_email("nonexistent@example.com") is False

    def test_find_nonexistent_user_returns_none(self, repository):
        """존재하지 않는 사용자 조회 시 None 반환"""
        result = repository.find_by_id("nonexistent-id")
        assert result is None
```

---

## E2E API 테스트

> **특징**: 전체 스택 테스트, HTTP 요청/응답 검증

```python
# tests/e2e/api/test_user_api.py
import pytest
from fastapi.testclient import TestClient
from main import app

class TestUserAPI:
    """User API E2E 테스트"""

    @pytest.fixture
    def client(self):
        return TestClient(app)

    def test_create_user_endpoint(self, client):
        """POST /users - 사용자 생성"""
        # Act
        response = client.post(
            "/users",
            json={"name": "홍길동", "email": "hong@example.com"}
        )

        # Assert
        assert response.status_code == 201
        data = response.json()
        assert data["name"] == "홍길동"
        assert data["email"] == "hong@example.com"
        assert "user_id" in data

    def test_create_user_with_invalid_email(self, client):
        """잘못된 이메일로 생성 시 400 에러"""
        response = client.post(
            "/users",
            json={"name": "홍길동", "email": "invalid-email"}
        )

        assert response.status_code == 422  # Validation Error

    def test_create_user_with_duplicate_email(self, client):
        """중복 이메일로 생성 시 409 에러"""
        # 첫 번째 생성
        client.post("/users", json={"name": "홍길동", "email": "dup@example.com"})

        # 중복 생성 시도
        response = client.post(
            "/users",
            json={"name": "김철수", "email": "dup@example.com"}
        )

        assert response.status_code == 409
        assert "already exists" in response.json()["message"]

    def test_get_user_endpoint(self, client):
        """GET /users/{id} - 사용자 조회"""
        # 사용자 생성
        create_response = client.post(
            "/users",
            json={"name": "테스트", "email": "test@example.com"}
        )
        user_id = create_response.json()["user_id"]

        # 조회
        response = client.get(f"/users/{user_id}")

        assert response.status_code == 200
        assert response.json()["name"] == "테스트"

    def test_get_nonexistent_user_returns_404(self, client):
        """존재하지 않는 사용자 조회 시 404"""
        response = client.get("/users/nonexistent-id")

        assert response.status_code == 404
```

---

## 테스트 실행 명령어

```bash
# 단위 테스트만 (빠름)
pytest tests/unit/ -v

# 통합 테스트 (Docker 필요)
pytest tests/integration/ -v --tb=short

# E2E 테스트
pytest tests/e2e/ -v

# 전체 테스트 + 커버리지
pytest tests/ -v --cov=src --cov-report=html

# 특정 파일/클래스만
pytest tests/unit/domain/test_user.py -v
pytest tests/unit/domain/test_user.py::TestUser -v
pytest tests/unit/domain/test_user.py::TestUser::test_user_creation_success -v

# 병렬 실행 (pytest-xdist 필요)
pytest tests/unit/ -n auto
```

---

## pytest 설정

```ini
# pytest.ini
[pytest]
testpaths = tests
python_files = test_*.py
python_classes = Test*
python_functions = test_*
addopts = -v --strict-markers
markers =
    unit: Unit tests (fast, no external dependencies)
    integration: Integration tests (requires Docker)
    e2e: End-to-end tests (full stack)
    slow: Slow tests
```

```python
# tests/conftest.py
import pytest

def pytest_configure(config):
    config.addinivalue_line("markers", "unit: Unit tests")
    config.addinivalue_line("markers", "integration: Integration tests")
    config.addinivalue_line("markers", "e2e: E2E tests")
```

---

## 고급 Mocking 전략

> Clean Architecture에서 효과적인 테스트 더블(Test Double) 사용법

### Mock vs Fake vs Stub 선택 가이드

| 테스트 더블 | 용도 | 장점 | 단점 | 사용 시점 |
|------------|------|------|------|----------|
| **Mock** | 호출 검증 | 상호작용 검증 가능 | 구현과 결합 | 협력 객체 호출 검증 |
| **Stub** | 미리 정해진 응답 | 단순함 | 동작 검증 불가 | 고정 응답 필요 시 |
| **Fake** | 간단한 동작 구현 | 현실적 동작 | 유지보수 필요 | 복잡한 협력 객체 |
| **Spy** | 실제 객체 + 기록 | 실제 동작 유지 | 외부 의존성 | 일부 동작만 검증 |

### Pattern 1: Fake Repository (권장)

> **장점**: 현실적인 동작, 테스트 가독성 향상, 통합 테스트 없이 상태 검증

```python
# tests/fakes/fake_user_repository.py
from typing import Dict, Optional, List
from application.interfaces.user_repository import UserRepository
from domain.entities.user import User

class FakeUserRepository(UserRepository):
    """메모리 기반 Fake Repository - 실제 Repository처럼 동작"""

    def __init__(self):
        self._users: Dict[str, User] = {}
        self._email_index: Dict[str, str] = {}  # email -> user_id

    def save(self, user: User) -> User:
        self._users[user.id] = user
        self._email_index[user.email] = user.id
        return user

    def find_by_id(self, user_id: str) -> Optional[User]:
        return self._users.get(user_id)

    def find_by_email(self, email: str) -> Optional[User]:
        user_id = self._email_index.get(email)
        return self._users.get(user_id) if user_id else None

    def exists_by_email(self, email: str) -> bool:
        return email in self._email_index

    def delete(self, user_id: str) -> bool:
        if user_id in self._users:
            user = self._users.pop(user_id)
            self._email_index.pop(user.email, None)
            return True
        return False

    # 테스트 헬퍼 메서드
    def count(self) -> int:
        return len(self._users)

    def clear(self) -> None:
        self._users.clear()
        self._email_index.clear()

    def get_all(self) -> List[User]:
        return list(self._users.values())
```

```python
# tests/unit/application/test_create_user_with_fake.py
import pytest
from tests.fakes.fake_user_repository import FakeUserRepository
from application.use_cases.create_user import CreateUserUseCase
from application.dto.user_dto import CreateUserRequest
from domain.exceptions import UserAlreadyExistsError

class TestCreateUserUseCaseWithFake:
    """Fake Repository를 사용한 UseCase 테스트"""

    @pytest.fixture
    def fake_repo(self):
        return FakeUserRepository()

    @pytest.fixture
    def use_case(self, fake_repo):
        return CreateUserUseCase(fake_repo)

    def test_create_user_success(self, use_case, fake_repo):
        """사용자 생성 후 실제 저장 확인"""
        request = CreateUserRequest(name="홍길동", email="hong@example.com")

        result = use_case.execute(request)

        # 상태 기반 검증 (Mock과 달리 실제 저장 확인)
        assert fake_repo.count() == 1
        saved_user = fake_repo.find_by_id(result.user_id)
        assert saved_user is not None
        assert saved_user.name == "홍길동"

    def test_duplicate_email_rejected(self, use_case, fake_repo):
        """중복 이메일 거부 - 실제 상태 기반"""
        # 첫 번째 사용자 생성
        use_case.execute(CreateUserRequest(name="홍길동", email="hong@example.com"))

        # 중복 이메일로 생성 시도
        with pytest.raises(UserAlreadyExistsError):
            use_case.execute(CreateUserRequest(name="김철수", email="hong@example.com"))

        # 하나만 저장됨 확인
        assert fake_repo.count() == 1
```

### Pattern 2: Mock Factory Pattern

> 반복되는 Mock 설정을 팩토리로 추출하여 재사용

```python
# tests/factories/mock_factory.py
from unittest.mock import Mock, MagicMock
from typing import Optional, List
from domain.entities.user import User
from domain.entities.order import Order

class MockFactory:
    """Mock 객체 생성 팩토리"""

    @staticmethod
    def user_repository(
        find_by_id_returns: Optional[User] = None,
        find_by_email_returns: Optional[User] = None,
        exists_by_email_returns: bool = False,
        save_side_effect=None
    ) -> Mock:
        """UserRepository Mock 생성"""
        mock_repo = Mock()
        mock_repo.find_by_id.return_value = find_by_id_returns
        mock_repo.find_by_email.return_value = find_by_email_returns
        mock_repo.exists_by_email.return_value = exists_by_email_returns

        if save_side_effect:
            mock_repo.save.side_effect = save_side_effect
        else:
            mock_repo.save.side_effect = lambda user: user

        return mock_repo

    @staticmethod
    def order_repository(
        find_by_id_returns: Optional[Order] = None,
        find_by_user_id_returns: Optional[List[Order]] = None
    ) -> Mock:
        """OrderRepository Mock 생성"""
        mock_repo = Mock()
        mock_repo.find_by_id.return_value = find_by_id_returns
        mock_repo.find_by_user_id.return_value = find_by_user_id_returns or []
        mock_repo.save.side_effect = lambda order: order
        return mock_repo

    @staticmethod
    def notification_service(
        should_fail: bool = False,
        exception: Optional[Exception] = None
    ) -> Mock:
        """NotificationService Mock 생성"""
        mock_service = Mock()
        if should_fail:
            mock_service.send_order_created.side_effect = exception or Exception("Send failed")
        return mock_service
```

```python
# tests/unit/application/test_create_order_with_factory.py
import pytest
from tests.factories.mock_factory import MockFactory
from tests.factories.entity_factory import EntityFactory
from application.use_cases.create_order import CreateOrderUseCase
from application.dto.order_dto import CreateOrderRequest, OrderItemRequest
from domain.exceptions import UserNotFoundError

class TestCreateOrderUseCaseWithFactory:
    """Mock Factory를 사용한 깔끔한 테스트"""

    def test_create_order_success(self):
        """정상적인 주문 생성"""
        # Arrange - Factory로 간결한 설정
        user = EntityFactory.user(name="홍길동")
        user_repo = MockFactory.user_repository(find_by_id_returns=user)
        order_repo = MockFactory.order_repository()
        notification = MockFactory.notification_service()

        use_case = CreateOrderUseCase(order_repo, user_repo, notification)
        request = CreateOrderRequest(
            user_id=user.id,
            items=[OrderItemRequest(product_id="prod-1", quantity=2, price=10000)]
        )

        # Act
        result = use_case.execute(request)

        # Assert
        assert result.order_id is not None
        notification.send_order_created.assert_called_once()

    def test_order_with_invalid_user_fails(self):
        """존재하지 않는 사용자 - Factory로 설정 간소화"""
        # Arrange
        user_repo = MockFactory.user_repository(find_by_id_returns=None)
        order_repo = MockFactory.order_repository()
        notification = MockFactory.notification_service()

        use_case = CreateOrderUseCase(order_repo, user_repo, notification)
        request = CreateOrderRequest(user_id="invalid", items=[])

        # Act & Assert
        with pytest.raises(UserNotFoundError):
            use_case.execute(request)
```

### Pattern 3: Entity Factory Pattern

```python
# tests/factories/entity_factory.py
from decimal import Decimal
from datetime import datetime
import uuid
from domain.entities.user import User
from domain.entities.order import Order, OrderStatus
from domain.entities.order_item import OrderItem
from domain.value_objects.money import Money

class EntityFactory:
    """테스트용 Entity 생성 팩토리"""

    @staticmethod
    def user(
        name: str = "테스트사용자",
        email: str = None,
        is_active: bool = True,
        id: str = None
    ) -> User:
        """User Entity 생성"""
        return User(
            id=id or str(uuid.uuid4()),
            name=name,
            email=email or f"{name.lower()}@example.com",
            is_active=is_active
        )

    @staticmethod
    def order(
        user_id: str = "user-123",
        status: OrderStatus = OrderStatus.PENDING,
        items: list = None,
        id: str = None
    ) -> Order:
        """Order Entity 생성"""
        order = Order(
            id=id or str(uuid.uuid4()),
            user_id=user_id,
            _status=status
        )
        if items:
            for item in items:
                order.add_item(item)
        return order

    @staticmethod
    def order_item(
        product_id: str = "prod-1",
        quantity: int = 1,
        price: Decimal = Decimal("10000")
    ) -> OrderItem:
        """OrderItem Entity 생성"""
        return OrderItem(
            product_id=product_id,
            quantity=quantity,
            price=Money(price)
        )

    @staticmethod
    def order_with_items(user_id: str = "user-123", item_count: int = 3) -> Order:
        """여러 아이템을 포함한 Order 생성"""
        order = EntityFactory.order(user_id=user_id)
        for i in range(item_count):
            order.add_item(EntityFactory.order_item(
                product_id=f"prod-{i+1}",
                quantity=i+1,
                price=Decimal(str((i+1) * 1000))
            ))
        return order
```

### Pattern 4: pytest-mock 활용

```python
# tests/unit/application/test_with_pytest_mock.py
import pytest
from application.use_cases.create_user import CreateUserUseCase
from application.dto.user_dto import CreateUserRequest

class TestWithPytestMock:
    """pytest-mock을 활용한 테스트"""

    def test_repository_called_correctly(self, mocker):
        """mocker fixture 활용 - Mock 자동 정리"""
        # Mock 생성 (테스트 종료 시 자동 정리)
        mock_repo = mocker.Mock()
        mock_repo.exists_by_email.return_value = False
        mock_repo.save.side_effect = lambda user: user

        use_case = CreateUserUseCase(mock_repo)
        request = CreateUserRequest(name="홍길동", email="hong@example.com")

        result = use_case.execute(request)

        # call_args로 호출 인자 상세 검증
        mock_repo.save.assert_called_once()
        saved_user = mock_repo.save.call_args[0][0]
        assert saved_user.name == "홍길동"
        assert saved_user.email == "hong@example.com"

    def test_with_spy(self, mocker):
        """Spy: 실제 객체 동작 유지하면서 호출 검증"""
        # 실제 Repository를 Spy로 래핑
        from tests.fakes.fake_user_repository import FakeUserRepository

        fake_repo = FakeUserRepository()
        spy_save = mocker.spy(fake_repo, 'save')

        use_case = CreateUserUseCase(fake_repo)
        request = CreateUserRequest(name="홍길동", email="hong@example.com")

        result = use_case.execute(request)

        # 실제 동작 수행됨 + 호출 검증 가능
        assert fake_repo.count() == 1  # 실제 저장됨
        spy_save.assert_called_once()  # 호출 검증
```

### Pattern 5: Fixture Composition

```python
# tests/conftest.py (프로젝트 전역 fixture)
import pytest
from tests.fakes.fake_user_repository import FakeUserRepository
from tests.fakes.fake_order_repository import FakeOrderRepository
from tests.fakes.fake_notification_service import FakeNotificationService

# === Fake Repositories ===
@pytest.fixture
def fake_user_repo():
    """Fake UserRepository - 테스트마다 초기화"""
    return FakeUserRepository()

@pytest.fixture
def fake_order_repo():
    """Fake OrderRepository"""
    return FakeOrderRepository()

@pytest.fixture
def fake_notification():
    """Fake NotificationService"""
    return FakeNotificationService()

# === Composed Use Cases ===
@pytest.fixture
def create_user_use_case(fake_user_repo):
    """CreateUserUseCase with Fake"""
    from application.use_cases.create_user import CreateUserUseCase
    return CreateUserUseCase(fake_user_repo)

@pytest.fixture
def create_order_use_case(fake_order_repo, fake_user_repo, fake_notification):
    """CreateOrderUseCase with all Fakes"""
    from application.use_cases.create_order import CreateOrderUseCase
    return CreateOrderUseCase(fake_order_repo, fake_user_repo, fake_notification)

# === Pre-seeded Data ===
@pytest.fixture
def seeded_user_repo(fake_user_repo):
    """미리 데이터가 있는 Repository"""
    from tests.factories.entity_factory import EntityFactory

    fake_user_repo.save(EntityFactory.user(name="홍길동", email="hong@example.com"))
    fake_user_repo.save(EntityFactory.user(name="김철수", email="kim@example.com"))
    return fake_user_repo
```

```python
# tests/unit/application/test_with_fixtures.py
import pytest
from application.dto.user_dto import CreateUserRequest
from domain.exceptions import UserAlreadyExistsError

class TestWithComposedFixtures:
    """Fixture Composition 활용 테스트"""

    def test_create_user(self, create_user_use_case, fake_user_repo):
        """Fixture로 주입된 UseCase와 Repository 사용"""
        result = create_user_use_case.execute(
            CreateUserRequest(name="새사용자", email="new@example.com")
        )

        assert result.name == "새사용자"
        assert fake_user_repo.count() == 1

    def test_duplicate_with_seeded_data(self, seeded_user_repo):
        """Pre-seeded fixture 활용"""
        from application.use_cases.create_user import CreateUserUseCase

        use_case = CreateUserUseCase(seeded_user_repo)

        # 이미 존재하는 이메일
        with pytest.raises(UserAlreadyExistsError):
            use_case.execute(CreateUserRequest(name="중복", email="hong@example.com"))
```

### Mocking 안티패턴과 해결책

| 안티패턴 | 문제점 | 해결책 |
|----------|--------|--------|
| **과도한 Mock** | 구현과 결합, 리팩토링 시 깨짐 | Fake Repository 사용 |
| **호출 순서 검증** | 취약한 테스트 | 상태 기반 검증으로 전환 |
| **Private 메서드 Mock** | 캡슐화 위반 | Public 인터페이스만 테스트 |
| **Mock 설정 반복** | 코드 중복 | Mock Factory 패턴 |
| **Mock 정리 누락** | 테스트 간 영향 | pytest-mock 자동 정리 |

### Clean Architecture Mocking 가이드

```yaml
domain_layer:
  mocking: "불필요"
  rationale: "순수 비즈니스 로직, 외부 의존성 없음"
  testing: "직접 인스턴스화하여 테스트"

application_layer:
  mocking: "Repository, Gateway 인터페이스"
  recommended: "Fake Repository > Mock"
  rationale: "상태 기반 검증이 더 현실적"

infrastructure_layer:
  mocking: "외부 서비스 (DB, API, Message Queue)"
  recommended: "testcontainers > Mock"
  rationale: "실제 동작과의 일관성"

e2e_tests:
  mocking: "최소화"
  recommended: "실제 환경 (테스트 DB, 테스트 서버)"
  rationale: "전체 흐름 검증"
```

---

## 테스트 커버리지 목표

| 계층 | 목표 커버리지 | 우선순위 |
|------|-------------|---------|
| Domain | 95%+ | 최우선 |
| Application | 90%+ | 높음 |
| Infrastructure | 80%+ | 중간 |
| Web/API | 70%+ | 낮음 |

---

**마지막 업데이트**: 2026-01-09
