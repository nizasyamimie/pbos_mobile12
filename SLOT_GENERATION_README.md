# Automatic Rolling Slot Generation System

## Overview

This system implements an intelligent, automatic slot generation strategy for paragliding booking management. Instead of manually generating slots for entire years, it uses a **rolling window approach** that maintains 90-180 days of available slots at all times.

## Architecture

### Core Components

1. **maintainFutureSlots()** - Main service method that implements rolling window logic
2. **Firebase Cloud Functions** - Scheduled job that runs daily to maintain slots
3. **Rolling Window Strategy** - Ensures slots are always available 90-180 days ahead

### Key Features

- **Automatic Maintenance**: No manual intervention required
- **Duplicate Prevention**: Checks for existing slots before generation
- **Cost Optimization**: Only generates when needed, uses batch writes
- **Scalable**: Handles large date ranges efficiently
- **Timezone-Safe**: Uses UTC for consistent date handling

## How It Works

### Rolling Window Logic

1. **Check Current State**: Determines the latest slot date in Firestore
2. **Calculate Window**: Defines 90-180 day availability window
3. **Assess Coverage**: Counts existing slots in the window
4. **Generate if Needed**: Creates slots only when coverage drops below 80%
5. **Batch Processing**: Uses Firestore batch writes (400 operations max) for efficiency

### Daily Execution

The system runs automatically via Firebase Cloud Functions scheduled for daily execution:

```typescript
// Runs every 24 hours at UTC midnight
functions
  .pubsub.schedule('every 24 hours')
  .timeZone('UTC')
  .onRun(async (context) => { /* maintenance logic */ });
```

## API Reference

### SlotService Methods

#### `maintainFutureSlots(List<Map<String, dynamic>> templateSlots)`

Maintains future slot availability using rolling window strategy.

**Parameters:**
- `templateSlots`: Array of slot templates with `startTime`, `endTime` format

**Returns:** `Future<void>`

**Example:**
```dart
final template = [
  {'startTime': '09:00', 'endTime': '09:30'},
  {'startTime': '09:30', 'endTime': '10:00'},
  // ... more slots
];

await slotService.maintainFutureSlots(template);
```

#### `getLatestSlotDate()`

Gets the most recent slot date in the database.

**Returns:** `Future<DateTime?>`

#### `countFutureSlots(DateTime startDate, DateTime endDate)`

Counts slots within a date range.

**Returns:** `Future<int>`

## Deployment

### 1. Firebase Cloud Functions Setup

```bash
# Install dependencies
cd functions
npm install

# Deploy functions
firebase deploy --only functions
```

### 2. Function Configuration

The scheduled function is configured in `functions/src/index.ts`:

- **Schedule**: Every 24 hours
- **Timezone**: UTC
- **Memory**: 1GB
- **Timeout**: 540 seconds (9 minutes)

### 3. Environment Variables

Ensure your Firebase project has proper Firestore security rules:

```javascript
// firestore.rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Allow read/write for authenticated users
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

## Monitoring & Maintenance

### Manual Testing

Use the HTTP endpoint for testing (replace with your function URL):

```bash
curl https://your-region-your-project.cloudfunctions.net/maintainFutureSlotsHttp
```

### Logs

Monitor function execution in Firebase Console:
- **Functions** > **Logs**
- Search for "maintainFutureSlots" to track executions

### Performance Metrics

- **Batch Size**: 400 operations (Firestore limit)
- **Memory Usage**: ~1GB for large generations
- **Execution Time**: < 9 minutes for full maintenance
- **Cost**: Minimal - only runs when needed

## Migration from Manual Generation

### Before (Deprecated)

```dart
// Old approach - generates entire year at once
await slotService.generateSlotsForYear(2024, templateSlots);
```

### After (Recommended)

```dart
// New approach - automatic maintenance
await slotService.maintainFutureSlots(templateSlots);
// Runs automatically via Cloud Functions
```

### UI Changes

- Removed "Generate for Year" button
- Added "Maintain Future Slots" button (for manual testing)
- Automatic execution via Cloud Functions

## Troubleshooting

### Common Issues

1. **Function Timeout**: Increase timeout in function config
2. **Memory Limits**: Monitor memory usage for large generations
3. **Duplicate Slots**: System automatically prevents duplicates
4. **Date Range Issues**: Verify UTC timezone handling

### Debug Information

The system provides detailed logging:
- Latest slot date found
- Window calculations
- Slot counts and coverage
- Generation progress and totals

## Future Enhancements

- **Configurable Windows**: Make 90-180 days configurable
- **Template Management**: Store templates in Firestore
- **Performance Monitoring**: Add metrics collection
- **Error Recovery**: Implement retry logic for failed batches