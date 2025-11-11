# Shared Documents Repository

This repository contains shared documentation, guides, and reference materials for the Supernal AI workspace.

## 📁 Directory Structure

```
shared-documents/
├── README.md (this file)
└── guides/
    ├── database/
    │   └── mongodb-atlas/
    │       ├── access-setup-guide.md
    │       ├── quick-reference.md
    │       └── access-summary.md
    ├── migrations/
    │   └── account-settings-migration-guide.md
    └── setup/
        └── env-file-guide.md
```

## 📚 Available Guides

### Database Access

#### MongoDB Atlas Access Guides
Located in: `guides/database/mongodb-atlas/`

- **access-setup-guide.md** - Complete step-by-step instructions for granting MongoDB Atlas access to developers
- **quick-reference.md** - Quick reference guide for developers requesting database access
- **access-summary.md** - Summary and overview of MongoDB Atlas access setup process

### Migrations

#### Account Settings Migration Guide
Located in: `guides/migrations/`

- **account-settings-migration-guide.md** - Comprehensive guide for migrating Account Settings Portal from Lambda functions to Fastify routes, including authentication, policies module, and frontend migration

### Setup & Configuration

#### Environment File Guide
Located in: `guides/setup/`

- **env-file-guide.md** - Guide for setting up environment variables for gtm-gateway-backend, including MongoDB, AWS Cognito, and other critical configurations

## 🎯 Purpose

This repository centralizes documentation that may be shared across multiple projects or teams. It provides:

- **Consistent documentation** across projects
- **Easy access** to guides and references
- **Version control** for documentation updates
- **Clear organization** by topic and category

## 📝 Adding New Documents

When adding new documents:

1. **Choose the appropriate category** (e.g., `guides/`, `references/`, `templates/`)
2. **Create subdirectories** as needed for organization
3. **Update this README** to include the new document
4. **Follow naming conventions**: Use kebab-case for file names

## 🔍 Finding Documents

- **Database guides**: `guides/database/`
- **Migration guides**: `guides/migrations/`
- **Setup & configuration**: `guides/setup/`
- **API documentation**: `guides/api/` (when added)
- **Deployment guides**: `guides/deployment/` (when added)
- **Troubleshooting**: `guides/troubleshooting/` (when added)

## 📅 Last Updated

2025-01-27

---

**Note:** This is a shared documentation repository. Keep documents up-to-date and remove outdated content.

