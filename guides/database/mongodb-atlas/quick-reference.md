# MongoDB Atlas Access - Quick Reference for Developers

## 🎯 What You Need

To connect to MongoDB Atlas from your local environment (Postman, local API testing, etc.), you need:

1. **Your Public IP Address** - Get it by running:
   ```powershell
   curl ifconfig.me
   ```
   Or visit: https://whatismyipaddress.com/

2. **Connection String** - Will be provided after access is granted

3. **Database Credentials** - Will be shared securely

---

## 📋 Request Access

**Send this information to your DevOps/Admin:**

1. Your public IP address (from step above)
2. Your name
3. Purpose: "Local API testing and route validation"
4. Expected duration: [e.g., "2 weeks" or "until testing complete"]

**Example request:**
```
Hi,

I need MongoDB Atlas access for local testing. Here are my details:

- Public IP: 203.0.113.45
- Name: John Doe
- Purpose: Testing API routes, JWT validation, and database operations locally
- Duration: 2 weeks (until testing is complete)

Thanks!
```

---

## 🔌 Connection Information

Once access is granted, you'll receive:

### Connection String Format
```
mongodb+srv://[username]:[password]@[cluster-endpoint]/[database]?retryWrites=true&w=majority
```

### Example Connection Strings

**For `supernalai` database:**
```
mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/supernalai?retryWrites=true&w=majority
```

**For `gtm-gateway` database:**
```
mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/gtm-gateway?retryWrites=true&w=majority
```

### Environment Variable
Add to your `.env` file:
```bash
# For supernalai database
MONGODB_URI=mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/supernalai?retryWrites=true&w=majority

# OR for gtm-gateway database
MONGODB_URI=mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/gtm-gateway?retryWrites=true&w=majority
```

---

## 🧪 Testing Your Connection

### Option 1: MongoDB Compass (GUI)

1. Download: https://www.mongodb.com/try/download/compass
2. Paste connection string
3. Click "Connect"

### Option 2: MongoDB Shell (mongosh)

```bash
mongosh "mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/supernalai?retryWrites=true&w=majority"
```

### Option 3: Postman

1. Create new MongoDB request
2. Use connection details:
   - **Connection Type:** SRV (mongodb+srv)
   - **Host:** `homeservice.jnkxr.mongodb.net`
   - **Database:** `supernalai` or `gtm-gateway`
   - **Username:** `homeservice`
   - **Password:** `expinator504`
   - **SSL/TLS:** Enabled (required)

### Option 4: Node.js Test Script

```javascript
const mongoose = require('mongoose');

const MONGODB_URI = process.env.MONGODB_URI || 'mongodb+srv://homeservice:expinator504@homeservice.jnkxr.mongodb.net/supernalai?retryWrites=true&w=majority';

async function testConnection() {
  try {
    await mongoose.connect(MONGODB_URI, {
      serverSelectionTimeoutMS: 30000,
      socketTimeoutMS: 30000,
    });
    console.log('✅ Connected to MongoDB Atlas successfully!');
    
    // Test query
    const collections = await mongoose.connection.db.listCollections().toArray();
    console.log('📋 Available collections:', collections.map(c => c.name));
    
    await mongoose.disconnect();
    console.log('✅ Disconnected');
  } catch (error) {
    console.error('❌ Connection failed:', error.message);
    process.exit(1);
  }
}

testConnection();
```

Run it:
```bash
node test-connection.js
```

---

## 🐛 Troubleshooting

### Connection Timeout

**Error:** `ETIMEDOUT` or `Connection timeout`

**Possible causes:**
1. Your IP address changed (if you have a dynamic IP)
2. Access hasn't been granted yet
3. IP not whitelisted in Atlas

**Solution:**
- Check your current IP: `curl ifconfig.me`
- If it changed, send new IP to admin
- Wait a few minutes after access is granted (Atlas propagation)

### Authentication Failed

**Error:** `Authentication failed`

**Possible causes:**
1. Incorrect username/password
2. Database name mismatch

**Solution:**
- Verify credentials with admin
- Check database name in connection string

### IP Not Whitelisted

**Error:** `MongoServerError: IP not whitelisted` or `IP address is not whitelisted`

**Possible causes:**
1. Your IP is not in Atlas Network Access list
2. Your IP changed (dynamic IP)

**Solution:**
- Check your current IP: `curl ifconfig.me`
- Send IP to admin to add to whitelist
- If behind VPN/proxy, may need to whitelist that IP instead

### SSL/TLS Errors

**Error:** SSL certificate validation errors

**Solution:**
- MongoDB Atlas requires TLS - ensure SSL is enabled
- Use `mongodb+srv://` connection string (includes SSL by default)
- For testing, you may need to disable strict validation (not recommended for production)

### IP Changed

**Symptom:** Connection worked before but now fails

**Solution:**
- Your IP likely changed (dynamic IP)
- Get new IP: `curl ifconfig.me`
- Send new IP to admin to update whitelist

---

## ⚠️ Important Notes

1. **Dynamic IPs:** If your IP changes frequently, you'll need to request access updates
2. **Temporary Access:** This is for development/testing only
3. **Security:** Never commit connection strings or credentials to git
4. **Production:** This access is temporary - production should use VPC peering or private endpoints
5. **Connection String Format:** Always use `mongodb+srv://` for Atlas (not `mongodb://`)

---

## 📞 Need Help?

If you encounter issues:

1. **Check your IP:** `curl ifconfig.me`
2. **Verify connection string** is correct
3. **Wait a few minutes** after access is granted (Atlas propagation)
4. **Contact admin** with:
   - Your current IP address
   - Error message
   - What you're trying to do

---

## ✅ Quick Checklist

Before testing:
- [ ] Access requested with current IP address
- [ ] Access granted by admin
- [ ] Connection string received
- [ ] Environment variable set (if using .env)
- [ ] Test connection successful

---

**Last Updated:** 2025-01-27

