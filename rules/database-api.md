---
paths:
  - "database/**"
  - "**/migrations/**"
  - "**/*.sql"
  - "routes/**"
  - "**/*.dto.ts"
  - "**/*Controller.php"
  - "**/*.routes.{ts,js}"
  - "**/routers/**"
---

# Database and API
- Performance first: design for the queries the endpoint runs. Index real WHERE, JOIN and ORDER BY patterns only. Run EXPLAIN on new heavy queries.
- One table or collection per model/schema file, in its module. Constraints and foreign keys enforce integrity.
- Bind parameters; never concatenate SQL. Multi-write work runs in a transaction with rollback; consider locking and concurrency.
- Migrations: small, additive, reversible. Never edit a merged one; add a new one. Never run destructive commands on production; ask first.
- DTOs: one per request/response shape, validation decorators or schemas there, shared types reused, no business logic.
- APIs: keep existing routes and response shapes, correct HTTP codes, one error format, authn plus authz on protected resources, paginate big lists, no sensitive or internal fields in responses.
- REST: plural resource nouns, methods by meaning (GET read, POST create, PUT/PATCH update, DELETE remove), 201/204/400/401/403/404/409/422/429 used correctly. List endpoints validate and whitelist `page`/`limit`/`sort`/filter params.
- Contracts: keep them documented (OpenAPI/Swagger or the repo's API docs) in the same change. Breaking changes only when requested, under a new version (`/v2`) with the old one kept until clients move.
- Name the client that could break before changing a contract.
