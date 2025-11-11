# MongoDB Atlas Access Setup Guide for Local Development

## Overview

This guide provides step-by-step instructions for granting your developer access to MongoDB Atlas from their local environment (Postman, local API testing, etc.). MongoDB Atlas uses Network Access (IP whitelisting) to control who can connect to the database.

---

## 🎯 Quick Summary

**What we're doing:** Adding your developer's IP address to MongoDB Atlas Network Access so they can connect from their local machine.

**Time required:** 3-5 minutes

**Security note:** This is a temporary solution for development. For production workflows, consider VPC peering or private endpoints.

---

## 📋 Prerequisites

Before starting, you'll need:
- MongoDB Atlas account access
- The developer's public IP address
- Access to the MongoDB Atlas project

---

## Step 1: Get Developer's Public IP Address

Ask your developer to provide their public IP address. They can get it by:

**Option A: Using curl (PowerShell/Command Prompt)**
```powershell
curl ifconfig.me
```

**Option B: Using a web browser**
- Visit: https://whatismyipaddress.com/
- Copy the IPv4 address shown

**Option C: Using PowerShell**
```powershell
(Invoke-WebRequest -Uri "https://api.ipify.org").Content
```

**Important:** If the developer is on a dynamic IP (most home connections), they'll need to provide an updated IP each time it changes. Consider using a VPN with a static IP for more stable access.

---

## Step 2: Access MongoDB Atlas Network Access

1. **Log in to MongoDB Atlas**
   - Go to: https://cloud.mongodb.com/
   - Sign in with your MongoDB Atlas account

2. **Navigate to Network Access**
   - In the left sidebar, click **"Network Access"** (under Security)
   - Or go directly to: https://cloud.mongodb.com/v2#/security/network/whitelist

3. **View Current IP Whitelist**
   - You'll see a list of currently whitelisted IP addresses
   - Note any existing entries for reference

---

## Step 3: Add Developer's IP Address

1. **Click "Add IP Address" Button**
   - Located in the top right of the Network Access page
   - Click the green **"Add IP Address"** button

2. **Choose Access Method**
   - **Option A: Add Current IP Address** (if you're adding your own)
     - Click "Add Current IP Address"
     - Your current IP will be automatically detected
   
   - **Option B: Add IP Address** (for developer's IP)
     - Click "Add IP Address"
     - Enter the developer's IP address
     - Format: `203.0.113.45` (just the IP, no CIDR needed for single IP)
   
   - **Option C: Allow Access from Anywhere** (NOT RECOMMENDED for production)
     - Enter `0.0.0.0/0`
     - ⚠️ **Warning:** This allows access from anywhere on the internet
     - Only use for temporary development/testing

3. **Add Comment (Optional but Recommended)**
   - Add a descriptive comment like: `Developer access - John Doe - 2025-01-27`
   - This helps track who has access and when

4. **Save the Entry**
   - Click **"Confirm"** button
   - The IP address will be added to the whitelist

---

## Step 4: Verify IP is Added

1. **Check the Network Access List**
   - The new IP should appear in the list
   - Status should show as "Active"
   - Note the comment you added for easy identification

2. **Wait for Propagation** (if needed)
   - Changes usually take effect immediately
   - In rare cases, it may take 1-2 minutes

---

## Step 5: Provide Connection Information to Developer

Share the following information with your developer:

### Connection String Format

```
mongodb+srv://[username]:[password]@[cluster-endpoint]/[database]?retryWrites=true&w=majority
```

### Your MongoDB Atlas Connection Details

Based on your configuration:

**Cluster:** `homeservice.jnkxr.mongodb.net`  
**Username:** `homeservice`  
**Password:** `expinator504` (share securely!)

### Example Connection Strings

**For `supernalai` database:**
```
mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/supernalai?retryWrites=true&w=majority
```

**For `gtm-gateway` database:**
```
mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/gtm-gateway?retryWrites=true&w=majority
```

### Connection Details for Postman

**For Postman MongoDB Collection:**
- **Connection Type:** SRV Connection (mongodb+srv)
- **Host:** `homeservice.jnkxr.mongodb.net`
- **Database:** `supernalai` or `gtm-gateway` (as needed)
- **Authentication:**
  - **Username:** `homeservice`
  - **Password:** `expinator504`
- **SSL/TLS:** Enabled by default (required for Atlas)

### Environment Variables

For local API testing, your developer should set:

```bash
# For supernalai database
MONGODB_URI=mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/supernalai?retryWrites=true&w=majority

# OR for gtm-gateway database
MONGODB_URI=mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/gtm-gateway?retryWrites=true&w=majority
```

---

## Step 6: Test Connection

Ask your developer to test the connection:

### Using MongoDB Compass (GUI Tool)

1. Download MongoDB Compass: https://www.mongodb.com/try/download/compass
2. Use the connection string provided above
3. Click "Connect"

### Using MongoDB Shell (mongosh)

```bash
mongosh "mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/supernalai?retryWrites=true&w=majority"
```

### Using Postman

1. Create a new MongoDB request
2. Use the connection details provided above
3. Test a simple query (e.g., `db.collection.find({})`)

### Using Node.js/API

```javascript
const mongoose = require('mongoose');

const MONGODB_URI = process.env.MONGODB_URI || 'mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/supernalai?retryWrites=true&w=majority';

mongoose.connect(MONGODB_URI, {
  serverSelectionTimeoutMS: 30000,
  socketTimeoutMS: 30000,
})
.then(() => console.log('✅ Connected to MongoDB Atlas'))
.catch(err => console.error('❌ Connection failed:', err));
```

---

## 🔒 Security Best Practices

### Temporary Access

1. **Set Expiration Reminders**
   - Add a calendar reminder to remove the IP whitelist after testing is complete
   - Document when access was granted and when it should be revoked

2. **Use Specific IPs**
   - Always whitelist specific IP addresses
   - Never use `0.0.0.0/0` for production databases
   - Use `/32` CIDR notation if needed (e.g., `203.0.113.45/32`)

3. **Monitor Access**
   - Review Atlas access logs regularly
   - Set up alerts for unusual access patterns
   - Use Atlas monitoring to track connection attempts

4. **Use Comments**
   - Always add descriptive comments when adding IPs
   - Include developer name and date
   - Makes it easy to identify and remove access later

### Remove Access When Done

**To remove access:**
1. Go to MongoDB Atlas → Network Access
2. Find the IP address entry
3. Click the "..." menu next to the IP
4. Click "Delete"
5. Confirm deletion

---

## 🔄 Alternative Solutions (More Secure)

### Option 1: VPC Peering (Recommended for Production)

**Best for:** Production environments, AWS infrastructure

**Setup:**
1. Set up VPC peering between AWS VPC and MongoDB Atlas
2. Configure private endpoint in Atlas
3. No public IP whitelisting needed
4. Most secure option

**Pros:**
- Most secure (no public internet exposure)
- Works for entire team
- No IP management needed

**Cons:**
- Requires VPC peering setup
- More complex configuration
- May have additional costs

### Option 2: Private Endpoint (Atlas PrivateLink)

**Best for:** Production environments in AWS

**Setup:**
1. Create Private Endpoint in MongoDB Atlas
2. Connect to AWS VPC via PrivateLink
3. Access from VPC without public internet

**Pros:**
- Very secure
- No public IPs needed
- Works from within VPC

**Cons:**
- Requires AWS PrivateLink setup
- Additional costs
- More complex

### Option 3: VPN with Static IP

**Best for:** Teams with VPN infrastructure

**Setup:**
1. Developer connects to company VPN
2. VPN provides static IP
3. Whitelist VPN IP in Atlas

**Pros:**
- Stable IP address
- Works for multiple developers
- More secure than home IPs

**Cons:**
- Requires VPN infrastructure
- Developer must be connected to VPN

---

## 🐛 Troubleshooting

### Connection Timeout

**Symptoms:** `ETIMEDOUT` or `Connection timeout` error

**Solutions:**
1. Verify IP address is correct in Network Access
2. Check that IP was added successfully (status should be "Active")
3. Wait 1-2 minutes after adding IP (propagation delay)
4. Ensure developer's IP hasn't changed (dynamic IPs)
5. Check if developer is behind a proxy/VPN (may need to whitelist proxy IP)

### Authentication Failed

**Symptoms:** `Authentication failed` error

**Solutions:**
1. Verify username and password are correct
2. Check database user exists in Atlas
3. Ensure user has proper permissions
4. Verify connection string format is correct

### IP Not Whitelisted Error

**Symptoms:** `MongoServerError: IP not whitelisted` or `IP address is not whitelisted`

**Solutions:**
1. Check Network Access list in Atlas
2. Verify developer's current IP matches whitelisted IP
3. If IP changed, add new IP to whitelist
4. Check if developer is behind NAT/proxy (may need different IP)

### SSL/TLS Errors

**Symptoms:** SSL certificate validation errors

**Solutions:**
1. MongoDB Atlas requires TLS - ensure SSL is enabled
2. Use `mongodb+srv://` connection string (includes SSL by default)
3. For testing, you may need to disable strict SSL validation (not recommended for production)

### IP Changed

**Symptoms:** Connection worked before but now fails

**Solutions:**
1. Developer's IP likely changed (dynamic IP)
2. Get new IP address: `curl ifconfig.me`
3. Add new IP to Atlas Network Access
4. Consider using VPN with static IP for stability

---

## 📝 Checklist

Use this checklist to ensure everything is set up correctly:

- [ ] Developer's public IP address obtained
- [ ] MongoDB Atlas account accessed
- [ ] Network Access page opened
- [ ] IP address added to whitelist
- [ ] Comment added (developer name and date)
- [ ] IP status shows as "Active"
- [ ] Connection string provided to developer
- [ ] Database credentials shared securely
- [ ] Developer successfully tested connection
- [ ] Access removal scheduled/reminder set

---

## 📞 Support

If you encounter issues:

1. **Check MongoDB Atlas Documentation:**
   - [Network Access](https://www.mongodb.com/docs/atlas/security/ip-access-list/)
   - [Connection Strings](https://www.mongodb.com/docs/atlas/connect-to-cluster/)

2. **Verify Permissions:**
   - Ensure you have "Project Owner" or "Organization Owner" role
   - Check if you have "Network Access Manager" permissions

3. **Review Atlas Logs:**
   - Check Atlas monitoring for connection attempts
   - Review access logs for authentication failures

---

## 🎯 Summary

**Quick Steps:**
1. Get developer's IP address
2. Log into MongoDB Atlas → Network Access
3. Click "Add IP Address" → Enter IP → Add comment
4. Provide connection string to developer
5. Test connection
6. Set reminder to remove access when done

**Connection String:**
```
mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/[database]?retryWrites=true&w=majority
```

**Security Reminder:**
- This is temporary access for development
- Remove IP whitelist when testing is complete
- Consider VPC peering or private endpoints for production

---

## 📅 Access Management Log

Keep a log of who has access and when:

| Developer | IP Address | Date Added | Date Removed | Purpose | Status |
|-----------|------------|------------|--------------|---------|--------|
| [Name]    | [IP]       | [Date]     | [Date]       | [Reason]| Active/Removed |

---

**Last Updated:** 2025-01-27  
**Document Version:** 1.0  
**Database:** MongoDB Atlas

