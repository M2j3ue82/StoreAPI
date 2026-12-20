# Database design (ERD)

GitHub renders the diagram below automatically (Mermaid).

```mermaid
erDiagram
    CATEGORIES ||--o{ PRODUCTS : "has"
    USERS      ||--o{ ORDERS : "places"
    ORDERS     ||--|{ ORDER_ITEMS : "contains"
    PRODUCTS   ||--o{ ORDER_ITEMS : "appears in"

    CATEGORIES {
        int Id PK
        nvarchar Name UK
        nvarchar Description
        datetime2 CreatedAt
    }
    PRODUCTS {
        int Id PK
        nvarchar Name
        nvarchar Description
        decimal Price
        int Stock
        int CategoryId FK
        datetime2 CreatedAt
        datetime2 UpdatedAt
        rowversion RowVersion
    }
    USERS {
        int Id PK
        nvarchar Username UK
        nvarchar Email UK
        nvarchar PasswordHash
        nvarchar Role
        datetime2 CreatedAt
    }
    ORDERS {
        int Id PK
        int UserId FK
        datetime2 OrderDate
        nvarchar Status
        decimal TotalAmount
    }
    ORDER_ITEMS {
        int Id PK
        int OrderId FK
        int ProductId FK
        int Quantity
        decimal UnitPrice
    }
```

## Relationships

| Relationship | Type | On delete |
|---|---|---|
| Categories -> Products | one-to-many | **Restrict** (a category with products cannot be deleted) |
| Users -> Orders | one-to-many | **Restrict** |
| Orders -> OrderItems | one-to-many | **Cascade** (items disappear with their order) |
| Products -> OrderItems | one-to-many | **Restrict** (an ordered product cannot be deleted) |
| Orders <-> Products | many-to-many through `OrderItems` | - |

## Design decisions

- `OrderItems.UnitPrice` stores the price **at purchase time**, so changing a product price later does not change old orders.
- `UNIQUE (OrderId, ProductId)`: a product appears once per order (quantities are merged).
- `Products.RowVersion` (`ROWVERSION`) gives optimistic concurrency, so two customers cannot buy the same last item at once.
- `CHECK` constraints protect the data even if someone inserts rows directly in SQL: `Price >= 0`, `Stock >= 0`, `Quantity > 0`, valid `Role` and `Status` values.
- Passwords are never stored: `Users.PasswordHash` holds a salted PBKDF2 hash.
