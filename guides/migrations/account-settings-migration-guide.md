# Account Settings Portal Migration Guide
## Lambda Functions → Fastify Routes | Frontend Migration

---

## Table of Contents

1. [Executive Summary](#executive-summary)
2. [Current Architecture](#current-architecture)
3. [Target Architecture](#target-architecture)
4. [Critical Authentication Requirements](#critical-authentication-requirements)
5. [Lambda Functions Inventory](#lambda-functions-inventory)
6. [Migration Strategy](#migration-strategy)
7. [Step-by-Step Implementation](#step-by-step-implementation)
8. [Code Examples](#code-examples)
9. [Frontend Migration](#frontend-migration)
10. [Testing Strategy](#testing-strategy)
11. [Rollback Plan](#rollback-plan)
12. [Timeline & Milestones](#timeline--milestones)

---

## Executive Summary

**Objective:** Migrate Account Settings Portal from `licensing-frontend` + `licensing-backend` (Lambda) to `gtm-gateway-frontend` + `gtm-gateway-backend` (Fastify container service).

**Key Challenges:**
- **Token Compatibility**: Lambda functions use Cognito AccessToken, gtm-gateway uses JWT ID Token
- **Policies Module**: Requires MongoDB `userId` (ObjectId), not Cognito `sub`
- **Backward Compatibility**: Must support tokens from both licensing portal and gtm-gateway

**Solution:** Dual token support with MongoDB user lookup to ensure policies module works correctly.

---

## Current Architecture

### Backend (licensing-backend)
- **Type**: AWS Lambda functions
- **Location**: `licensing-backend/lambdas/`
- **API Gateway**: `https://zm8cqg225h.execute-api.us-east-2.amazonaws.com/dev/accountsettings/*`
- **Authentication**: Cognito AccessToken via API Gateway authorizer
- **Database**: MongoDB Atlas (shared)
- **Language**: Node.js (CommonJS)

### Frontend (licensing-frontend)
- **Type**: Next.js application
- **Location**: `apps/licensing-frontend/pages/accountSettings/`
- **API Calls**: Direct to Lambda API Gateway endpoints
- **Authentication**: Cognito AccessToken stored in localStorage

### Key Dependencies
- **MongoDB Models**: Shared between Lambda functions
- **CloudWatch Logs**: `/supernalai/account-settings/*`
- **Cognito User Pool**: `us-east-2_N0ppweu6a`

---

## Target Architecture

### Backend (gtm-gateway-backend)
- **Type**: Fastify container service (EKS)
- **Location**: `gtm-gateway-backend/src/routes/account-settings/`
- **API Endpoint**: `https://gtm-gateway-api.supernalai.com/account-settings/*`
- **Authentication**: Dual support (Cognito AccessToken + JWT ID Token)
- **Database**: Same MongoDB Atlas
- **Language**: TypeScript

### Frontend (gtm-gateway-frontend)
- **Type**: Next.js application
- **Location**: `apps/gtm-gateway-frontend/pages/accountSettings/`
- **API Calls**: To gtm-gateway-backend Fastify routes
- **Authentication**: Supports both token types

---

## Critical Authentication Requirements

### ⚠️ Token Type Mismatch

**Lambda Functions Use:**
- **Cognito AccessToken** (not JWT ID Token)
- Validated via `GetUserCommand` with AWS Cognito SDK
- Pattern: `email from token → MongoDB user lookup → use MongoDB _id as userId`

**gtm-gateway-backend Currently Uses:**
- **JWT ID Token** (via JWKS verification)
- Extracts `sub`, `email`, `roles` from JWT payload
- Does NOT look up MongoDB user

**Problem:** Policies module specifically needs MongoDB `userId` (ObjectId), not Cognito `sub`!

### Solution: Dual Token Support

1. **Support Cognito AccessToken** (for licensing portal compatibility)
2. **Support JWT ID Token** (for gtm-gateway native)
3. **Both must result in MongoDB user lookup** to get `userId` (ObjectId)

### ⚠️ CRITICAL: userId Assignment & Email Assignment

**Current System Requirements:**
- **userId MUST be MongoDB User._id** (ObjectId), never Cognito `sub`
- **Email assignment** links `token.userId` to `User._id` where `User.email === email`
- **Login flow** verifies `token.userId === User._id` and auto-fixes mismatches
- **All operations** use MongoDB `User._id` as primary identifier

**Lambda Functions That Handle Email Assignment:**
- `licenseplantoken_assignemail` - Assigns email to token pool, links `token.userId = User._id`
- `policy_assignLicensePlan` - Assigns tokens to users, sets `token.userId = User._id`
- `provisioning_generatetokens` - Creates tokens with `userId = User._id`
- `login` - Verifies and fixes `token.userId === User._id` on login

**Migration Requirements:**
1. **Preserve userId assignment logic** - Always use `User._id.toString()` for `token.userId`
2. **Preserve email assignment flow** - Link email to User, then set `token.userId = User._id`
3. **Preserve login verification** - Verify and auto-fix userId mismatches on authentication
4. **Preserve token-user linking** - All token operations must use MongoDB `User._id`

---

## Lambda Functions Inventory

### User Management (13 functions)
- `user_getuserslist` - Get all users
- `user_singleuserlist` - Get single user list
- `user_singleuserinfo` - Get single user info
- `user_getuserinfobyid` - Get user info by ID
- `user_adduserdetails` - Add user details
- `user_updateuserdetail` - Update user details
- `user_deleteuserdetail` - Delete user details
- `user_deletemultiusers` - Delete multiple users
- `user_contactdetails` - Update contact details
- `user_changeuserimage` - Change user image
- `user_sendinvitationcode` - Send invitation code
- `user_getUnassignedUserPoolIds` - Get unassigned user pool IDs
- `user_checkAvailableLicensePlanAllocations` - Check license plan allocations

### User Access Groups (5 functions)
- `useraccessgroup_create` - Create access group
- `useraccessgroup_update` - Update access group
- `useraccessgroup_delete` - Delete access group
- `useraccessgroup_getall` - Get all access groups
- `useraccessgroup_changegroup` - Change user group

### User Access Roles (5 functions)
- `useraccessrole_create` - Create access role
- `useraccessrole_update` - Update access role
- `useraccessrole_delete` - Delete access role
- `useraccessrole_getall` - Get all access roles
- `useraccessrole_changeuserrole` - Change user role

### Organization Settings (3 functions)
- `datasetting_getdatabases` - Get databases
- `datasetting_getdatabasedetails` - Get database details
- `datasetting_adddatabase` - Add database

### Policy Management (13 functions) ⚠️ CRITICAL
- `policy_getall` - Get all policies
- `policy_create` - Create policy
- `policy_update` - Update policy
- `policy_getpolicydetails` - Get policy details
- `policy_archivePolicy` - Archive policy
- `policy_archives` - Get archived policies
- `policy_restorearchives` - Restore archived policy
- `policy_assignLicensePlan` - Assign license plan to policy ⚠️ **HANDLES EMAIL ASSIGNMENT**
- `policy_addPolicyLicensePlan` - Add license plan to policy
- `policy_getLicensePlansForProducts` - Get license plans for products
- `policy_getAssignedUsersByPlan` - Get assigned users by plan
- `policy_getAllAdminLicensePlans` - Get all admin license plans
- `policy_addOrganizationSelectedUsers` - Add organization selected users

### Token & Email Assignment (1 function) ⚠️ CRITICAL
- `licenseplantoken_assignemail` - Assign email to token pool, links `token.userId = User._id`

**Total: 40 Lambda functions to migrate**

---

## Migration Strategy

### Phase 1: Authentication Infrastructure (Week 1)
**Priority: CRITICAL - Must be done first**

1. Create Cognito AccessToken validator
2. Enhance auth middleware for dual token support
3. Add MongoDB user lookup for both token types
4. Test with real licensing portal tokens

### Phase 2: Core User Management (Week 2)
1. Convert user management Lambda functions
2. Test user CRUD operations
3. Verify userId is MongoDB ObjectId

### Phase 3: Policies Module (Week 3) ⚠️ CRITICAL
1. Convert all policy Lambda functions
2. **Verify MongoDB userId usage** in all operations
3. **Preserve email assignment logic** in `policy_assignLicensePlan` (sets `token.userId = User._id`)
4. Test policy creation, assignment, archiving
5. Test with both token types

### Phase 3.5: Token & Email Assignment (Week 3) ⚠️ CRITICAL
1. Convert `licenseplantoken_assignemail` Lambda
2. **Preserve userId assignment**: `token.userId = User._id.toString()` where `User.email === email`
3. **Verify email assignment flow**: Find User by email → Set `token.userId = User._id`
4. Test email assignment with both token types

### Phase 4: Access Groups & Roles (Week 4)
1. Convert access group functions
2. Convert access role functions
3. Test group/role assignments

### Phase 5: Organization Settings (Week 5)
1. Convert database settings functions
2. Test organization configuration

### Phase 6: Frontend Migration (Week 6)
1. Copy pages from licensing-frontend
2. Update API endpoints
3. Test all functionality
4. Update authentication flow

---

## Step-by-Step Implementation

### Step 1: Set Up Authentication Infrastructure

#### 1.1 Create Cognito AccessToken Validator

**File:** `gtm-gateway-backend/src/auth/cognito-access-token.ts`

```typescript
import { CognitoIdentityProviderClient, GetUserCommand } from '@aws-sdk/client-cognito-identity-provider';
import { getConfig } from '../config.js';
import mongoose from 'mongoose';

interface CognitoUserData {
  userId: string; // MongoDB ObjectId
  email: string;
  firstname?: string;
  lastname?: string;
  fullname?: string;
  username?: string;
  organizationId?: string;
}

export async function validateCognitoAccessToken(
  accessToken: string
): Promise<CognitoUserData | null> {
  const config = getConfig();
  
  const client = new CognitoIdentityProviderClient({
    region: config.AWS_REGION || 'us-east-2',
    credentials: {
      accessKeyId: config.AWS_ACCESS_KEY_ID || process.env.AWS_ACCESS_KEY_ID || '',
      secretAccessKey: config.AWS_SECRET_ACCESS_KEY || process.env.AWS_SECRET_ACCESS_KEY || '',
    },
  });

  try {
    // Validate AccessToken with Cognito (same as Lambda functions)
    const command = new GetUserCommand({ AccessToken: accessToken });
    const response = await client.send(command);
    
    // Extract email from Cognito attributes
    const emailAttribute = response.UserAttributes?.find(
      attr => attr.Name === 'email'
    );
    const email = emailAttribute?.Value;
    
    if (!email) {
      return null;
    }

    // Look up user in MongoDB (CRITICAL - same as Lambda functions)
    const UserModel = mongoose.model('user', getUserModelSchema());
    const user = await UserModel.findOne({ email });
    
    if (!user) {
      return null;
    }

    // Return MongoDB user data (matches Lambda req.userData pattern)
    return {
      userId: user._id.toString(), // MongoDB ObjectId - REQUIRED for policies
      email: user.email,
      firstname: user.firstname || '',
      lastname: user.lastname || '',
      fullname: user.fullname || '',
      username: user.username,
      organizationId: user.customerId || user.organizationId,
    };
  } catch (error) {
    console.error('Cognito AccessToken validation failed:', error);
    return null;
  }
}
```

#### 1.2 Enhance Authentication Middleware

**File:** `gtm-gateway-backend/src/middleware/auth.ts`

```typescript
import { FastifyRequest, FastifyReply } from 'fastify';
import { authenticateRequest } from '../auth/jwt.js';
import { validateCognitoAccessToken } from '../auth/cognito-access-token.js';
import mongoose from 'mongoose';

export async function authMiddleware(
  request: FastifyRequest,
  reply: FastifyReply
): Promise<void> {
  const authHeader = request.headers.authorization;
  
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    reply.status(401).send({
      error: {
        message: 'Missing or invalid Authorization header',
        statusCode: 401,
      },
    });
    return;
  }

  const token = authHeader.substring(7);

  // Try JWT ID Token first (for gtm-gateway native APIs)
  try {
    await authenticateRequest(request, reply);
    // If successful, enrich with MongoDB user lookup
    if (request.user?.email) {
      await enrichUserWithMongoDB(request);
    }
    return;
  } catch (jwtError) {
    // JWT failed, try Cognito AccessToken (for licensing portal compatibility)
    const cognitoUser = await validateCognitoAccessToken(token);
    
    if (cognitoUser) {
      // Set user data matching Lambda function pattern
      request.user = {
        sub: cognitoUser.userId, // Use MongoDB _id as sub for compatibility
        email: cognitoUser.email,
        userId: cognitoUser.userId, // MongoDB ObjectId - CRITICAL for policies
        userData: cognitoUser, // Full user data (matches Lambda req.userData)
        orgId: cognitoUser.organizationId,
        roles: [], // Can be populated from MongoDB if needed
        scopes: [],
      };
      return;
    }
  }

  // Both failed
  reply.status(401).send({
    error: {
      message: 'Invalid or expired token',
      statusCode: 401,
    },
  });
}

async function enrichUserWithMongoDB(request: FastifyRequest) {
  // If JWT token was used, still look up MongoDB user for userId
  if (request.user?.email && !request.user.userId) {
    const UserModel = mongoose.model('user', getUserModelSchema());
    const user = await UserModel.findOne({ email: request.user.email });
    
    if (user) {
      request.user.userId = user._id.toString(); // MongoDB ObjectId
      request.user.userData = {
        userId: user._id.toString(),
        email: user.email,
        firstname: user.firstname,
        lastname: user.lastname,
        fullname: user.fullname,
        username: user.username,
      };
    }
  }
}
```

#### 1.3 Update Type Definitions

**File:** `gtm-gateway-backend/src/types/index.d.ts`

```typescript
declare module 'fastify' {
  interface FastifyRequest {
    user?: {
      sub: string; // Cognito sub OR MongoDB _id (for compatibility)
      email?: string;
      userId?: string; // MongoDB ObjectId - REQUIRED for policies
      userData?: {
        userId: string; // MongoDB ObjectId
        email: string;
        firstname?: string;
        lastname?: string;
        fullname?: string;
        username?: string;
      };
      roles: string[];
      scopes: string[];
      orgId?: string;
    };
  }
}
```

### Step 2: Set Up Route Structure

```bash
cd gtm-gateway-backend
mkdir -p src/routes/account-settings
mkdir -p src/controllers/account-settings
mkdir -p src/services/account-settings
mkdir -p src/models/account-settings
```

### Step 3: Create Base Route File

**File:** `gtm-gateway-backend/src/routes/account-settings/index.ts`

```typescript
import { FastifyInstance } from 'fastify';
import { registerUserRoutes } from './users';
import { registerAccessGroupRoutes } from './access-groups';
import { registerAccessRoleRoutes } from './access-roles';
import { registerOrganizationRoutes } from './organizations';
import { registerPolicyRoutes } from './policies';

export async function registerAccountSettingsRoutes(server: FastifyInstance) {
  await registerUserRoutes(server);
  await registerAccessGroupRoutes(server);
  await registerAccessRoleRoutes(server);
  await registerOrganizationRoutes(server);
  await registerPolicyRoutes(server); // CRITICAL: Policies module
}
```

### Step 4: Update Main Routes

**File:** `gtm-gateway-backend/src/routes/index.ts`

```typescript
import { FastifyInstance } from 'fastify';
import { registerAccountSettingsRoutes } from './account-settings';

export async function registerRoutes(server: FastifyInstance) {
  // ... existing routes
  await registerAccountSettingsRoutes(server);
}
```

### Step 5: MongoDB Connection

**File:** `gtm-gateway-backend/src/server.ts`

```typescript
import mongoose from 'mongoose';
import { getConfig } from './config.js';

export async function createServer() {
  const config = getConfig();
  // ... existing server setup
  
  // Connect to MongoDB (same as licensing-backend)
  if (config.MONGODB_URI) {
    await mongoose.connect(config.MONGODB_URI);
    server.log.info('Connected to MongoDB');
  }
  
  // ... rest of server setup
}
```

---

## Code Examples

### Example 1: User Management Route

**File:** `gtm-gateway-backend/src/routes/account-settings/users.ts`

```typescript
import { FastifyInstance } from 'fastify';
import { usersController } from '../../controllers/account-settings/users.controller';
import { authMiddleware } from '../../middleware/auth';

export async function registerUserRoutes(server: FastifyInstance) {
  // Get all users
  server.get('/account-settings/users', {
    preHandler: [authMiddleware],
    schema: {
      description: 'Get all users',
      tags: ['account-settings', 'users'],
    },
  }, usersController.getUsersList);

  // Get single user
  server.get('/account-settings/users/:userId', {
    preHandler: [authMiddleware],
  }, usersController.getUserById);

  // Create user
  server.post('/account-settings/users', {
    preHandler: [authMiddleware],
  }, usersController.createUser);

  // Update user
  server.put('/account-settings/users/:userId', {
    preHandler: [authMiddleware],
  }, usersController.updateUser);

  // Delete user
  server.delete('/account-settings/users/:userId', {
    preHandler: [authMiddleware],
  }, usersController.deleteUser);
}
```

### Example 2: Policies Route (CRITICAL)

**File:** `gtm-gateway-backend/src/routes/account-settings/policies.ts`

```typescript
import { FastifyInstance } from 'fastify';
import { policiesController } from '../../controllers/account-settings/policies.controller';
import { authMiddleware } from '../../middleware/auth';

export async function registerPolicyRoutes(server: FastifyInstance) {
  // Get all policies
  server.get('/account-settings/policies', {
    preHandler: [authMiddleware],
  }, policiesController.getAll);

  // Create policy
  server.post('/account-settings/policies', {
    preHandler: [authMiddleware],
  }, policiesController.create);

  // Get policy details
  server.get('/account-settings/policies/:id', {
    preHandler: [authMiddleware],
  }, policiesController.getDetails);

  // Update policy
  server.put('/account-settings/policies/:id', {
    preHandler: [authMiddleware],
  }, policiesController.update);

  // Archive policy
  server.post('/account-settings/policies/:id/archive', {
    preHandler: [authMiddleware],
  }, policiesController.archive);

  // Restore archived policy
  server.post('/account-settings/policies/:id/restore', {
    preHandler: [authMiddleware],
  }, policiesController.restore);

  // Assign license plan
  server.post('/account-settings/policies/:id/assign-license-plan', {
    preHandler: [authMiddleware],
  }, policiesController.assignLicensePlan);
}
```

### Example 3: Policies Service (CRITICAL - MongoDB userId)

**File:** `gtm-gateway-backend/src/services/account-settings/policies.service.ts`

```typescript
import { FastifyRequest } from 'fastify';
import mongoose from 'mongoose';

export const policiesService = {
  async getAllPolicies(request: FastifyRequest) {
    // CRITICAL: Extract MongoDB userId, not Cognito sub
    const userId = request.user?.userId || request.user?.userData?.userId;
    
    if (!userId) {
      throw new Error('User ID not found in request - policies require MongoDB userId');
    }

    // Convert to ObjectId (same as Lambda functions)
    const userObjectId = new mongoose.Types.ObjectId(userId);

    const OrganizationPolicyModel = mongoose.model(
      'OrganizationPolicy',
      getOrganizationPolicySchema()
    );

    // Same query as Lambda function: policy_getall
    const policies = await OrganizationPolicyModel.find({
      userId: userObjectId, // MongoDB ObjectId
      archivedByUsers: { $ne: userObjectId },
    }).populate('userId', 'fullname');

    return policies;
  },

  async createPolicy(request: FastifyRequest, policyData: any) {
    const userId = request.user?.userId || request.user?.userData?.userId;
    
    if (!userId) {
      throw new Error('User ID not found - policies require MongoDB userId');
    }

    const userObjectId = new mongoose.Types.ObjectId(userId);

    const OrganizationPolicyModel = mongoose.model(
      'OrganizationPolicy',
      getOrganizationPolicySchema()
    );

    // Create policy with MongoDB userId (same as Lambda)
    const policy = new OrganizationPolicyModel({
      ...policyData,
      userId: userObjectId, // CRITICAL: Must be MongoDB ObjectId
    });

    await policy.save();
    return policy;
  },

  async assignLicensePlan(request: FastifyRequest, policyId: string, data: {
    usersId: string[];
    licensePlansId: string[];
  }) {
    const userId = request.user?.userId || request.user?.userData?.userId;
    if (!userId) {
      throw new Error('User ID not found - policies require MongoDB userId');
    }

    const UserModel = mongoose.model('user', getUserModelSchema());
    const LicensePlanTokenModel = mongoose.model('LicensePlanToken', getLicensePlanTokenSchema());

    // CRITICAL: When assigning tokens to users, set token.userId = User._id
    for (const userDetailId of data.usersId) {
      const userDetail = await UserDetailModel.findById(userDetailId);
      if (userDetail && userDetail.userId) {
        const user = await UserModel.findById(userDetail.userId);
        if (user && user.email) {
          // Find unassigned tokens
          const licensePlanToken = await LicensePlanTokenModel.findOne({
            // ... find token pool
          });

          if (licensePlanToken) {
            const tokenIndex = licensePlanToken.tokens.findIndex(
              t => t.AssignedEmail === "To be Assigned by the Org Admin"
            );
            
            if (tokenIndex !== -1) {
              // CRITICAL: Set token.userId = User._id (MongoDB ObjectId)
              licensePlanToken.tokens[tokenIndex] = {
                ...licensePlanToken.tokens[tokenIndex],
                userId: user._id.toString(), // ✅ Link to actual User._id
                AssignedEmail: user.email, // ✅ Assign email
              };
              await licensePlanToken.save();
            }
          }
        }
      }
    }
  },
};
```

### Example 4: Email Assignment Service (CRITICAL - userId Linking)

**File:** `gtm-gateway-backend/src/services/account-settings/tokens.service.ts`

```typescript
import { FastifyRequest } from 'fastify';
import mongoose from 'mongoose';

export const tokensService = {
  async assignEmailToToken(
    request: FastifyRequest,
    data: {
      licensePlanTokenId: string;
      tokenId: string;
      email: string;
    }
  ) {
    // Verify admin has permission (ORG_ADMIN or LICENSING_ADMIN)
    const adminUserId = request.user?.userId || request.user?.userData?.userId;
    if (!adminUserId) {
      throw new Error('Admin user ID not found');
    }

    const UserModel = mongoose.model('user', getUserModelSchema());
    const LicensePlanTokenModel = mongoose.model('LicensePlanToken', getLicensePlanTokenSchema());

    // Find user by email
    const user = await UserModel.findOne({ email: data.email });
    if (!user) {
      throw new Error(`User with email ${data.email} does not exist. Please create the user first.`);
    }

    // Find token
    const licensePlanToken = await LicensePlanTokenModel.findById(data.licensePlanTokenId);
    if (!licensePlanToken) {
      throw new Error('License plan token not found');
    }

    const tokenIndex = licensePlanToken.tokens.findIndex(t => t.tokenId === data.tokenId);
    if (tokenIndex === -1) {
      throw new Error('Token not found');
    }

    const token = licensePlanToken.tokens[tokenIndex];

    // Check if token is already assigned
    if (token.AssignedEmail !== "To be Assigned by the Org Admin" && 
        token.AssignedEmail !== "To be Assigned by the User Admin") {
      throw new Error(`Token ${data.tokenId} is already assigned to ${token.AssignedEmail}`);
    }

    // CRITICAL: Update token with User._id and email
    licensePlanToken.tokens[tokenIndex] = {
      ...token,
      userId: user._id.toString(), // ✅ Link to actual User._id (MongoDB ObjectId)
      AssignedEmail: data.email, // ✅ Assign email
    };

    await licensePlanToken.save();

    return {
      licensePlanTokenId: data.licensePlanTokenId,
      tokenId: data.tokenId,
      email: data.email,
      userId: user._id.toString(), // ✅ Return MongoDB User._id
    };
  },
};
```

---

## Frontend Migration

### Step 1: Copy Pages

```bash
# Copy account settings pages
cp -r apps/licensing-frontend/pages/accountSettings/* \
     apps/gtm-gateway-frontend/pages/accountSettings/
```

### Step 2: Update API Endpoints

**Before (Lambda API Gateway):**
```javascript
const API_BASE = 'https://zm8cqg225h.execute-api.us-east-2.amazonaws.com/dev';
const response = await fetch(`${API_BASE}/accountsettings/users/getuserslist`, {
  headers: {
    'Authorization': `Bearer ${token}`,
  },
});
```

**After (Fastify):**
```javascript
const API_BASE = process.env.NEXT_PUBLIC_API_BASE || 'https://gtm-gateway-api.supernalai.com';
const response = await fetch(`${API_BASE}/account-settings/users`, {
  headers: {
    'Authorization': `Bearer ${token}`,
  },
});
```

### Step 3: Update Service Files

**File:** `apps/gtm-gateway-frontend/services/accountSettings/usersApi.js`

```javascript
const API_BASE = process.env.NEXT_PUBLIC_API_BASE || 'https://gtm-gateway-api.supernalai.com';

export const getUsersList = async (token) => {
  const response = await fetch(`${API_BASE}/account-settings/users`, {
    headers: {
      'Authorization': `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
  });
  return response.json();
};
```

---

## Testing Strategy

### Test 1: Token Compatibility

```bash
# Test with Cognito AccessToken (from licensing portal)
TOKEN="<cognito-access-token>"
curl -H "Authorization: Bearer $TOKEN" \
  https://gtm-gateway-api/account-settings/policies

# Test with JWT ID Token (from gtm-gateway)
TOKEN="<jwt-id-token>"
curl -H "Authorization: Bearer $TOKEN" \
  https://gtm-gateway-api/account-settings/policies
```

### Test 2: Verify MongoDB userId

```typescript
// In controller, verify userId is MongoDB ObjectId
console.log('User ID:', request.user?.userId);
// Should be MongoDB ObjectId string, e.g., "507f1f77bcf86cd799439011"
```

### Test 3: Policies Module

1. Create policy with Cognito AccessToken
2. Verify policy is linked to correct MongoDB user
3. Retrieve policies with JWT ID Token
4. Verify same policies are returned

---

## Rollback Plan

1. **Keep Lambda functions active** until migration is complete
2. **Feature flag** to switch between Lambda and Fastify routes
3. **Monitor error rates** and performance metrics
4. **Rollback procedure:**
   - Switch API Gateway routes back to Lambda
   - Revert frontend API endpoints
   - Keep Fastify routes for future migration

---

## Timeline & Milestones

### Week 1: Authentication Infrastructure
- [ ] Create Cognito AccessToken validator
- [ ] Enhance auth middleware
- [ ] Test with both token types
- [ ] Verify MongoDB user lookup

### Week 2: User Management
- [ ] Convert user CRUD Lambda functions
- [ ] Test user operations
- [ ] Verify userId is MongoDB ObjectId

### Week 3: Policies Module ⚠️ CRITICAL
- [ ] Convert all policy Lambda functions
- [ ] Test policy operations with both tokens
- [ ] Verify MongoDB userId in all operations

### Week 4: Access Groups & Roles
- [ ] Convert access group functions
- [ ] Convert access role functions
- [ ] Test group/role assignments

### Week 5: Organization Settings
- [ ] Convert database settings functions
- [ ] Test organization configuration

### Week 6: Frontend Migration
- [ ] Copy pages from licensing-frontend
- [ ] Update API endpoints
- [ ] Test all functionality
- [ ] Update authentication flow

**Total: 6 weeks**

---

## Environment Variables

**File:** `gtm-gateway-backend/.env`

```bash
# MongoDB (same as licensing-backend)
MONGODB_URI=mongodb://...

# AWS Cognito (for AccessToken validation)
AWS_REGION=us-east-2
AWS_ACCESS_KEY_ID=...
AWS_SECRET_ACCESS_KEY=...

# Cognito JWKS (for JWT ID Token)
COGNITO_JWKS_URL=https://cognito-idp.us-east-2.amazonaws.com/...
COGNITO_USER_POOL_ID=us-east-2_N0ppweu6a

# Allowed audiences
ALLOWED_AUDIENCES=...
```

---

## Critical Success Criteria

✅ **Policies module works with licensing portal tokens**
- AccessToken from licensing portal login works
- User ID is correctly extracted from MongoDB
- Policies are retrieved/created/updated correctly

✅ **Policies module works with gtm-gateway tokens**
- JWT ID Token from gtm-gateway login works
- User ID is correctly extracted from MongoDB
- Same functionality as AccessToken

✅ **User ID consistency**
- All policy operations use MongoDB `userId` (ObjectId)
- No mixing of Cognito `sub` and MongoDB `_id`
- Policies linked to correct users

✅ **Email Assignment & userId Linking** ⚠️ CRITICAL
- Email assignment sets `token.userId = User._id.toString()` (MongoDB ObjectId)
- Token-user linking uses MongoDB `User._id`, never Cognito `sub`
- Login flow verifies `token.userId === User._id` and auto-fixes mismatches
- All token operations preserve userId assignment logic

✅ **Backward compatibility**
- Existing licensing portal integrations continue to work
- No breaking changes to token format
- Same API response format as Lambda functions

---

## Common Pitfalls to Avoid

❌ **Don't use Cognito `sub` as userId for policies**
- Policies are linked to MongoDB users, not Cognito users
- Always look up MongoDB user and use `_id`

❌ **Don't skip MongoDB user lookup**
- Even with JWT ID Token, need to get MongoDB `userId`
- Email in JWT might not match MongoDB email exactly

❌ **Don't change policy model structure**
- Keep same MongoDB schema as Lambda functions
- `userId` field must be ObjectId, not string

❌ **Don't break existing token flow**
- Support both AccessToken and JWT ID Token
- Don't force token migration during account settings migration

❌ **Don't break userId assignment logic**
- Always use `User._id.toString()` for `token.userId`
- Never use Cognito `sub` as `token.userId`
- Preserve email assignment flow: `email → User lookup → token.userId = User._id`
- Preserve login verification that fixes userId mismatches

---

## Next Steps

1. **Review and approve this migration plan**
2. **Set up authentication infrastructure** (Step 1)
3. **Test token compatibility** with real tokens
4. **Start with user management** (Step 2)
5. **Migrate policies module** (Step 3) - CRITICAL
6. **Continue with other modules**
7. **Migrate frontend** (Step 6)

---

## Questions & Answers

**Q: How do we share MongoDB models between licensing-backend and gtm-gateway-backend?**
A: Option 1: Create a shared models package. Option 2: Copy models and keep in sync. Option 3: Import from licensing-backend (if possible).

**Q: Should we use the same CloudWatch log groups?**
A: Yes, use the same log groups (`/supernalai/account-settings/*`) for consistency.

**Q: How do we handle API Gateway routing?**
A: Route `/accountsettings/*` requests to gtm-gateway-backend container service via API Gateway or edge-proxy.

**Q: What about existing integrations that call Lambda endpoints?**
A: Keep Lambda functions active during migration. Use feature flags to gradually switch traffic to Fastify routes.

---

## Appendix: Lambda Function Mapping

| Lambda Function | Fastify Route | Priority |
|----------------|---------------|----------|
| `user_getuserslist` | `GET /account-settings/users` | High |
| `user_singleuserlist` | `GET /account-settings/users/me` | High |
| `user_singleuserinfo` | `GET /account-settings/users/:id/info` | High |
| `policy_getall` | `GET /account-settings/policies` | **CRITICAL** |
| `policy_create` | `POST /account-settings/policies` | **CRITICAL** |
| `policy_assignLicensePlan` | `POST /account-settings/policies/:id/assign-license-plan` | **CRITICAL** |
| ... | ... | ... |

---

**Document Version:** 1.0  
**Last Updated:** 2024  
**Author:** Migration Team  
**Status:** Ready for Implementation

