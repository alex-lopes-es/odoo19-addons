# Odoo 19 Custom Modules

A multi-module repository for Odoo 19 custom development. Includes a complete local development environment, test runner, and scaffolding tools.

## Prerequisites

- Ubuntu 24.04 (WSL2 or native)
- Python 3.12 (system)
- PostgreSQL 16 (rootless, see setup below)
- Odoo 19 source at `~/odoo19-src`
- Python venv at `~/odoo19-venv`

## Quick Start

```bash
# Activate environment (do this once per shell session)
source ~/odoo19-addons/activate.sh

# Initialize development database (first time only)
make init

# Start Odoo development server
make start
# → http://localhost:8069
```

## Running Tests

```bash
# Test a specific module
make test-module MODULE=example_module

# Test all modules
make test-all

# Test the default example module
make test
```

## Creating a New Module

```bash
# Scaffold a new module (creates boilerplate structure)
make scaffold MODULE=my_new_module

# Install it into the dev database
make install-module MODULE=my_new_module
```

## Repository Structure

```
odoo19-addons/
├── modules/                    # All custom Odoo modules live here
│   └── example_module/         # Example module with tests
├── scripts/                    # Helper scripts
│   ├── new-module.sh           # Interactive new-module wizard
│   ├── test-all-modules.sh     # Batch test runner
│   ├── list-modules.sh         # List all modules
│   └── check-db.sh             # Check database connectivity
├── .github/workflows/ci.yml    # GitHub Actions CI
├── Makefile                    # All dev targets (run `make help`)
├── activate.sh                 # Environment activation script
├── odoo.conf                   # Dev server config
├── odoo-test.conf              # Test runner config
└── setup.sh                    # One-time root setup script
```

## Environment Variables

The `activate.sh` script sets:

| Variable | Value | Purpose |
|----------|-------|---------|
| `VIRTUAL_ENV` | `~/odoo19-venv` | Python venv |
| `PGHOST` | `~/odoo-dev-postgres/run` | PostgreSQL unix socket |
| `PGPORT` | `5433` | PostgreSQL port |
| `PGUSER` | `odoo` | PostgreSQL user |
| `PGPASSWORD` | `odoo` | PostgreSQL password |

## All Make Targets

Run `make help` for the full list. Key targets:

| Target | Description |
|--------|-------------|
| `make init` | Initialize the development database |
| `make start` | Start the Odoo dev server |
| `make stop` | Stop Odoo server |
| `make shell` | Open Odoo Python shell |
| `make scaffold MODULE=X` | Create new module skeleton |
| `make install-module MODULE=X` | Install module into dev DB |
| `make upgrade-module MODULE=X` | Upgrade installed module |
| `make test-module MODULE=X` | Run module's tests |
| `make test-all` | Run all module tests |
| `make lint MODULE=X` | Lint module with ruff |
| `make lint-all` | Lint all modules |
| `make format MODULE=X` | Auto-format module with ruff |
| `make db-create` | Create dev + test databases |
| `make db-drop` | Drop dev database |
| `make db-reset` | Drop + re-init dev database |
| `make db-psql` | Open psql shell |

## PostgreSQL

PostgreSQL runs rootless on port 5433 via a unix socket at `~/odoo-dev-postgres/run`.

Start/stop:
```bash
# Start
~/postgres-portable/usr/lib/postgresql/16/bin/pg_ctl \
  -D ~/odoo-dev-postgres/data \
  -l ~/odoo-dev-postgres/postgres.log start

# Stop
~/postgres-portable/usr/lib/postgresql/16/bin/pg_ctl \
  -D ~/odoo-dev-postgres/data stop
```

## Writing Module Tests

Tests live in `modules/<your_module>/tests/`. Example:

```python
from odoo.tests.common import TransactionCase

class TestMyModel(TransactionCase):
    def setUp(self):
        super().setUp()
        self.Model = self.env['my.model']

    def test_create_record(self):
        record = self.Model.create({'name': 'Test'})
        self.assertEqual(record.name, 'Test')
```

Run with:
```bash
make test-module MODULE=your_module
```

## CI/CD

GitHub Actions is configured at `.github/workflows/ci.yml`. It runs:
- Ruff linting on all modules
- Module tests (requires PostgreSQL service)

## Adding Modules

1. `make scaffold MODULE=your_module_name`
2. Edit the generated files in `modules/your_module_name/`
3. Add tests in `modules/your_module_name/tests/`
4. `make install-module MODULE=your_module_name`
5. `make test-module MODULE=your_module_name`
