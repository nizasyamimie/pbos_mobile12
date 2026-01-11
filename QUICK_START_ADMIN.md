# Quick Start: Testing Admin Features

## Fastest Way to Test Admin Features (5 minutes)

### Step 1: Create Admin Account in Firebase

1. **Firebase Console → Authentication → Users**
   - Click "Add user"
   - Email: `admin@test.com`
   - Password: `admin123456` (or any password ≥6 chars)
   - Click "Add user"
   - **Copy the User UID** (you'll need it)

2. **Firebase Console → Firestore Database → `users` collection**
   - Click "Add document"
   - **Document ID**: Paste the User UID from step 1
   - Add these fields:

| Field | Type | Value |
|-------|------|-------|
| `uid` | string | (same as Document ID) |
| `name` | string | `Test Admin` |
| `email` | string | `admin@test.com` |
| `phone` | string | `+1234567890` |
| `role` | string | `admin` ⚠️ **Must be lowercase "admin"** |
| `isActive` | boolean | `true` |
| `isEmailVerified` | boolean | `true` |
| `createdAt` | timestamp | (click timestamp icon, use current time) |
| `updatedAt` | timestamp | (click timestamp icon, use current time) |

3. **Save the document**

### Step 2: Test in App

1. **Run the app**
2. **Login** with:
   - Email: `admin@test.com`
   - Password: `admin123456`
3. You should be **automatically redirected to Admin Dashboard**

### Step 3: Test Admin Features

You can now:
- ✅ View Flight Events
- ✅ Manage Customers
- ✅ Manage Pilots
- ✅ Manage Equipment
- ✅ View Reports

## Troubleshooting

**Can't login?**
- Check User UID matches in Authentication and Firestore
- Check `role` field is exactly `"admin"` (lowercase)

**Not redirected to admin dashboard?**
- Check Firestore document has all required fields
- Check `role` is `"admin"` (not `"Admin"` or `"ADMIN"`)

**Access denied?**
- Verify Document ID = User UID exactly
- Check all required fields are present

## Visual Guide

```
Firebase Authentication          Firestore Database
┌─────────────────────┐         ┌─────────────────────┐
│ Email: admin@test   │         │ Collection: users   │
│ Password: admin123  │         │                     │
│ UID: abc123xyz789   │────────▶│ Document ID:        │
│                     │         │   abc123xyz789      │
│                     │         │                     │
│                     │         │ Fields:             │
│                     │         │   uid: "abc123..."  │
│                     │         │   role: "admin"     │
│                     │         │   name: "Test Admin" │
│                     │         │   ...               │
└─────────────────────┘         └─────────────────────┘
```

## Next Steps

Once you have admin working:
1. Test all admin features
2. Create more admin accounts as needed (manually in Firebase)
3. Set up proper security rules in Firebase
4. Use strong passwords for production admin accounts

For detailed setup, see `ADMIN_SETUP_GUIDE.md`
