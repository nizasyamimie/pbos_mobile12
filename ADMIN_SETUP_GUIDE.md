# Admin Account Setup Guide

This guide explains how to manually create admin accounts in Firebase for the PBOS Mobile application.

## Overview

Admin accounts are created **manually by the developer** in Firebase Console. There is no superadmin or admin management interface in the app - you (the developer) will add admin accounts directly in Firebase.

## How to Create an Admin Account

### Step 1: Create User in Firebase Authentication

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project
3. Navigate to **Authentication** → **Users**
4. Click **Add user**
5. Enter:
   - **Email**: The admin's email address
   - **Password**: Choose a strong password
6. Click **Add user**
7. **Copy the User UID** (you'll need it for the next step)

### Step 2: Create User Document in Firestore

1. In Firebase Console, go to **Firestore Database**
2. Navigate to the `users` collection
3. Click **Add document**
4. Set the **Document ID** to match the **User UID** from Authentication (paste the UID you copied)
5. Add the following fields:

| Field | Type | Value | Required |
|-------|------|-------|----------|
| `uid` | string | Same as Document ID | ✅ Yes |
| `name` | string | Admin's full name | ✅ Yes |
| `email` | string | Admin's email (same as Auth) | ✅ Yes |
| `phone` | string | Admin's phone number | ✅ Yes |
| `role` | string | `admin` ⚠️ **Must be lowercase!** | ✅ Yes |
| `isActive` | boolean | `true` | ✅ Yes |
| `isEmailVerified` | boolean | `true` (or `false` if you want them to verify) | ✅ Yes |
| `createdAt` | timestamp | Current timestamp | ✅ Yes |
| `updatedAt` | timestamp | Current timestamp | ✅ Yes |

**Example Document Structure:**
```json
{
  "uid": "abc123xyz789",
  "name": "John Admin",
  "email": "admin@example.com",
  "phone": "+1234567890",
  "role": "admin",
  "isActive": true,
  "isEmailVerified": true,
  "createdAt": "2024-01-15T10:30:00Z",
  "updatedAt": "2024-01-15T10:30:00Z"
}
```

### Step 3: Test the Admin Account

1. **Run the app**
2. **Login** with the admin credentials you just created
3. You should be **automatically redirected to Admin Dashboard** (`/admin/dashboard`)

## Important Notes

### ⚠️ Critical Requirements

1. **Document ID = User UID**: The Firestore document ID **must** match the User UID from Firebase Authentication exactly
2. **Role Field**: The `role` field must be exactly `"admin"` (lowercase, no spaces)
3. **All Required Fields**: Make sure all fields listed above are present in the document

### Role Values

The `role` field can be one of:
- `"customer"` - Regular customer (default)
- `"admin"` - Admin user (can access admin dashboard)
- `"pilot"` - Pilot user

### Email Verification

- If `isEmailVerified: true` - Admin can login immediately
- If `isEmailVerified: false` - Admin will be redirected to email verification screen first

## Testing Admin Features

Once you've created an admin account:

1. **Login** with the admin credentials
2. You'll be redirected to **Admin Dashboard**
3. You can now access:
   - ✅ **Dashboard** - Overview
   - ✅ **Flight Events** - Manage flight events
   - ✅ **Customers** - Manage customers
   - ✅ **Pilots** - Manage pilots
   - ✅ **Equipment** - Manage equipment
   - ✅ **Reports** - View reports

## Troubleshooting

### Admin can't login

**Check:**
1. User exists in Firebase Authentication
2. User document exists in Firestore `users` collection
3. Document ID matches User UID exactly
4. `role` field is set to `"admin"` (lowercase)
5. `isActive` is set to `true`

### Admin redirected to wrong screen

**Check:**
1. `role` field is exactly `"admin"` (not `"Admin"` or `"ADMIN"`)
2. All required fields are present in Firestore document
3. User UID in Firestore matches Authentication UID

### "Access Denied" or can't see admin features

**Check:**
1. User is logged in
2. `getUserRole()` returns `"admin"`
3. Firestore document has correct structure
4. App is reading from correct Firestore collection (`users`)

## Quick Reference: Creating Admin Account

**Firebase Authentication:**
- Email: `admin@example.com`
- Password: `securepassword123`
- Copy User UID: `abc123xyz789`

**Firestore Database → `users` collection:**
- Document ID: `abc123xyz789` (same as User UID)
- Fields:
  ```
  uid: "abc123xyz789"
  name: "Admin Name"
  email: "admin@example.com"
  phone: "+1234567890"
  role: "admin"
  isActive: true
  isEmailVerified: true
  createdAt: <timestamp>
  updatedAt: <timestamp>
  ```

## Security Notes

⚠️ **Important Security Considerations:**

1. **Firestore Security Rules**: Make sure your Firestore security rules prevent:
   - Regular users from reading/writing admin documents
   - Users from changing their own role
   - Non-admins from accessing admin-only data

Example security rules:
```javascript
match /users/{userId} {
  allow read: if request.auth != null;
  allow write: if request.auth != null && 
    (request.auth.uid == userId || 
     get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin');
}
```

2. **Password Security**: Use strong passwords for admin accounts

3. **Role Management**: Only developers should have access to Firebase Console to create admin accounts

4. **Email Verification**: Consider requiring email verification for admin accounts in production

## Need Help?

If you encounter issues:
1. Check Firebase Console for errors
2. Check Flutter console for error messages
3. Verify Firestore document structure matches the expected format
4. Ensure all required fields are present in the user document
5. Double-check that Document ID = User UID exactly
