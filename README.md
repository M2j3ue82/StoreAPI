# Store API

A REST API built with **ASP.NET Core 8** and **SQL Server**, documented with **Swagger (OpenAPI)**.
It manages categories, products and orders, with **JWT authentication** and role-based access (Admin / User).

> العربية: اقرأ [README.ar.md](README.ar.md)

## Features

- Relational database design with primary keys, foreign keys, unique and check constraints (see [docs/ERD.md](docs/ERD.md))
- Plain SQL scripts to create the database and load sample data (`database/`)
- Full **CRUD** for categories and products, plus orders (create, list, change status)
- Search, filter and paging on `GET /api/products`
- **JWT login** and **roles**: everyone can read the catalog, only Admins can change it, only logged-in users can order
- Passwords are stored as salted PBKDF2 hashes (ASP.NET Core Identity `PasswordHasher`), never in plain text
- Orders reduce product stock in one transaction; **optimistic concurrency** (`ROWVERSION`) prevents overselling
- Input validation, meaningful status codes (`400`, `401`, `403`, `404`, `409`) and `application/problem+json` errors
- Swagger UI with XML documentation, examples and an **Authorize** button for the JWT

## Tech stack

| Layer | Technology |
|---|---|
| API | ASP.NET Core 8 Web API (controllers) |
| Data access | Entity Framework Core 8 (SQL Server provider) |
| Database | Microsoft SQL Server (Express / Developer / LocalDB / Docker) |
| Auth | JWT Bearer, ASP.NET Core Identity password hasher |
| Docs | Swashbuckle (Swagger UI) |

## Database design

```mermaid
erDiagram
    CATEGORIES ||--o{ PRODUCTS : "has"
    USERS      ||--o{ ORDERS : "places"
    ORDERS     ||--|{ ORDER_ITEMS : "contains"
    PRODUCTS   ||--o{ ORDER_ITEMS : "appears in"
```

Full diagram with all columns and the design decisions: [docs/ERD.md](docs/ERD.md).

## Project structure

```
StoreApi/
├── StoreApi.sln
├── README.md / README.ar.md
├── database/
│   ├── 01_schema.sql        creates StoreDb, tables, keys, constraints, indexes
│   ├── 02_seed.sql          sample categories, products and two users
│   └── 99_drop_all.sql      development reset (drops all tables)
├── docs/
│   ├── ERD.md               database diagram + design notes
│   └── screenshots/         Swagger screenshots
└── src/StoreApi/
    ├── Program.cs           services, JWT, Swagger and middleware setup
    ├── appsettings.json     connection string + JWT settings
    ├── StoreApi.http        ready-made test requests
    ├── Controllers/         Auth, Categories, Products, Orders
    ├── Data/                StoreDbContext (EF Core mapping)
    ├── Dtos/                request / response models
    ├── Models/              database entities
    ├── Services/            JWT token service
    └── Swagger/             Swagger customisation (padlock icons)
```

## Getting started

### Prerequisites

- [.NET 8 SDK](https://dotnet.microsoft.com/download/dotnet/8.0) (Visual Studio 2022 17.8+ or Visual Studio 2026 with the *ASP.NET and web development* workload)
- SQL Server: [Express or Developer edition](https://www.microsoft.com/sql-server/sql-server-downloads), LocalDB, or Docker
- [SQL Server Management Studio (SSMS)](https://learn.microsoft.com/sql/ssms/download-sql-server-management-studio-ssms) or `sqlcmd` to run the scripts

### 1. Get the code

```bash
git clone <your-repository-url>
cd StoreApi
```

### 2. Create the database

Open `database/01_schema.sql` in SSMS and press **Execute (F5)**, then do the same with `database/02_seed.sql`.

Or from a terminal:

```bash
sqlcmd -S .\SQLEXPRESS -E -i database/01_schema.sql
sqlcmd -S .\SQLEXPRESS -E -i database/02_seed.sql
```

### 3. Set the connection string

Edit `src/StoreApi/appsettings.json` so it matches your SQL Server:

| SQL Server | Connection string |
|---|---|
| SQL Express (default in the file) | `Server=.\SQLEXPRESS;Database=StoreDb;Trusted_Connection=True;TrustServerCertificate=True;` |
| LocalDB | `Server=(localdb)\MSSQLLocalDB;Database=StoreDb;Trusted_Connection=True;TrustServerCertificate=True;` |
| Docker / SQL login | `Server=localhost,1433;Database=StoreDb;User Id=sa;Password=<your password>;TrustServerCertificate=True;` |

Docker example:

```bash
docker run -e "ACCEPT_EULA=Y" -e "MSSQL_SA_PASSWORD=<your password>" -p 1433:1433 -d mcr.microsoft.com/mssql/server:2022-latest
```

### 4. JWT secret

`appsettings.Development.json` contains a **development-only** key, so the project runs out of the box.
For anything else, set your own secret (at least 32 characters) and never commit it:

```bash
cd src/StoreApi
dotnet user-secrets set "Jwt:Key" "put-a-long-random-secret-here-at-least-32-chars"
```

### 5. Run

**Visual Studio:** open `StoreApi.sln`, make sure `StoreApi` is the startup project and press **F5**.

**Command line:**

```bash
cd src/StoreApi
dotnet run --launch-profile http
```

### 6. Open Swagger

Go to **http://localhost:5080/swagger** (or https://localhost:7080/swagger with the `https` profile).
The site root `/` redirects there.

## Default accounts

| Username | Password | Role |
|---|---|---|
| `admin` | `Admin@123` | Admin |
| `demo` | `Demo@123` | User |

These are demo accounts created by `02_seed.sql`. Change them before using the database anywhere real.
You can also create your own customer account with `POST /api/auth/register`.

## Testing the API

### Option A - Swagger UI (browser)

1. Open `/swagger`.
2. Expand **POST /api/auth/login**, click **Try it out**, send `{"username":"admin","password":"Admin@123"}`.
3. Copy the `token` value from the response.
4. Click the **Authorize** button (top right), paste the token (no `Bearer ` prefix), click **Authorize**, then **Close**.
5. Try the protected endpoints. Suggested checklist:

| # | Request | Expected |
|---|---|---|
| 1 | `GET /api/categories` | `200`, 4 seeded categories (works without a token) |
| 2 | `POST /api/categories` `{"name":"Toys"}` | `201` with a `Location` header |
| 3 | `POST /api/categories` again with the same name | `409` Conflict |
| 4 | `PUT /api/categories/{id}` with a new name | `200` |
| 5 | `POST /api/products` with a valid `categoryId` | `201` |
| 6 | `POST /api/products` with `categoryId: 999` | `400` validation error |
| 7 | `GET /api/products?search=mouse&page=1&pageSize=5` | `200`, paged result |
| 8 | `DELETE /api/categories/1` (has products) | `409` Conflict |
| 9 | `DELETE /api/products/{id}` of the product you created | `204` |
| 10 | Log in as `demo`, authorize, `POST /api/orders` `{"items":[{"productId":1,"quantity":2}]}` | `201`, total calculated by the server, stock reduced |
| 11 | `POST /api/orders` with `quantity: 1000` | `409` not enough stock |
| 12 | As `demo`: `POST /api/categories` | `403` Forbidden |
| 13 | Click **Authorize > Logout**, then `POST /api/categories` | `401` Unauthorized |
| 14 | As `admin`: `PUT /api/orders/{id}/status` `{"status":"Cancelled"}` | `200`, stock restored |

Add your screenshots of these steps to `docs/screenshots/`.

### Option B - `StoreApi.http` file

Open `src/StoreApi/StoreApi.http` in Visual Studio 2022 17.8+ (or VS Code with the *REST Client* extension)
and click **Send request** above each request. The two login requests are named, and the other requests read the token from them.
If a request answers `401`, send the login request again, or paste the token manually after `Bearer `.
If your port is different, change `@host` at the top of the file.

### Option C - curl

```bash
# 1. log in and keep the token
TOKEN=$(curl -s -X POST http://localhost:5080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"Admin@123"}' | sed -E 's/.*"token":"([^"]+)".*/\1/')

# 2. public request
curl http://localhost:5080/api/products?pageSize=3

# 3. protected request
curl -X POST http://localhost:5080/api/categories \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"name":"Toys","description":"Toys and games"}'
```

## Endpoints

| Method | URL | Access | Description |
|---|---|---|---|
| POST | `/api/auth/register` | Public | Create a customer account (returns a token) |
| POST | `/api/auth/login` | Public | Log in, returns a JWT |
| GET | `/api/auth/me` | Logged in | Current user info |
| GET | `/api/categories` | Public | List categories |
| GET | `/api/categories/{id}` | Public | Get one category |
| POST | `/api/categories` | Admin | Create a category |
| PUT | `/api/categories/{id}` | Admin | Update a category |
| DELETE | `/api/categories/{id}` | Admin | Delete a category (`409` if it has products) |
| GET | `/api/products` | Public | List products: `search`, `categoryId`, `page`, `pageSize` |
| GET | `/api/products/{id}` | Public | Get one product |
| POST | `/api/products` | Admin | Create a product |
| PUT | `/api/products/{id}` | Admin | Update a product |
| DELETE | `/api/products/{id}` | Admin | Delete a product (`409` if it was ordered) |
| GET | `/api/orders` | Logged in | My orders (Admins: all), optional `status` filter |
| GET | `/api/orders/{id}` | Logged in | One order (own order, or any for Admins) |
| POST | `/api/orders` | Logged in | Place an order |
| PUT | `/api/orders/{id}/status` | Admin | Pending -> Shipped / Cancelled, Shipped -> Delivered |

## Design notes

- **Database first:** the SQL scripts are the source of truth; `StoreDbContext` mirrors them. EF Core migrations are not used.
- **DTOs:** entities are never exposed directly, so the API contract is independent of the table layout.
- **Prices are calculated on the server** from the current product price. `OrderItems.UnitPrice` keeps the price at purchase time.
- **Safe deletes:** foreign keys use `RESTRICT`, and the API turns those cases into a clear `409 Conflict` instead of a database error.
- **Same error for unknown user and wrong password** on login, so usernames cannot be guessed.

## Troubleshooting

| Problem | Fix |
|---|---|
| `A network-related or instance-specific error ... SQL Server` | Check that the SQL Server service is running and that the instance name in the connection string is right (`.\SQLEXPRESS`, `(localdb)\MSSQLLocalDB`, ...). |
| `Cannot open database "StoreDb"` | Run `database/01_schema.sql` first. |
| `Jwt:Key is missing or shorter than 32 characters` | Run in `Development` (F5 / `dotnet run --launch-profile http`) or set the key with `dotnet user-secrets`. |
| HTTPS certificate warning | `dotnet dev-certs https --trust` |
| Every protected request returns `401` in Swagger | Click **Authorize** and paste only the token, without the word `Bearer`. Tokens expire after 60 minutes. |
| `.NET 8` runtime/SDK not found | Install the .NET 8 SDK. |

## Ideas for improvement

Refresh tokens, unit and integration tests (xUnit + `WebApplicationFactory`), EF Core migrations, Docker Compose for API + SQL Server, rate limiting, a CI pipeline on GitHub Actions.

## Author

Mohamed Yasser Elsisi
