# Environment File Guide for Account Settings Migration

## Why Your Dev Needs the .env File

Your developer needs the `.env` file to configure the gtm-gateway-backend for the **Account Settings Portal migration**. Specifically, they need:

### 🔐 Critical for Account Settings Migration:

1. **MongoDB Connection** - To access the same database as licensing-backend
   - Required for: User management, policies, access groups/roles
   - Must match the MongoDB URI used by licensing-backend

2. **AWS Cognito Configuration** - For dual token support (AccessToken + JWT ID Token)
   - Required for: Validating tokens from licensing portal
   - Needed for: Policies module to work with existing tokens

3. **AWS Credentials** - For Cognito AccessToken validation
   - Required for: `GetUserCommand` to validate AccessTokens
   - Needed for: Extracting email from tokens to lookup MongoDB users

4. **Licensing Backend API** - For integration with existing services
   - Required for: Some account settings operations that depend on licensing-backend

---

## Where to Find the .env File

### Option 1: Check if it exists locally (most likely)

The `.env` file is in the `gtm-gateway-backend` directory but is **ignored by git** (for security).

**Location:**
```
gtm-gateway-backend/.env
```

**To check if it exists:**
```bash
cd gtm-gateway-backend
ls -la .env
# or on Windows:
dir .env
```

### Option 2: Check AWS Secrets Manager / Kubernetes Secrets

If the backend is deployed, the environment variables might be stored in:
- **AWS Secrets Manager** (for EKS deployments)
- **Kubernetes Secrets** (in the EKS cluster)
- **Terraform outputs** (in your infrastructure repo)

### Option 3: Generate from Terraform

If you have Terraform set up, you can generate a `.env` file:

```powershell
cd gtm-gateway-backend
.\scripts\get-env-from-terraform.ps1
```

This will create `.env.terraform` with values from Terraform outputs.

### Option 4: Auto-generate from existing configs

Use the auto-setup script:

```powershell
cd gtm-gateway-backend
.\scripts\auto-setup-env.ps1
```

This script:
- Fetches values from Terraform
- Checks frontend configs
- Creates a `.env` file with sensible defaults

---

## What Should Be in the .env File

Based on the migration guide and `src/config.ts`, here's what your dev needs:

```bash
# Server Configuration
PORT=8080
NODE_ENV=development
LOG_LEVEL=info

# Authentication (Cognito) - CRITICAL for Account Settings Migration
COGNITO_JWKS_URL=https://cognito-idp.us-east-2.amazonaws.com/us-east-2_N0ppweu6a/.well-known/jwks.json
ALLOWED_AUDIENCES=

# MongoDB - CRITICAL for Account Settings Migration
# Must match the MongoDB URI used by licensing-backend
MONGODB_URI=mongodb+srv://username:password@cluster.mongodb.net/database?retryWrites=true&w=majority
# OR for local dev:
# MONGODB_URI=mongodb://localhost:27017/gtm_dev

# AWS Configuration - CRITICAL for Cognito AccessToken validation
AWS_REGION=us-east-2
AWS_ACCESS_KEY_ID=your-access-key-id
AWS_SECRET_ACCESS_KEY=your-secret-access-key

# EventBridge & SQS (Optional)
EVENTBRIDGE_BUS=supernal-ai-dev
SQS_QUEUE_URL=

# Licensing Backend (Optional - for some integrations)
LICENSING_BACKEND_API_BASE=https://zm8cqg225h.execute-api.us-east-2.amazonaws.com/dev
SERVICE_AUTH_TOKEN=

# Redis (Optional - for caching)
REDIS_URL=
```

---

## Critical Variables for Account Settings Migration

### ⚠️ MUST HAVE:

1. **MONGODB_URI** - Same database as licensing-backend
   - Without this, account settings can't access user/policy data
   - Must be the exact same MongoDB instance

2. **AWS_ACCESS_KEY_ID** & **AWS_SECRET_ACCESS_KEY**
   - Required for Cognito AccessToken validation
   - Without these, licensing portal tokens won't work

3. **COGNITO_JWKS_URL**
   - Required for JWT ID Token validation
   - Format: `https://cognito-idp.{region}.amazonaws.com/{userPoolId}/.well-known/jwks.json`
   - Your user pool: `us-east-2_N0ppweu6a`

### ✅ NICE TO HAVE:

- **LICENSING_BACKEND_API_BASE** - For some integrations
- **REDIS_URL** - For caching (optional)
- **EVENTBRIDGE_BUS** - For async operations (optional)

---

## How to Share the .env File Securely

### ⚠️ SECURITY WARNING:

**NEVER commit `.env` files to git!** They contain sensitive credentials.

### Safe Sharing Options:

1. **Share via secure channel** (Slack DM, encrypted email, password manager)
   - Copy the contents of `.env`
   - Share via secure channel
   - Dev creates their own `.env` file locally

2. **Use environment variable export** (for quick sharing)
   ```bash
   # Export to a secure file
   cat .env > .env.share
   # Share .env.share via secure channel
   # Dev copies to .env
   ```

3. **Use AWS Secrets Manager** (for production)
   - Store in AWS Secrets Manager
   - Dev retrieves via AWS CLI or console
   - Most secure for production deployments

4. **Use password manager** (1Password, LastPass, etc.)
   - Store as secure note
   - Share access with dev

---

## Quick Setup for Your Dev

If the `.env` file doesn't exist, your dev can:

1. **Create from template:**
   ```bash
   cd gtm-gateway-backend
   cp .env.example .env  # If .env.example exists
   # OR
   # Create manually based on the template above
   ```

2. **Auto-generate:**
   ```powershell
   cd gtm-gateway-backend
   .\scripts\auto-setup-env.ps1
   ```

3. **Get from Terraform:**
   ```powershell
   cd gtm-gateway-backend
   .\scripts\get-env-from-terraform.ps1
   ```

4. **Fill in missing values:**
   - MongoDB URI (from licensing-backend config)
   - AWS credentials (from AWS IAM)
   - Cognito JWKS URL (from Cognito console)

---

## Verification

After your dev creates/updates the `.env` file, they should verify:

```bash
cd gtm-gateway-backend
npm run dev
```

The server should start without errors. If there are missing required variables, the config validation will show errors.

---

## Summary

**Why dev needs it:**
- Configure MongoDB connection (same as licensing-backend)
- Configure AWS Cognito for token validation
- Set up AWS credentials for AccessToken validation
- Enable account settings migration features

**Where to find it:**
- `gtm-gateway-backend/.env` (local file, not in git)
- AWS Secrets Manager (if deployed)
- Terraform outputs (if using infrastructure as code)

**How to share:**
- Via secure channel (Slack DM, encrypted email)
- Via password manager
- Via AWS Secrets Manager (most secure)

**Critical variables:**
- `MONGODB_URI` - Must match licensing-backend
- `AWS_ACCESS_KEY_ID` & `AWS_SECRET_ACCESS_KEY` - For Cognito
- `COGNITO_JWKS_URL` - For JWT validation

